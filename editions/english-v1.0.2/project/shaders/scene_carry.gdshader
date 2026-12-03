shader_type canvas_item;
uniform float progress : hint_range(0.0,1.0)=0.0;
uniform vec2 origin=vec2(0.5);
uniform int transition_kind=0;
uniform bool reduced=false;
uniform float viewport_aspect=1.7778;
void fragment(){
    vec2 uv=UV;
    float alpha=1.0;
    if(!reduced){
        float p=progress*progress*(3.0-2.0*progress);
        if(transition_kind==2){
            // Open a physical aperture at the selected object. No cross-dissolve.
            uv=origin+(UV-origin)*(1.0-p*0.04);
            vec2 metric=vec2(viewport_aspect,1.0);
            float edge=length((UV-origin)*metric);
            float reach=length(max(origin,vec2(1.0)-origin)*metric)+0.005;
            alpha=step(p*reach,edge);
        }else if(transition_kind==3){
            // The memory opens like a pair of doors.
            float side=UV.x<0.5 ? -1.0 : 1.0;
            uv.x-=side*p*0.5;
            alpha=step(p*0.5,abs(UV.x-0.5));
        }else if(transition_kind==4){
            uv.x=UV.x-p;
            alpha=step(p,UV.x);
        }else if(transition_kind==1){
            uv.x+=p;
            alpha=step(UV.x,1.0-p);
        }else{
            uv=origin+(UV-origin)*(1.0-p*0.035);
            vec2 metric=vec2(viewport_aspect,1.0);
            float radius=length((UV-origin)*metric);
            float reach=length(max(origin,vec2(1.0)-origin)*metric)+0.005;
            alpha=step(p*reach,radius);
        }
    }else{
        alpha=0.0;
    }
    if(progress<0.001){alpha=1.0;}
    COLOR=vec4(texture(TEXTURE,uv).rgb,clamp(alpha,0.0,1.0));
}
