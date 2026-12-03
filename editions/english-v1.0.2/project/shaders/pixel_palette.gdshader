shader_type canvas_item;
render_mode unshaded;
uniform vec4 palette[32];
void fragment(){
    vec4 source=texture(TEXTURE,UV);
    float best=1000.0;
    vec3 chosen=palette[0].rgb;
    for(int i=0;i<32;i++){
        vec3 delta=source.rgb-palette[i].rgb;
        float distance=dot(delta*delta,vec3(0.7,1.0,0.8));
        if(distance<best){best=distance;chosen=palette[i].rgb;}
    }
    COLOR=vec4(chosen,source.a);
}
