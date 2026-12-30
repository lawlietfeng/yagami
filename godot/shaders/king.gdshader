shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float gust;
uniform float regard;
uniform float closed;
uniform sampler2D lid : source_color, filter_linear;

void vertex() {
	vec2 p=VERTEX;
	// 肩膀随呼吸起落。支撑手、鞋底和剑尖始终固定。
	float inhale=sin(clock*1.55-0.25)+0.23*sin(clock*3.1+0.24);
	float core=smoothstep(183.0,401.0,p.x)*(1.0-smoothstep(411.0,1077.0,p.y));
	float head=(1.0-smoothstep(286.0,429.0,p.y))*smoothstep(295.0,373.0,p.x);
	float bow=sin(clock*0.84+1.05)*0.0065 + 0.016*regard;
	vec2 rel=p-vec2(487.0,352.0);
	vec2 a=vec2(rel.y,-rel.x)*bow*head;
	p+=a;
	p.y-=core*inhale*6.3;
	p.x+=core*(1.9*sin(clock*1.55+0.3)-regard*2.7);
	// 风从肩后传到袍摆，衣领内侧和金边分别固定、放开。
	float cloth=smoothstep(595.0,821.0,VERTEX.x)*smoothstep(453.0,1264.0,VERTEX.y);
	float fold=sin(clock*2.1-UV.y*7.4+UV.x*3.8)+0.4*sin(clock*3.2-UV.y*9.0);
	p+=cloth*vec2(18.0*fold+16.0*gust,-13.0*fold-19.0*gust);
	float hair=smoothstep(534.0,741.0,VERTEX.x)*(1.0-smoothstep(422.0,555.0,VERTEX.y));
	p+=hair*vec2(7.1*sin(clock*2.6-UV.y*10.0),5.7*cos(clock*3.2-UV.x*12.0)-gust*11.0);
	VERTEX=p;
}
void fragment() {
	vec4 c=texture(TEXTURE,UV);
	vec2 q=(UV*vec2(1027.0,1531.0)-vec2(414.0,196.0))/vec2(40.0,24.0);
	if(closed>0.01 && q.x>0.0 && q.y>0.0 && q.x<1.0 && q.y<1.0) {
		vec4 l=texture(lid,q);
		c.rgb=mix(c.rgb,l.rgb,l.a*closed);
	}
	COLOR=c;
}
