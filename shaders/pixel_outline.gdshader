shader_type canvas_item;

uniform bool outline_enabled = false;
uniform vec4 outline_color : source_color = vec4(0.98, 0.84, 0.45, 1.0);
// Outline thickness in texture pixels (1-3). Every pixel out to this distance is filled.
uniform int outline_width : hint_range(1, 3) = 1;

void fragment() {
	// In Godot 4, COLOR already = texture * modulate, so leave opaque pixels alone.
	vec4 tex = COLOR;
	if (!outline_enabled || tex.a > 0.1) {
		COLOR = tex;
	} else {
		float neighbor_alpha = 0.0;
		for (int d = 1; d <= 3; d++) {
			if (d > outline_width) break;
			vec2 px = TEXTURE_PIXEL_SIZE * float(d);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + px).a);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV - px).a);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
			neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
		}
		COLOR = neighbor_alpha > 0.1 ? outline_color : tex;
	}
}
