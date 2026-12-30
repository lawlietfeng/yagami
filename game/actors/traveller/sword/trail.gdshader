shader_type canvas_item;
render_mode unshaded;

uniform sampler2D depth_atlas : filter_nearest, repeat_disable;
uniform vec2 cell_offset;
uniform vec2 origin;
uniform float cell_size;
varying vec2 pixel;
varying float distance_y;

void vertex() {
	pixel = VERTEX + origin;
	distance_y = UV.x;
}

void fragment() {
	// 刃轨在角色后方时，由同一帧的正交深度遮挡；当前刃口保留一格亮边。
	if (all(greaterThanEqual(pixel, vec2(0.))) && all(lessThan(pixel, vec2(cell_size)))) {
		float surface = texelFetch(depth_atlas, ivec2(cell_offset + floor(pixel)), 0).r;
		if (surface * 255. + 1.5 < distance_y) {
			discard;
		}
	}
}
