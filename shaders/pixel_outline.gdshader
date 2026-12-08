shader_type canvas_item;

uniform bool outline_enabled = false;
uniform vec4 outline_color : source_color = vec4(0.98, 0.84, 0.45, 1.0);
uniform float outline_width : hint_range(1.0, 2.0, 1.0) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (!outline_enabled) {
		COLOR = tex;
	} else if (tex.a > 0.1) {
		COLOR = tex;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
		float neighbor_alpha = 0.0;
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		if (neighbor_alpha > 0.1) {
			COLOR = outline_color;
		} else {
			COLOR = tex;
		}
	}
}
