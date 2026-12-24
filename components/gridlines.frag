#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;

    vec2 size;
    vec2 pitch;
    vec2 origin;
    vec4 box;
    vec4 colour;
    float weight;
    float reach;
};

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 q = p - origin;
    vec2 d = abs(q - floor(q / pitch + 0.5) * pitch);
    float inner = weight * 0.5;
    float aa = 0.6;
    float across = 1.0 - smoothstep(inner - aa, inner + aa, d.x);
    float down = 1.0 - smoothstep(inner - aa, inner + aa, d.y);
    float line = max(across, down);
    vec2 outside = max(abs(p - box.xy - box.zw * 0.5) - box.zw * 0.5, 0.0);
    float near = 1.0 - smoothstep(0.0, reach, length(outside));
    fragColor = colour * line * near * near * qt_Opacity;
}
