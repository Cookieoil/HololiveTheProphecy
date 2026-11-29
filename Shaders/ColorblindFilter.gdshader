shader_type canvas_item;
render_mode unshaded;

// Daltonisation: simulate the cone response the player is missing, then push the
// difference back into the channels that still work. The simulation matrices are
// the Brettel/Vienot LMS approximations the common daltonize filters use, so a
// protanope keeps the red/green difference as a luminance and blue/yellow one.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform int mode : hint_range(0, 3) = 0;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

vec3 protanopia_simulate(vec3 c) {
	return vec3(
		dot(c, vec3(0.152286, 1.052583, -0.204868)),
		dot(c, vec3(0.114503, 0.786281, 0.099216)),
		dot(c, vec3(-0.003882, -0.048116, 1.051998))
	);
}

vec3 deuteranopia_simulate(vec3 c) {
	return vec3(
		dot(c, vec3(0.367322, 0.860646, -0.227968)),
		dot(c, vec3(0.280085, 0.672501, 0.047413)),
		dot(c, vec3(-0.011820, 0.042940, 0.968881))
	);
}

vec3 tritanopia_simulate(vec3 c) {
	return vec3(
		dot(c, vec3(1.255528, -0.076749, -0.178779)),
		dot(c, vec3(-0.078411, 0.930809, 0.147602)),
		dot(c, vec3(0.004733, 0.691367, 0.303900))
	);
}

vec3 simulate(vec3 c, int kind) {
	if (kind == 1) {
		return protanopia_simulate(c);
	}
	if (kind == 2) {
		return deuteranopia_simulate(c);
	}
	return tritanopia_simulate(c);
}

void fragment() {
	vec4 source = texture(screen_texture, SCREEN_UV);
	if (mode == 0 || intensity <= 0.0) {
		COLOR = source;
	} else {
		vec3 base = clamp(source.rgb, 0.0, 1.0);
		vec3 error = base - clamp(simulate(base, mode), 0.0, 1.0);
		vec3 corrected;
		if (mode == 3) {
			// Blue is the lost channel: move its difference into red and green.
			corrected = base + vec3(error.b * 0.7 + error.r, error.b * 0.7 + error.g, 0.0);
		} else {
			// Red and green are the lost pair: move their difference into green and blue.
			corrected = base + vec3(0.0, error.r * 0.7 + error.g, error.r * 0.7 + error.b);
		}
		COLOR = vec4(mix(base, clamp(corrected, 0.0, 1.0), intensity), source.a);
	}
}
