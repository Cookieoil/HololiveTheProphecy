shader_type canvas_item;
render_mode unshaded;

// The air in front of the stage's planes: a slow band of haze drifting between the far
// planes and the unit row, and a vignette that frames the picture and deepens while a
// zoom cut holds. Two jobs in one shader because they share the same noise and the same
// full-screen pass - a `mode` picks which half runs.
//
// The clock is a uniform rather than TIME on purpose: the stage advances it, so a player
// who asked for reduced motion gets a still picture instead of one that keeps drifting,
// and a capture at `--fixed-fps 60` is comparable pixel for pixel.

uniform int mode : hint_range(0, 1) = 0;
// Seconds of drift, pushed in by Scenes/BattleScene/BattleStage.gd.
uniform float drift = 0.0;
uniform vec3 mist_color : source_color = vec3(0.62, 0.56, 0.72);
uniform float mist_strength : hint_range(0.0, 1.0) = 0.16;
uniform float mist_scale : hint_range(0.5, 12.0) = 3.0;
uniform vec3 vignette_color : source_color = vec3(0.03, 0.02, 0.05);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.46;
// Raised to 1 while a zoom cut holds, so the corners close in with the punch.
uniform float dim : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(cell);
	float b = hash(cell + vec2(1.0, 0.0));
	float c = hash(cell + vec2(0.0, 1.0));
	float d = hash(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// Measured here rather than in a helper: Godot only registers the screen built-ins
	// inside the entry point, so a helper that reaches for SCREEN_PIXEL_SIZE will not compile.
	float aspect = (1.0 / SCREEN_PIXEL_SIZE.x) / max(1.0 / SCREEN_PIXEL_SIZE.y, 0.0001);
	if (mode == 0) {
		// Two octaves at different speeds and directions, so the band never reads as one
		// texture sliding past. It is thickest at the ground line and thins out overhead.
		vec2 p = vec2(uv.x * aspect, uv.y);
		float near = value_noise(p * mist_scale + vec2(drift * 0.06, 0.0));
		float far = value_noise(p * mist_scale * 2.3 + vec2(-drift * 0.11, 3.7));
		float band = smoothstep(0.10, 0.95, uv.y);
		float alpha = (near * 0.62 + far * 0.38) * band * mist_strength;
		COLOR = vec4(mist_color, alpha);
	} else {
		vec2 p = uv - vec2(0.5);
		p.x *= aspect;
		float radius = length(p);
		float frame = smoothstep(0.30, 0.92, radius);
		float strength = clamp(vignette_strength + dim * 0.45, 0.0, 1.0);
		COLOR = vec4(vignette_color, frame * strength);
	}
}