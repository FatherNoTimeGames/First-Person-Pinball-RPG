shader_type spatial;
render_mode unshaded;

// A stationary rubber skirt, enamel shell and concentric crown on one cylinder.
uniform int kind = 0;
uniform float height = 3.2;
uniform float body_radius = 2.5;
varying vec3 local_normal;
varying vec3 local_pos;

void vertex() {
	local_normal = NORMAL;
	local_pos = VERTEX;
}

float band(float x, float center, float half_width) {
	float aa = max(0.001, fwidth(x) * 0.5);
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(x - center));
}

void fragment() {
	vec3 rubber = vec3(0.065, 0.091, 0.12);
	vec3 enamel = vec3(0.98, 0.255, 0.25);
	vec3 white = vec3(0.98, 0.98, 0.93);
	vec3 c;
	if (abs(local_normal.y) > 0.5) {
		float radius = length(local_pos.xz) / body_radius;
		c = mix(enamel, white, band(radius, 0.64, 0.065));
		c = mix(c, rubber, band(radius, 0.90, 0.06));
	} else {
		float y = local_pos.y / height + 0.5;
		float facing = dot(normalize(local_normal.xz), normalize(vec2(-0.48, 0.88)));
		float shade = 0.76 + 0.18 * facing + 0.11 * pow(max(0.0, facing), 12.0);
		float seam = abs(fract(UV.x * 20.0 + 0.5) - 0.5);
		c = mix(rubber, enamel, band(y, 0.52, 0.29));
		c = mix(c, enamel, band(y, 0.94, 0.052));
		c = mix(c, white, band(y, 0.70, 0.045) + band(y, 0.34, 0.018));
		c = mix(c, rubber, band(y, 0.49, 0.056) * band(seam, 0.0, 0.16));
		c *= shade * (0.55 + 0.45 * smoothstep(0.0, 0.21, y));
		c += white * 0.28 * band(y, 0.84, 0.018);
		c += enamel * 0.66 * band(y, 0.105, 0.018);
		if (kind != 0) {
			// Repeated metal collars stay the same height on both full-height supports.
			vec3 accent = kind == 1 ? vec3(0.22, 0.86, 0.94) : vec3(1.0, 0.68, 0.20);
			float elevation = y * height;
			float panel = fract(UV.x * (kind == 1 ? 16.0 : 8.0));
			float ring = abs(mod(elevation - 1.65 + 2.25, 4.5) - 2.25);
			c = mix(vec3(0.25, 0.33, 0.4), vec3(0.49, 0.55, 0.60), panel);
			c = mix(c, rubber, band(panel, 0.5, 0.055));
			c = mix(c, rubber, band(ring, 0.0, 0.69));
			c = mix(c, accent, band(ring, 0.0, 0.32) + band(ring, 0.53, 0.045));
			c *= shade * (0.55 + 0.45 * smoothstep(0.0, 0.7, elevation));
			c += accent * 0.42 * band(ring, 0.0, 0.055);
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(2.2));
}
