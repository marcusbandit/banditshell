#include <errno.h>
#include <fcntl.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include <pipewire/pipewire.h>
#include <spa/param/audio/format-utils.h>

#define RATE 48000
#define MOST_CUES 64
#define LINGER_FRAMES (RATE / 4)
#define LARGEST_FILE (16 * 1024 * 1024)

struct cue {
    char name[64];
    float *samples;
    uint32_t frames;
    uint32_t at;
    int playing;
};

struct player {
    struct pw_main_loop *loop;
    struct pw_stream *stream;
    struct spa_source *rest;
    struct cue cues[MOST_CUES];
    int count;
    int active;
    int failed;
    int closing;
    int skipping;
    _Atomic uint64_t pending;
    _Atomic uint32_t quiet;
    char line[256];
    size_t used;
};

static uint32_t le32(const unsigned char *p) {
    return (uint32_t)p[0] | (uint32_t)p[1] << 8 | (uint32_t)p[2] << 16 | (uint32_t)p[3] << 24;
}

static uint16_t le16(const unsigned char *p) {
    return (uint16_t)(p[0] | p[1] << 8);
}

static unsigned char *slurp(const char *path, size_t *size) {
    FILE *f = fopen(path, "rb");
    unsigned char *data = NULL;
    long length;
    if (!f)
        return NULL;
    if (fseek(f, 0, SEEK_END) == 0 && (length = ftell(f)) > 12 && length <= LARGEST_FILE && fseek(f, 0, SEEK_SET) == 0) {
        data = malloc((size_t)length);
        if (data && fread(data, 1, (size_t)length, f) != (size_t)length) {
            free(data);
            data = NULL;
        }
        *size = (size_t)length;
    }
    fclose(f);
    return data;
}

static int load(struct cue *cue, const char *path, float volume) {
    size_t size = 0, at = 12;
    unsigned char *data = slurp(path, &size);
    const unsigned char *pcm = NULL;
    uint32_t bytes = 0;
    int format_ok = 0;
    const char *base = strrchr(path, '/');
    size_t length;

    if (!data)
        return -1;
    if (memcmp(data, "RIFF", 4) != 0 || memcmp(data + 8, "WAVE", 4) != 0) {
        free(data);
        return -1;
    }
    while (at + 8 <= size) {
        uint32_t chunk = le32(data + at + 4);
        if (chunk > size - at - 8)
            break;
        if (memcmp(data + at, "fmt ", 4) == 0 && chunk >= 16)
            format_ok = le16(data + at + 8) == 1 && le16(data + at + 10) == 1 && le32(data + at + 12) == RATE && le16(data + at + 22) == 16;
        else if (memcmp(data + at, "data", 4) == 0) {
            pcm = data + at + 8;
            bytes = chunk;
        }
        at += 8 + chunk + (chunk & 1);
    }
    if (!format_ok || !pcm || bytes < 2) {
        free(data);
        return -1;
    }
    cue->frames = bytes / 2;
    cue->samples = malloc(cue->frames * sizeof(float));
    if (!cue->samples) {
        free(data);
        return -1;
    }
    for (uint32_t i = 0; i < cue->frames; i++)
        cue->samples[i] = (float)(int16_t)le16(pcm + 2 * i) / 32768.0f * volume;
    free(data);

    base = base ? base + 1 : path;
    length = strlen(base);
    if (length > 4 && strcmp(base + length - 4, ".wav") == 0)
        length -= 4;
    if (length >= sizeof(cue->name))
        length = sizeof(cue->name) - 1;
    memcpy(cue->name, base, length);
    cue->name[length] = '\0';
    return 0;
}

static void start(struct player *p, const char *name) {
    for (int i = 0; i < p->count; i++) {
        struct cue *cue = &p->cues[i];
        if (strcmp(cue->name, name) != 0)
            continue;
        atomic_store(&p->quiet, 0);
        atomic_fetch_or(&p->pending, (uint64_t)1 << i);
        if (!p->active) {
            p->active = 1;
            pw_stream_set_active(p->stream, true);
        }
        return;
    }
}

static void on_process(void *userdata) {
    struct player *p = userdata;
    struct pw_buffer *b = pw_stream_dequeue_buffer(p->stream);
    struct spa_data *d;
    float *out;
    uint32_t frames, quiet;
    uint64_t starting = atomic_exchange(&p->pending, 0);
    int sounding = 0;

    for (int i = 0; i < p->count; i++) {
        if (starting & (uint64_t)1 << i) {
            p->cues[i].at = 0;
            p->cues[i].playing = 1;
        }
    }

    if (!b)
        return;
    d = &b->buffer->datas[0];
    out = d->data;
    if (!out) {
        pw_stream_queue_buffer(p->stream, b);
        return;
    }
    frames = d->maxsize / sizeof(float);
    if (b->requested && b->requested < frames)
        frames = (uint32_t)b->requested;
    memset(out, 0, frames * sizeof(float));
    for (int i = 0; i < p->count; i++) {
        struct cue *cue = &p->cues[i];
        uint32_t n;
        if (!cue->playing)
            continue;
        n = cue->frames - cue->at;
        if (n > frames)
            n = frames;
        for (uint32_t k = 0; k < n; k++)
            out[k] += cue->samples[cue->at + k];
        cue->at += n;
        if (cue->at >= cue->frames)
            cue->playing = 0;
        sounding = 1;
    }
    quiet = sounding ? 0 : atomic_load(&p->quiet) + frames;
    atomic_store(&p->quiet, quiet);
    d->chunk->offset = 0;
    d->chunk->stride = sizeof(float);
    d->chunk->size = frames * sizeof(float);
    pw_stream_queue_buffer(p->stream, b);
    if (quiet >= LINGER_FRAMES)
        pw_loop_signal_event(pw_main_loop_get_loop(p->loop), p->rest);
}

