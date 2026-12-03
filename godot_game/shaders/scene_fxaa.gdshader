shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float quality = 2.0;

float luminance(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 px = SCREEN_PIXEL_SIZE;
    vec3 rgbM = texture(screen_texture, uv).rgb;
    vec3 rgbNW = texture(screen_texture, uv + vec2(-1.0,-1.0)*px).rgb;
    vec3 rgbNE = texture(screen_texture, uv + vec2(1.0,-1.0)*px).rgb;
    vec3 rgbSW = texture(screen_texture, uv + vec2(-1.0,1.0)*px).rgb;
    vec3 rgbSE = texture(screen_texture, uv + vec2(1.0,1.0)*px).rgb;
    float m = luminance(rgbM);
    float nw = luminance(rgbNW), ne = luminance(rgbNE);
    float sw = luminance(rgbSW), se = luminance(rgbSE);
    float lo = min(m, min(min(nw,ne),min(sw,se)));
    float hi = max(m, max(max(nw,ne),max(sw,se)));
    vec3 result = rgbM;
    if (hi-lo > max(quality > 1.5 ? 0.025 : 0.055, hi*0.125)) {
        vec2 dir = vec2(-((nw+ne)-(sw+se)), (nw+sw)-(ne+se));
        float reduce = max((nw+ne+sw+se)*0.03125, 0.0078125);
        dir = clamp(dir/(min(abs(dir.x),abs(dir.y))+reduce),vec2(-8.0),vec2(8.0))*px;
        vec3 a = 0.5*(texture(screen_texture,uv+dir*(-1.0/6.0)).rgb + texture(screen_texture,uv+dir*(1.0/6.0)).rgb);
        vec3 b = a*0.5+0.25*(texture(screen_texture,uv-dir*0.5).rgb+texture(screen_texture,uv+dir*0.5).rgb);
        float lb = luminance(b);
        result = quality < 1.5 || lb < lo || lb > hi ? a : b;
    }
    COLOR = vec4(result, 1.0);
}
