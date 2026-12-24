shader_type canvas_item;
render_mode unshaded;

// Fake-3D card warp (Legends of Runeterra style flip, no real 3D involved).
//
// The quad never moves or resizes: every pixel is ray-cast from a virtual
// pinhole camera through the card plane, so the texture inside the quad is
// perspective-warped into a true 3D trapezoid. Because the projection is an
// exact ray/plane intersection the card is pixel-identical to a plain quad when
// x_rot and y_rot are both 0, whatever the field of view.
//
//   camera -> origin, looking down +Z
//   card   -> centred on (0, 0, depth), rotated by Ry(yaw) * Rx(pitch)
//   image  -> the quad itself, so the unrotated mapping is exactly 1:1
//
// `quad_size` is the padded quad in logical pixels and must match the
// SubViewport's logical size. The padding is what keeps the stretched near
// corners of a strongly tilted card inside the quad instead of clipping them.
// `card_size` is the visible card body centred inside that padding.
//
// The printed side samples TEXTURE (the SubViewport holding the whole card).
// The back side paints an ornate procedural card back on the very same 3D
// plane, so flipping past 90 degrees never seams, pops or z-fights. The middle
// of that back is the `back_logo` image, of any size, shape or format, which
// the shader fits and blends itself.
//
// Two lights, kept apart on purpose:
//   * the deal's light - a hand-space whip band (`sweep_*`) plus a key-light lobe that
//     catches the card as its pose turns (`spec_*`, `fresnel_*`), screened in by luminance
//     so warm highlights lift the art instead of washing dark ink to grey;
//   * the merge's gleam - one stripe wiped by `sheen_progress`, still added straight on
//     top, so a merge unfolds exactly as it did before the deal learned to light itself.
// With `sweep_center` off the hand, `y_rot`/`x_rot` flat and `sheen_progress` negative,
// every light term is zero and the shader returns the texture untouched.

// Field of view measured across the card width. Lower = stronger perspective.
uniform float fov : hint_range(10.0, 170.0) = 20.0;
// Yaw (flip) and pitch (tilt) in degrees.
uniform float y_rot : hint_range(-180.0, 180.0) = 0.0;
uniform float x_rot : hint_range(-180.0, 180.0) = 0.0;

uniform vec2 quad_size = vec2(140.0, 185.0);
uniform vec2 card_size = vec2(100.0, 145.0);
uniform float corner_radius = 6.0;
uniform float edge_softness : hint_range(0.0, 3.0) = 1.0;

// Paint the procedural card back while the printed side faces away.
uniform bool draw_back = true;

// The merge's gleam ribbon: `sheen_progress` walks one narrow stripe along the diagonal
// while a forged card unfolds. 0 enters past the bottom-left corner, 1 leaves past the
// top-right one, and a negative value means no gleam at all - the state a card at rest is
// left in. The stripe is deliberately narrow, because a wide wash hides the art underneath
// and reads as a flash rather than as a gloss passing over it, and `sheen_trail` hangs a
// thinner streak behind it: the pair together is what makes the sweep read as lacquer
// instead of as a bright bar.
uniform float sheen_progress : hint_range(-1.0, 2.0) = -1.0;
uniform float sheen_strength : hint_range(0.0, 2.0) = 0.45;
uniform float sheen_width : hint_range(0.005, 0.3) = 0.055;
uniform float sheen_trail : hint_range(0.0, 0.4) = 0.115;
uniform float sheen_trail_strength : hint_range(0.0, 2.0) = 0.5;
// Share of the card's width in the ribbon's diagonal: 0.5 is a true 45 degrees.
uniform float sheen_angle : hint_range(0.0, 1.0) = 0.58;
uniform vec4 sheen_color : source_color = vec4(1.0, 0.98, 0.93, 1.0);

// Hand-space light sweep. `hand_u` runs 0..1 across the row of a deal, so every card of
// the batch evaluates the same moving band and the row reads as one roll of light instead
// of one stripe per card. -3 (and anything past ~2) is off the hand: no sweep at all.
uniform float hand_u_start = 0.0;
uniform float hand_u_end = 1.0;
uniform float sweep_center = -3.0;
uniform float sweep_width : hint_range(0.02, 0.8) = 0.185;
// How many band widths the trailing afterglow reaches behind the band centre.
uniform float sweep_tail_scale : hint_range(0.0, 6.0) = 2.7;
uniform float sweep_strength : hint_range(0.0, 2.0) = 0.3;
uniform float sweep_wobble : hint_range(0.0, 0.2) = 0.02;
// Diagonal lean in hand units across the card height: 0 is upright, positive leans the
// top of the band ahead of the bottom.
uniform float sweep_slant = 0.0;
uniform float sweep_phase = 0.0;

