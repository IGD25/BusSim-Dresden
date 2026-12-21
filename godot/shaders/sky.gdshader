shader_type sky;
// Himmel mit Farbverlauf, Sonnenscheibe, Wolken und Sternen. Tageszeit über Uniforms aus gfx.gd.

uniform vec3 zenith : source_color = vec3(0.22, 0.42, 0.78);
uniform vec3 horizon : source_color = vec3(0.68, 0.78, 0.9);
uniform vec3 ground_col : source_color = vec3(0.32, 0.33, 0.33);
uniform vec3 sun_col : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_shade : source_color = vec3(0.55, 0.6, 0.68);
uniform float cloud_cover = 0.5;
uniform vec2 cloud_offset = vec2(0.0);
uniform float night = 0.0;
uniform float overcast = 0.0;
uniform float dusk = 0.0;
uniform float sun_size = 0.9997;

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

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * vnoise(p);
		p = p * 2.02 + vec2(3.1, 1.7);
		a *= 0.5;
	}
	return s;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = mix(horizon, zenith, pow(clamp(h, 0.0, 1.0), 0.5));
	col = mix(col, ground_col, (1.0 - smoothstep(-0.08, 0.0, h)));
	float sd = clamp(dot(d, LIGHT0_DIRECTION), 0.0, 1.0);
	float clear = 1.0 - overcast;
	float sunlight = clear * (1.0 - night);
	// Gegenüber der Abendsonne bleibt der Himmel kühl. Der Horizont glüht nur in Sonnenrichtung.
	float band = 1.0 - smoothstep(0.0, 0.48, abs(h));
	col = mix(col, vec3(0.27, 0.24, 0.38), dusk * band * (1.0 - sd) * clear);
	col += sun_col * sunlight * (0.25 * pow(sd, 8.0) + 1.1 * pow(sd, 180.0));
	col += vec3(1.0, 0.36, 0.10) * band * dusk * sunlight * pow(sd, 3.0);
	if (!AT_CUBEMAP_PASS) {
		float disk = smoothstep(sun_size, sun_size + 0.0002, sd);
		col += sun_col * disk * clear * mix(22.0, 0.7, night);
	}
	if (night > 0.01 && h > 0.0) {
		vec2 sp = d.xz / (h + 0.3) * 220.0;
		float st = step(0.997, hash12(floor(sp)));
		col += vec3(0.9, 0.92, 1.0) * st * night * clear * smoothstep(0.0, 0.3, h);
	}
	// Zwei Abtastungen wie bisher. Die Differenz beleuchtet die sonnenzugewandten Ränder.
	if (h > 0.0) {
		vec2 uv = (d.xz / (h + 0.08) * vec2(1.65, 2.3) + cloud_offset) * 0.7;
		float c = fbm(uv);
		float edge = 1.0 - cloud_cover;
		float cov = smoothstep(edge, edge + 0.19, c);
		float c2 = fbm(uv + LIGHT0_DIRECTION.xz * 0.10);
		float shade = clamp((c - c2) * 4.0 + 0.68 - 0.35 * c, 0.0, 1.0);
		vec3 cc = mix(cloud_shade, cloud_lit, shade);
		cc = mix(cc, mix(zenith, horizon, shade * 0.86), overcast * 0.92);
		float rim = cov * (1.0 - cov) * 4.0;
		cc += sun_col * sunlight * pow(sd, 5.0) * (0.28 + 0.85 * rim);
		col = mix(col, cc, cov * smoothstep(0.0, 0.11, h) * 0.97);
	}
	COLOR = col;
}
