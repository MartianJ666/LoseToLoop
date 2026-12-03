shader_type canvas_item;
render_mode unshaded;
uniform vec2 rect_size=vec2(48.0);
uniform vec4 fill_color : source_color=vec4(.125,.153,.153,.98);
uniform vec4 edge_color : source_color=vec4(.933,.898,.824,.18);
void fragment() {
	vec2 p=UV*rect_size-rect_size*.5;
	vec2 q=abs(p)-(rect_size*.5-vec2(24.0));
	float d=length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-23.0;
	float aa=max(fwidth(d)*.5,.0001);
	float cover=1.0-smoothstep(-aa,aa,d);
	float inner=1.0-smoothstep(-aa,aa,d+1.0);
	vec4 surface=mix(edge_color,fill_color,inner);
	COLOR*=vec4(surface.rgb,surface.a*cover);
}
