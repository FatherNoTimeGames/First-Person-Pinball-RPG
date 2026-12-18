shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform float height = 2.25;
varying vec3 n;
varying float elevation;

void vertex() {
	n = NORMAL;
	elevation = VERTEX.y / height + 0.5;
}

void fragment() {
	// Faceted test weights with a recessed strip of illuminated sensors.
	vec3 base = vec3(0.085, 0.12, 0.16);
	vec3 paint = tint.rgb;
	float top = abs(n.y);
	vec3 col = paint;
	if (top > 0.5) {
		float ring = length(fract(UV * 2.0) - vec2(0.5));
		if (ring > 0.25 && ring < 0.41) col = base;
	} else {
		float y = elevation;
		float u = abs(fract(UV.x * 8.0) - 0.5);
		float facing = dot(n.xz, normalize(vec2(-0.5, 0.86)));
		float shade = 0.67 + 0.28 * facing;
		if (y < 0.15 || y > 0.95 || (y > 0.55 && y < 0.84)) col = base;
		if (y < 0.10 && u < 0.38) col = base * 1.8;
		if (y > 0.24 && y < 0.51 && u > 0.45) col = base;
		if (y > 0.29 && y < 0.43 && u < 0.23) col = base;
		if (y > 0.60 && y < 0.79 && u < 0.38) col = base * 1.6;
		col *= shade;
		if (y > 0.64 && y < 0.75 && u < 0.21) col = mix(paint, vec3(1.0),0.65);
		if (abs(y - 0.18) < 0.018 || abs(y - 0.87) < 0.016) col = paint;
	}
	ALBEDO = col;
}
