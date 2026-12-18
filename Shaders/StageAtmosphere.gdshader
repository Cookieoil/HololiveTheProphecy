shader_type canvas_item;
render_mode unshaded;

// The air in front of the stage's planes: a slow band of haze drifting between the far
// planes and the unit row, a vignette that frames the picture and deepens while a zoom cut
// holds, and the cinema bars a shot closes over the frame. Three jobs in one shader because
// they share the same full-screen pass - a `mode` picks which half runs.
//
// The clock is a uniform rather than TIME on purpose: the stage advances it, so a player
// who asked for reduced motion gets a still picture instead of one that keeps drifting,
// and a capture at `--fixed-fps 60` is comparable pixel for pixel.

uniform int mode : hint_range(0, 2) = 0;
// Seconds of drift, pushed in by Scenes/BattleScene/BattleStage.gd.
uniform float drift = 0.0;
uniform vec3 mist_color : source_color = vec3(0.62, 0.56, 0.72);
uniform float mist_strength : hint_range(0.0, 1.0) = 0.16;
uniform float mist_scale : hint_range(0.5, 12.0) = 3.0;
uniform vec3 vignette_color : source_color = vec3(0.03, 0.02, 0.05);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.46;
// Raised to 1 while a zoom cut holds, so the corners close in with the punch.
uniform float dim : hint_range(0.0, 1.0) = 0.0;

group_uniforms Letterbox;
// How far the cinema bars have closed over the picture: 0 at rest, 1 at the deepest beat.
uniform float letterbox : hint_range(0.0, 1.0) = 0.0;
uniform float letterbox_strength : hint_range(0.0, 1.0) = 0.92;
uniform float letterbox_depth : hint_range(0.0, 0.45) = 0.16;
uniform float letterbox_feather : hint_range(0.01, 0.5) = 0.13;
uniform float letterbox_blur : hint_range(0.0, 24.0) = 10.0;
uniform vec3 letterbox_color : source_color = vec3(0.012, 0.012, 0.02);
group_uniforms;

// Only the cinema bars read it, and only while they are open: BattleStage keeps the
// BackBufferCopy in front of them hidden at rest, so a still board pays for no copy.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;

const int BLUR_TAPS = 12;
const float GOLDEN_ANGLE = 2.39996323;

// A disc blur spread on a golden-angle spiral, so the taps land quasi-randomly instead of
// on a grid that would tile the artefact back into the picture. The screen built-ins are
// read in fragment() and handed in, because Godot only registers them there.
vec3 frosted(vec2 uv, vec2 pixel, float radius) {
	if (radius <= 0.25) {
		return texture(screen_tex, uv).rgb;
	}
	vec3 sum = texture(screen_tex, uv).rgb;
	for (int i = 0; i < BLUR_TAPS; i++) {
		float fi = float(i) + 1.0;
		float angle = fi * GOLDEN_ANGLE;
		float spread = sqrt(fi / float(BLUR_TAPS)) * radius;
		sum += texture(screen_tex, uv + vec2(cos(angle), sin(angle)) * spread * pixel).rgb;
	}
	return sum / float(BLUR_TAPS + 1);
}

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
	} else if (mode == 1) {
		vec2 p = uv - vec2(0.5);
		p.x *= aspect;
		float radius = length(p);
		float frame = smoothstep(0.30, 0.92, radius);
		float strength = clamp(vignette_strength + dim * 0.45, 0.0, 1.0);
		COLOR = vec4(vignette_color, frame * strength);
	} else {
		float open = clamp(letterbox, 0.0, 1.0);
		if (open <= 0.001) {
			COLOR = vec4(0.0);
		} else {
			// Both bars grow out of their own edge of the frame, so the picture keeps its
			// middle and only the top and bottom close over.
			float depth = open * letterbox_depth;
			float feather = max(open * letterbox_feather, 0.001);
			float edge = min(uv.y, 1.0 - uv.y);
			// The black core, and a frost that reaches further in than it does: that
			// difference is what makes the bar read as a gradient and not a rectangle.
			float solid = 1.0 - smoothstep(depth, depth + feather, edge);
			float frost = 1.0 - smoothstep(depth, depth + feather * 2.6, edge);
			vec3 sharp = texture(screen_tex, uv).rgb;
			vec3 soft = frosted(uv, SCREEN_PIXEL_SIZE, letterbox_blur * frost);
			vec3 picture = mix(sharp, soft, frost) * (1.0 - frost * 0.18);
			COLOR = vec4(
				mix(picture, letterbox_color, solid),
				max(solid, frost * 0.34) * letterbox_strength
			);
		}
	}
}