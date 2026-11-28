#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;

    vec4 box;

    float corner;

    float power;

    float head;

    float headPower;
};

layout(binding = 1) uniform sampler2D source;

float cut(vec2 q, float r, float n) {
    vec2 m = max(q, vec2(0.0));
    float d = pow(pow(m.x, n) + pow(m.y, n), 1.0 / n) - r;
    return clamp(0.5 - d / max(fwidth(d), 0.0001), 0.0, 1.0);
}

void main() {
    vec2 p = qt_TexCoord0 * box.zw;
    float cover = 1.0;
    if (corner > 0.0 && p.y > box.w - corner) {
        float n = clamp(power, 2.0, 12.0);
        float dy = p.y - (box.w - corner);
        if (p.x < box.x + corner)
            cover = cut(vec2(box.x + corner - p.x, dy), corner, n);
        else if (p.x > box.y - corner)
            cover = cut(vec2(p.x - (box.y - corner), dy), corner, n);
    }
    if (head > 0.0 && p.y < head) {
        float n = clamp(headPower, 2.0, 12.0);
        float dy = head - p.y;
        if (p.x < box.x + head)
            cover *= cut(vec2(box.x + head - p.x, dy), head, n);
        else if (p.x > box.y - head)
            cover *= cut(vec2(p.x - (box.y - head), dy), head, n);
    }
    fragColor = texture(source, qt_TexCoord0) * cover * qt_Opacity;
}
