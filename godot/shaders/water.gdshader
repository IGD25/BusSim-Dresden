shader_type spatial;
render_mode cull_disabled;
// Fluss: dunkles Grünblau, bewegte Wellen über Normalen, starke Spiegelung bei flachem Blick

uniform vec3 deep : source_color = vec3(0.06, 0.12, 0.12);
uniform vec3 shallow : source_color = vec3(0.12, 0.2, 0.18);
uniform vec2 flow = vec2(0.35, 0.12);
uniform float night = 0.0;

varying vec3 wpos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float waves(vec2 p) {
	float t = TIME;
	float h = vnoise(p * 0.35 + flow * t * 0.4) * 0.5;
	h += vnoise(p * 0.9 - flow.yx * t * 0.7 + 3.0) * 0.3;
	h += vnoise(p * 2.3 + flow * t * 1.3 + 7.0) * 0.2;
	return h;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float e = 0.15;
	float h = waves(p);
	float hx = waves(p + vec2(e, 0.0));
	float hz = waves(p + vec2(0.0, e));
	vec3 n = normalize(vec3(-(hx - h) / e * 0.35, 1.0, -(hz - h) / e * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float m = vnoise(p * 0.02);
	ALBEDO = mix(deep, shallow, m * 0.6);
	ROUGHNESS = 0.04;
	METALLIC = 0.0;
	SPECULAR = 0.9;
}
