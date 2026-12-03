shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 grid_size=vec2(640.0,360.0);
void fragment(){
    vec2 uv=(floor(SCREEN_UV*grid_size)+0.5)/grid_size;
    vec3 c=textureLod(screen_texture,uv,0.0).rgb;
    c=floor(c*31.0+0.5)/31.0;
    COLOR=vec4(c,1.0);
}
