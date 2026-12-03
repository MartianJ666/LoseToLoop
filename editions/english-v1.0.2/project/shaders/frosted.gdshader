shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float strength : hint_range(0.0,1.0)=0.75;
uniform vec4 tint : source_color=vec4(0.035,0.075,0.085,1.0);
void fragment(){
    vec3 behind=textureLod(screen_texture,SCREEN_UV,3.0).rgb;
    float grain=fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453)-0.5;
    COLOR=vec4(mix(behind,tint.rgb,0.64)+grain*0.012,strength);
}