// Pose-coupled key light. Direction toward the light in camera space (camera looks down
// +Z, so negative z is in front of the card and negative y is up).
uniform vec3 key_light_dir = vec3(-0.75, -0.34, -0.42);
uniform float spec_strength : hint_range(0.0, 2.0) = 0.3;
uniform float spec_shininess : hint_range(1.0, 64.0) = 4.0;
// How far the card's domed normal leans at its edge; spreads the glint into a wipe.
uniform float spec_dome : hint_range(0.0, 2.0) = 0.5;
// Tilt from flat (0..1) at which the glint is fully on; keeps a resting card glint-free.
uniform float spec_flat_cutoff : hint_range(0.001, 0.5) = 0.14;
// Grazing-angle rim catch as the card turns edge on; zero when it faces the camera.
uniform float fresnel_strength : hint_range(0.0, 1.0) = 0.16;
// How much the cardstock grain modulates the highlights.
uniform float grain_strength : hint_range(0.0, 1.0) = 0.1;

// Card back palette.
uniform vec4 back_deep : source_color = vec4(0.035, 0.042, 0.105, 1.0);
uniform vec4 back_mid : source_color = vec4(0.115, 0.135, 0.295, 1.0);
uniform vec4 back_gold : source_color = vec4(0.965, 0.795, 0.400, 1.0);
uniform vec4 back_cyan : source_color = vec4(0.470, 0.890, 1.000, 1.0);

// Emblem painted in the middle of the back. Any resolution, any aspect ratio
// and any format is accepted: the image is contained inside a centred square of
// `back_logo_size` card pixels - letterboxed rather than squashed - and blended
// by its own alpha. While `draw_logo` is false, or no texture is set at all,
// the back keeps the drawn prophecy star, so a missing emblem is never a hole.
uniform sampler2D back_logo : source_color, filter_linear_mipmap, repeat_disable;
uniform bool draw_logo = false;
// Side of the square, in card pixels, the emblem is fitted into.
uniform float back_logo_size : hint_range(0.0, 145.0) = 34.0;
uniform float back_logo_strength : hint_range(0.0, 1.0) = 1.0;

// The built-in fragment COLOR already has TEXTURE baked in, and the card is
// sampled at a warped UV, so the CanvasItem modulate (and every inherited one)
// is carried across by hand.
varying vec4 v_modulate;
// Plane-local ray for this pixel. It is linear in UV, so interpolation between
// the four quad corners is exact.
varying vec3 v_ray;

mat3 card_rotation() {
	float cy = cos(radians(y_rot));
	float sy = sin(radians(y_rot));
	float cx = cos(radians(x_rot));
	float sx = sin(radians(x_rot));
	mat3 yaw = mat3(
		vec3(cy, 0.0, -sy),
		vec3(0.0, 1.0, 0.0),
		vec3(sy, 0.0, cy)
	);
	mat3 pitch = mat3(
		vec3(1.0, 0.0, 0.0),
		vec3(0.0, cx, sx),
		vec3(0.0, -sx, cx)
	);
	return yaw * pitch;
}

// Distance from the pinhole camera to the card centre, in logical pixels.
float camera_depth() {
	return 0.5 * card_size.x / max(tan(radians(fov) * 0.5), 0.0001);
}

float sd_rounded_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
}

void vertex() {
	v_modulate = COLOR;
	v_ray = transpose(card_rotation()) * vec3((UV - 0.5) * quad_size, camera_depth());
}