static void on_rest(void *userdata, uint64_t count) {
    struct player *p = userdata;
    (void)count;
    if (!p->active || atomic_load(&p->pending) || atomic_load(&p->quiet) < LINGER_FRAMES)
        return;
    p->active = 0;
    pw_stream_set_active(p->stream, false);
}

static void on_state(void *userdata, enum pw_stream_state old, enum pw_stream_state state, const char *error) {
    struct player *p = userdata;
    if (p->closing)
        return;
    if (state == PW_STREAM_STATE_ERROR || (state == PW_STREAM_STATE_UNCONNECTED && old != PW_STREAM_STATE_UNCONNECTED)) {
        fprintf(stderr, "bs-sound: stream %s%s%s\n", pw_stream_state_as_string(state), error ? ": " : "", error ? error : "");
        p->failed = 1;
        pw_main_loop_quit(p->loop);
    }
}

static void on_input(void *userdata, int fd, uint32_t mask) {
    struct player *p = userdata;
    if (mask & SPA_IO_IN) {
        ssize_t n = read(fd, p->line + p->used, sizeof(p->line) - 1 - p->used);
        if (n > 0) {
            char *begin = p->line, *end;
            p->used += (size_t)n;
            p->line[p->used] = '\0';
            while ((end = memchr(begin, '\n', p->used - (size_t)(begin - p->line)))) {
                *end = '\0';
                if (!p->skipping)
                    start(p, begin);
                p->skipping = 0;
                begin = end + 1;
            }
            p->used -= (size_t)(begin - p->line);
            memmove(p->line, begin, p->used);
            if (p->used == sizeof(p->line) - 1) {
                p->used = 0;
                p->skipping = 1;
            }
            return;
        }
        if (n < 0 && (errno == EAGAIN || errno == EINTR))
            return;
    }
    pw_main_loop_quit(p->loop);
}

static const struct pw_stream_events events = {
    PW_VERSION_STREAM_EVENTS,
    .state_changed = on_state,
    .process = on_process,
};

int main(int argc, char **argv) {
    static struct player p;
    uint8_t pod[1024];
    struct spa_pod_builder builder = SPA_POD_BUILDER_INIT(pod, sizeof(pod));
    const struct spa_pod *params[1];
    char *end = NULL;
    float volume;
    struct pw_loop *loop;

    if (argc < 3) {
        fprintf(stderr, "usage: bs-sound <volume 0-1> <file.wav>...\n  plays a cue named after a file each time its name arrives as a line on stdin\n");
        return 2;
    }
    volume = strtof(argv[1], &end);
    if (!end || *end || volume < 0.0f || volume > 1.0f) {
        fprintf(stderr, "bs-sound: volume must be between 0 and 1\n");
        return 2;
    }
    for (int i = 2; i < argc && p.count < MOST_CUES; i++) {
        if (load(&p.cues[p.count], argv[i], volume) == 0)
            p.count++;
        else
            fprintf(stderr, "bs-sound: skipped %s (want a 16-bit mono %d Hz wav)\n", argv[i], RATE);
    }
    if (p.count == 0)
        return 1;

    pw_init(NULL, NULL);
    p.loop = pw_main_loop_new(NULL);
    if (!p.loop)
        return 1;
    loop = pw_main_loop_get_loop(p.loop);
    p.stream = pw_stream_new_simple(loop, "banditshell-sounds",
        pw_properties_new(PW_KEY_MEDIA_TYPE, "Audio", PW_KEY_MEDIA_CATEGORY, "Playback", PW_KEY_MEDIA_ROLE, "Notification",
            PW_KEY_APP_NAME, "banditshell", PW_KEY_NODE_NAME, "banditshell-sounds", NULL),
        &events, &p);
    if (!p.stream)
        return 1;
    params[0] = spa_format_audio_raw_build(&builder, SPA_PARAM_EnumFormat,
        &SPA_AUDIO_INFO_RAW_INIT(.format = SPA_AUDIO_FORMAT_F32, .channels = 1, .rate = RATE, .position = { SPA_AUDIO_CHANNEL_MONO }));
    if (pw_stream_connect(p.stream, PW_DIRECTION_OUTPUT, PW_ID_ANY,
            PW_STREAM_FLAG_AUTOCONNECT | PW_STREAM_FLAG_MAP_BUFFERS | PW_STREAM_FLAG_RT_PROCESS | PW_STREAM_FLAG_INACTIVE, params, 1) < 0)
        return 1;
    fcntl(STDIN_FILENO, F_SETFL, fcntl(STDIN_FILENO, F_GETFL) | O_NONBLOCK);
    pw_loop_add_io(loop, STDIN_FILENO, SPA_IO_IN | SPA_IO_HUP | SPA_IO_ERR, false, on_input, &p);
    p.rest = pw_loop_add_event(loop, on_rest, &p);

    pw_main_loop_run(p.loop);

    p.closing = 1;
    pw_stream_destroy(p.stream);
    pw_main_loop_destroy(p.loop);
    pw_deinit();
    for (int i = 0; i < p.count; i++)
        free(p.cues[i].samples);
    return p.failed;
}
