shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform bool additive = false;
uniform sampler2D depth_atlas : filter_nearest, repeat_disable;
uniform vec2 cell;
uniform vec2 origin;
uniform float cell_size;
uniform vec3 path[12];
uniform int samples = 0;
varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// 残影上每一点取距离最近的剑尖轨迹深度，横斩转到身后时只遮住后半弧。
	vec2 at = local_pos + origin;
	if (samples > 0 && all(greaterThanEqual(at,vec2(0.))) && all(lessThan(at,vec2(cell_size)))) {
		float surface = texelFetch(depth_atlas,ivec2(cell+floor(at)),0).r*255.;
		if (surface < 254.) {
			float nearest = 1e5;
			float z = path[0].z;
			for (int i=0; i<samples; i++) {
				vec3 a = path[max(i-1,0)];
				vec3 b = path[i];
				vec2 line = b.xy-a.xy;
				float u = clamp(dot(local_pos-a.xy,line)/max(dot(line,line),.01),0.,1.);
				vec3 p = mix(a,b,u);
				vec2 gap = p.xy-local_pos;
				float d = dot(gap,gap);
				if (d<nearest) {
					nearest=d;
					z=p.z;
				}
			}
			if (surface+1.5 < 128.+z) { discard; }
		}
	}
	// 光层只叠加亮度，不给透明视口写入额外遮挡。
	COLOR = vec4(COLOR.rgb * COLOR.a, additive ? 0. : COLOR.a);
}
