shader_type canvas_item;
render_mode blend_premul_alpha,unshaded;
// 透明子视口已包含预乘透明度，直接合成，保住灯晕和烟尘的细节。
void fragment(){
	COLOR=texture(TEXTURE,UV);
}
