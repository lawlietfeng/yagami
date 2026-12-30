shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float lift;
uniform float pace;
uniform float fall;
uniform float gust;
uniform float knee;
uniform float rear;
uniform float angle;
void vertex() {
	// 仅腰线以下的衣片会运动。前后层受风有相位差。
	float depth=smoothstep(0.13,1.0,UV.y);
	float seam=smoothstep(0.07,0.43,UV.y);
	float influence=depth*0.61+seam*UV.y*0.39;
	float phase=clock*3.4-UV.y*6.1+UV.x*2.0-rear*0.68;
	float billow=sin(phase)+sin(1.94*phase+0.6)*0.28;
	float train=1.0-smoothstep(0.0,0.97,UV.x);
	float flare=lift*(1.0-0.27*rear);
	vec2 q=VERTEX-vec2(326.0,76.0);
	float a=(0.07*gust+flare*0.46+fall*0.52+angle+billow*0.035)*seam;
	a+=knee*0.22*seam*(1.0-rear);
	float sa=sin(a), ca=cos(a);
	vec2 turn=vec2(q.x*ca-q.y*sa, q.x*sa+q.y*ca);
	turn.y-=influence*(11.0*gust+billow*(13.0+18.0*pace)+
		(23.0+66.0*train)*lift + 48.0*fall);
	turn.x-=influence*((16.0+pace*20.0)*billow+15.0*gust+20.0*train*pace);
	VERTEX=vec2(326.0,76.0)+turn;
}
