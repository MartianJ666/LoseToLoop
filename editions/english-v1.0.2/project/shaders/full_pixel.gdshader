shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 output_size=vec2(1280.0,720.0);
uniform float pixel_scale=2.0;
void fragment(){
    ivec2 extent=textureSize(screen_texture,0);
    vec2 pixel=floor(SCREEN_UV*vec2(extent)/pixel_scale)*pixel_scale+floor(pixel_scale*0.5);
    ivec2 cell=clamp(ivec2(pixel),ivec2(0),extent-ivec2(1));
    // Fetch one physical texel; normalized sampling can blend adjacent strokes.
    vec3 color=texelFetch(screen_texture,cell,0).rgb;
    color=floor(color*31.0+0.5)/31.0;
    COLOR=vec4(color,1.0);
}
