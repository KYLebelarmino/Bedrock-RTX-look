#version 430 compatibility
uniform sampler2D gtexture;
in vec2 uv;
in vec4 color;
/* RENDERTARGETS: 3,4 */
void main() {
    float a = texture(gtexture, uv).a * color.a;
    if (a < 0.1) discard;
    gl_FragData[0] = vec4(0.5, 0.5, 0.25, 1.0);
    gl_FragData[1] = vec4(0.6, 0.7, 0.8, a * 0.3);
}
