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
	float sd = dot(d, LIGHT0_DIRECTION);
	// Sonnenhof und Scheibe
	col += sun_col * pow(max(sd, 0.0), 8.0) * 0.35 * (1.0 - night);
	col += sun_col * pow(max(sd, 0.0), 200.0) * 1.2 * (1.0 - night);
	if (!AT_CUBEMAP_PASS) {
		col += sun_col * smoothstep(sun_size, sun_size + 0.0002, sd) * 25.0 * (1.0 - night * 0.97);
	}
	// Sterne
	if (night > 0.01 && h > 0.0) {
		vec2 sp = d.xz / (h + 0.3) * 220.0;
		float st = step(0.997, hash12(floor(sp)));
		col += vec3(0.9, 0.92, 1.0) * st * night * smoothstep(0.0, 0.3, h) * 1.5;
	}
	// Wolken auf einer Ebene über der Stadt
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.06) * 1.4 + cloud_offset;
		float c = fbm(uv * 0.7);
		float cov = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.25, c);
		float c2 = fbm(uv * 0.7 + LIGHT0_DIRECTION.xz * 0.08);
		float shade = clamp((c - c2) * 4.0 + 0.6, 0.0, 1.0);
		vec3 cc = mix(cloud_shade, cloud_lit, shade);
		cc += sun_col * pow(max(sd, 0.0), 6.0) * 0.4;
		float fade = smoothstep(0.0, 0.12, h);
		col = mix(col, cc, cov * fade * 0.92);
	}
	COLOR = col;
}
