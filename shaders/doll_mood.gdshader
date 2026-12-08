shader_type canvas_item;
// Homesick player mood: sadness drains and cools his colours; burn marks
// (stable across animation frames, pixelated) spread across him as memories return.

uniform float sadness : hint_range(0.0, 1.0) = 0.0;
uniform float burn : hint_range(0.0, 1.0) = 0.0;
uniform vec4 char_color : source_color = vec4(0.10, 0.075, 0.065, 1.0);
uniform vec4 ember_color : source_color = vec4(0.56, 0.04, 0.05, 1.0);
uniform float pixel_size = 4.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// Blood (strongly red pixels, e.g. the spot on the bandage) keeps its colour.
	bool is_blood = c.r > 0.5 && c.g < 0.3 && c.b < 0.3;
	vec3 original = c.rgb;

	// Sadness: desaturate, cool and dim.
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 sad = mix(c.rgb, vec3(g) * vec3(0.86, 0.92, 1.08), 0.8) * 0.88;
	c.rgb = mix(c.rgb, sad, sadness);

	// Burn marks: noise in the sprite's local space, snapped to the pixel grid.
	vec2 p = floor(local_pos / pixel_size) * pixel_size;
	float n = noise(p * 0.03) * 0.65 + noise(p * 0.085 + 7.3) * 0.35;
	float threshold = 1.0 - burn * 0.62;
	float charred = step(threshold, n);
	float edge = step(threshold - 0.05, n) - charred;
	if (burn > 0.001) {
		c.rgb = mix(c.rgb, ember_color.rgb, edge * 0.85);
		c.rgb = mix(c.rgb, char_color.rgb, charred);
	}

	if (is_blood) {
		c.rgb = original;
	}

	COLOR = c;
}