// A soft-edged plateau: full strength across the ribbon's middle, feathering over
// its outer edge. `d` is the signed offset from the ribbon's centre line in card
// units and `width` its half width, so the feather is the outer 45% of it - wide
// enough that the stripe never shimmers or reads as a hard-edged rectangle.
float gloss_ribbon(float d, float width) {
	return 1.0 - smoothstep(0.55, 1.0, abs(d) / max(width, 0.0005));
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise for organic cardstock mottling (no periodic weave to go plaid).
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Cardstock fibre: two octaves of soft value noise, low contrast, 0..1. Kept well below
// screen Nyquist so it reads as paper tooth under the light instead of static.
float card_grain(vec2 px) {
	float soft = value_noise(px * 0.12) * 0.65
		+ value_noise(px * 0.33 + vec2(19.0, 7.0)) * 0.35;
	return clamp(soft, 0.0, 1.0);
}

// Slightly domed normal: the face leans with the pixel offset, so a turning normal wipes
// the highlight across the art instead of flashing the flat plane all at once.
// `side` is +1 for the printed face (normal -Z) and -1 for the painted back (+Z).
vec3 card_normal(vec2 card_uv, float side) {
	vec2 off = (card_uv - 0.5) * 2.0;
	return normalize(vec3(off.x * spec_dome, off.y * spec_dome, -side));
}

// Blinn half-vector catch against the key light, gated off near flat so a resting card
// carries no constant glint.
float specular_catch(vec3 n_local, vec3 view_local, vec3 light_local, vec3 plane_normal) {
	vec3 h = normalize(light_local + view_local);
	float ndh = max(dot(n_local, h), 0.0);
	float lobe = pow(ndh, max(spec_shininess, 1.0));
	float tilt = 1.0 - clamp(abs(plane_normal.z), 0.0, 1.0);
	float gate = smoothstep(0.0, max(spec_flat_cutoff, 0.0001), tilt);
	return lobe * spec_strength * gate;
}

// Grazing-angle rim catch: zero facing the camera, brightest near edge on.
float fresnel_rim(vec3 n_local, vec3 view_local) {
	float ndv = clamp(dot(n_local, view_local), 0.0, 1.0);
	return pow(1.0 - ndv, 4.0) * fresnel_strength;
}

// One soft light roll in hand space: a smooth bell with no leading edge, a broader
// trailing afterglow and two low-frequency sways. Both read `hand_u`, so the roll stays
// continuous across card seams and reads as a single lamp passing over the row.
float sweep_ribbon(float hand_u, vec2 card_uv) {
	float sway = sin(hand_u * 9.0 + card_uv.y * 2.0 + sweep_phase) * sweep_wobble
		+ sin(hand_u * 19.0 - card_uv.y * 1.3 + sweep_phase * 1.7) * sweep_wobble * 0.45;
	float d = hand_u - sweep_center + (card_uv.y - 0.5) * sweep_slant + sway;
	float w = max(sweep_width, 0.001);
	float sigma = d >= 0.0 ? w : w * max(sweep_tail_scale, 0.001);
	return exp(-(d * d) / max(2.0 * sigma * sigma, 0.000001));
}

// Screen-blended gleam: lifts the art's own colour and warm paper tone instead of laying
// a flat white veil over dark ink. Bright trim catches slightly harder; the hottest core
// warms a little toward the light tint without clipping. Zero is the identity, which is
// what keeps a resting card pixel-identical to its texture.
vec3 apply_gleam(vec3 rgb, float gleam) {
	float luma = dot(rgb, vec3(0.299, 0.587, 0.114));
	float ink = mix(0.55, 1.0, smoothstep(0.10, 0.85, luma));
	float lift = clamp(gleam * 0.28 * ink, 0.0, 0.80);
	vec3 screened = 1.0 - (1.0 - rgb) * (1.0 - sheen_color.rgb * lift);
	float hot = smoothstep(0.55, 1.10, gleam);
	return mix(screened, sheen_color.rgb, clamp(hot * 0.12, 0.0, 0.20));
}

// The gleam this pixel catches, 0 when the card is at rest. One crisp stripe with a
// thin companion trailing behind it, both riding `sheen_progress` along the card's
// diagonal, so the sweep has a start the eye can see, a body that crosses the face,
// and an end it leaves by.
float card_sheen(vec2 card_uv) {
	if (sheen_progress < 0.0) {
		return 0.0;
	}
	float diagonal = card_uv.x * sheen_angle + (1.0 - card_uv.y) * (1.0 - sheen_angle);
	// EXIT: the far end carries the trail too, or it sits on the corner at 1 and snaps off.
	float centre = mix(-0.10, 1.0 + sheen_trail + sheen_width, sheen_progress);
	float main_band = gloss_ribbon(diagonal - centre, sheen_width);
	float trail_band = gloss_ribbon(diagonal - centre + sheen_trail, sheen_width * 0.42);
	return min((main_band + trail_band * sheen_trail_strength) * sheen_strength, 1.0);
}

// The emblem image, painted in the middle of the back. `card_uv` is the 0..1
// coordinate across the card body, so the emblem is measured in card pixels:
// that keeps its box square and centred whatever the card's own aspect ratio
// is. The image is contained inside that box - letterboxed rather than squashed
// - whatever shape it arrives in, and it is blended by its own alpha, so any
// resolution and any format lands as an emblem instead of a pasted rectangle.
vec4 card_back_logo(vec2 card_uv, float light, float merge_gleam) {
	float box = max(back_logo_size, 0.0);
	if (box <= 0.0) {
		return vec4(0.0);
	}

	// Card-local pixels -> 0..1 across the emblem box.
	vec2 box_uv = ((card_uv - 0.5) * card_size) / box + 0.5;

	// Contain fit. A texture the renderer cannot measure (0 x 0, e.g. an unset
	// uniform) falls back to a square instead of dividing by zero.
	vec2 tex_px = max(vec2(textureSize(back_logo, 0)), vec2(1.0));
	float aspect = tex_px.x / tex_px.y;
	vec2 logo_uv = box_uv;
	if (aspect >= 1.0) {
		// Wider than the box: fills the width, letterboxed top and bottom.
		logo_uv.y = (box_uv.y - 0.5) * aspect + 0.5;
	} else {
		// Taller than the box: fills the height, letterboxed left and right.
		logo_uv.x = (box_uv.x - 0.5) / aspect + 0.5;
	}

	// Anything outside the image is empty letterbox, not a smear of its edge.
	vec2 inside = step(vec2(0.0), logo_uv) * step(logo_uv, vec2(1.0));
	vec4 tex = texture(back_logo, logo_uv);
	float alpha = tex.a * inside.x * inside.y;

	// A one-pixel fade at the rim of the box, so an image that carries no alpha
	// of its own still reads as an emblem rather than a hard-edged rectangle.
	float rim = min(min(box_uv.x, 1.0 - box_uv.x), min(box_uv.y, 1.0 - box_uv.y)) * box;
	alpha *= smoothstep(0.0, 1.0, rim);

	// The same lacquer sheen the rest of the back wears, so the emblem reads as
	// varnished onto the card rather than floating above it.
	vec3 rgb = apply_gleam(tex.rgb, light * 0.55) + sheen_color.rgb * (merge_gleam * 0.8);
	return vec4(rgb, alpha * back_logo_strength);
}

// Ornate lacquered back, drawn directly on the warped plane.
// `p` is the card-local pixel offset, `card_uv` the matching 0..1 coordinate.
vec4 card_back_color(vec2 p, vec2 card_uv, float light, float merge_gleam) {
	float sd = sd_rounded_box(p, card_size * 0.5 - vec2(0.5), corner_radius);
	float aa = max(fwidth(sd), 0.6) * edge_softness;
	float body = 1.0 - smoothstep(-aa, aa, sd);
	if (body <= 0.001) {
		return vec4(0.0);
	}

	// Radial coordinate that respects the card aspect ratio.
	vec2 cc = card_uv - 0.5;
	vec2 shaped = cc * vec2(1.0, card_size.x / card_size.y);
	float radial = length(shaped);

	// Deep lacquer base with a soft core falloff.
	vec3 col = mix(back_mid.rgb, back_deep.rgb, smoothstep(0.06, 0.62, radial));

	// Faint diagonal brushed-silk striping.
	float stripes = sin((card_uv.x * 0.62 + card_uv.y * 0.38) * 34.0);
	col += vec3(0.020, 0.028, 0.045) * stripes;

	// Astral compass rings.
	float ring_outer = abs(radial - 0.300);
	float ring_inner = abs(radial - 0.168);
	col = mix(col, back_gold.rgb, (1.0 - smoothstep(0.003, 0.012, ring_outer)) * 0.55);
	col = mix(col, back_gold.rgb, (1.0 - smoothstep(0.002, 0.010, ring_inner)) * 0.40);

	// Centre emblem: the supplied image when there is one, and the drawn
	// prophecy star when there is not, so a back without an emblem is never a
	// blank hole.
	if (draw_logo) {
		vec4 logo = card_back_logo(card_uv, light, merge_gleam);
		col = mix(col, logo.rgb, logo.a);
	} else {
		// Eight-point prophecy star in the middle.
		float angle = atan(shaped.y, shaped.x);
		float petals = abs(cos(angle * 4.0));
		float star_radius = 0.052 + 0.125 * petals * petals * petals;
		float star = 1.0 - smoothstep(star_radius - 0.008, star_radius + 0.008, radial);
		col = mix(col, mix(back_cyan.rgb, back_gold.rgb, 0.35), star * 0.90);
		col += back_cyan.rgb * (1.0 - smoothstep(0.0, 0.055, radial)) * 0.45;
	}

	// Corner diamonds.
	vec2 corner = abs(cc) - vec2(0.355, 0.395);
	float diamond = abs(corner.x) + abs(corner.y);
	col = mix(col, back_gold.rgb, (1.0 - smoothstep(0.010, 0.019, diamond)) * 0.55);

	// Gold double frame hugging the silhouette.
	float line_aa = max(fwidth(sd), 0.5);
	col = mix(col, back_gold.rgb, (1.0 - smoothstep(0.0, line_aa * 2.0, abs(sd + 2.4))) * 0.85);
	col = mix(col, back_gold.rgb, (1.0 - smoothstep(0.0, line_aa * 1.8, abs(sd + 6.0))) * 0.40);

	// Edge vignette, so the back reads as a glossy curved object.
	col *= mix(0.60, 1.0, 1.0 - smoothstep(0.20, 0.50, radial));

	// The deal's light is screened in (it lifts the art's own colour), while the merge's
	// gleam is still added straight on top: two different events, two different looks.
	col = apply_gleam(col, light * 0.9);
	col += sheen_color.rgb * merge_gleam * 1.20;

	return vec4(col, body);
}

void fragment() {
	mat3 inv_rot = transpose(card_rotation());
	float depth = camera_depth();
	vec3 center_local = inv_rot * vec3(0.0, 0.0, depth);
	vec3 normal_local = inv_rot[2];

	// v_ray.z is dot(ray, normal): it vanishes exactly when the ray runs
	// parallel to the card plane, i.e. when the card is seen edge on.
	float denom = v_ray.z;
	if (abs(denom) < 0.0001) {
		discard;
	}
	// t < 0 means the intersection sits behind the camera.
	float t = center_local.z / denom;
	if (t <= 0.0) {
		discard;
	}

	// Card-local pixel offset from the card centre, plus the two 0..1
	// coordinates that follow from it: one across the whole quad (where the
	// composited card lives) and one across the card body itself.
	// Dividing by the wrong one zooms the quad into the texture and silently
	// shrinks the card, so quad_uv must use quad_size and card_uv card_size.
	vec2 p = t * v_ray.xy - center_local.xy;
	vec2 quad_uv = p / quad_size + 0.5;
	vec2 card_uv = p / card_size + 0.5;

	vec3 light_local = normalize(inv_rot * key_light_dir);
	vec3 view_local = normalize(-v_ray);
	float hand_u = mix(hand_u_start, hand_u_end, card_uv.x);
	float sweep = sweep_ribbon(hand_u, card_uv);
	float grain = card_grain(p);
	float grain_mod = 1.0 + grain_strength * (grain - 0.5) * 2.0;

	// The merge's stripe comes from the card's own material alone, so a card standing still
	// in the hand never wears one; the deal's band and glint are what a turning card adds.
	float merge_gleam = card_sheen(card_uv);

	vec4 out_color;
	if (normal_local.z > 0.0) {
		vec3 n_face = card_normal(card_uv, 1.0);
		float spec = specular_catch(n_face, view_local, light_local, normal_local);
		float rim = fresnel_rim(n_face, view_local);
		float light = max((sweep * sweep_strength + spec + rim) * grain_mod, 0.0);
		// Printed side: the composited card, perspective-warped.
		out_color = texture(TEXTURE, quad_uv);
		out_color.rgb = apply_gleam(out_color.rgb, light);
		out_color.rgb += sheen_color.rgb * (merge_gleam * out_color.a);
	} else if (draw_back) {
		vec3 n_back = card_normal(card_uv, -1.0);
		float spec = specular_catch(n_back, view_local, light_local, normal_local);
		float rim = fresnel_rim(n_back, view_local);
		float light = max((sweep * sweep_strength + spec + rim) * grain_mod, 0.0);
		out_color = card_back_color(p, card_uv, light, merge_gleam);
		if (out_color.a <= 0.001) {
			discard;
		}
	} else {
		discard;
	}

	COLOR = out_color * v_modulate;
}
