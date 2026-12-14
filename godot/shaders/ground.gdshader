shader_type spatial;
// Bodenflächen. UV = Weltkoordinaten (x, z) in Metern.
// kind: 0 Asphalt (UV2.x: 0 Straße, 1 Parkplatz), 1 Gehweg/Platz, 2 Grün (UV2.x: 0 Rasen, 1 Wald),
// 3 Boden (Rasen/Erde gemischt), 4 Bordstein/Kante, 5 Markierung, 6 Gleisbett, 7 Schiene, 8 Brücke/Ufer (Sandstein)

uniform int kind = 0;
uniform float wetness = 0.0;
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

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float px = max(fwidth(p.x) + fwidth(p.y), 0.001);
	vec3 alb = vec3(0.5);
	float rough = 0.9;
	float metal = 0.0;
	float spec = 0.4;
	float wet_ok = 1.0;
	int k = kind;
	if (k == 9) {
		k = UV2.x > 0.5 ? 8 : 0;
	}
	if (k == 0) {
		float n = fbm(p * 0.08);
		float g = vnoise(p * 6.0) * mix(1.0, 0.0, clamp(px * 2.0, 0.0, 1.0));
		float patch = smoothstep(0.55, 0.62, vnoise(p * 0.03 + 7.0));
		alb = vec3(0.115, 0.115, 0.12) * (0.82 + 0.35 * n + 0.18 * g);
		alb = mix(alb, vec3(0.07, 0.07, 0.075), patch * 0.6);
		if (UV2.x > 0.5 && kind == 0) {
			alb *= 1.15;
		}
		// Spurrillen leicht dunkler und glatter
		rough = 0.82 - 0.1 * n;
	} else if (k == 1) {
		// Gehwegplatten 0,4 x 0,4 m mit Fugen, Plätze mit Granitpflaster
		float n = fbm(p * 0.12);
		vec2 q = p / 0.4;
		vec2 f = abs(fract(q) - 0.5);
		float joint = smoothstep(0.47, 0.5, max(f.x, f.y)) * (1.0 - clamp(px * 3.0, 0.0, 1.0));
		float var = hash12(floor(q));
		alb = vec3(0.37, 0.36, 0.345) * (0.85 + 0.15 * var) * (0.85 + 0.25 * n);
		alb *= 1.0 - 0.35 * joint;
		rough = 0.85;
	} else if (k == 2) {
		float n = fbm(p * 0.05);
		float d = fbm(p * 0.6 + 3.0);
		vec3 g1 = vec3(0.16, 0.26, 0.08);
		vec3 g2 = vec3(0.24, 0.32, 0.11);
		vec3 dry = vec3(0.32, 0.30, 0.17);
		alb = mix(g1, g2, n);
		alb = mix(alb, dry, smoothstep(0.55, 0.8, d) * 0.5);
		if (UV2.x > 0.5) {
			alb = mix(vec3(0.09, 0.12, 0.05), vec3(0.18, 0.15, 0.09), d);
		}
		alb *= 0.9 + 0.2 * vnoise(p * 4.0) * (1.0 - clamp(px * 2.0, 0.0, 1.0));
		rough = 0.95;
		spec = 0.25;
		wet_ok = 0.3;
	} else if (k == 3) {
		float n = fbm(p * 0.04);
		float m = fbm(p * 0.25 + 11.0);
		vec3 grass = mix(vec3(0.17, 0.25, 0.09), vec3(0.25, 0.3, 0.12), n);
		vec3 dirt = vec3(0.28, 0.25, 0.2);
		alb = mix(grass, dirt, smoothstep(0.5, 0.75, m) * 0.7);
		rough = 0.95;
		spec = 0.25;
		wet_ok = 0.4;
	} else if (k == 4) {
		float n = vnoise(p * 2.0);
		alb = vec3(0.55, 0.55, 0.54) * (0.85 + 0.2 * n);
		rough = 0.8;
	} else if (k == 5) {
		float wear = vnoise(p * 1.3) * 0.6 + vnoise(p * 9.0) * 0.4;
		alb = vec3(0.78, 0.78, 0.76) * (0.75 + 0.3 * wear);
		rough = 0.6;
		if (wear < 0.25) {
			alb = vec3(0.12);
		}
	} else if (k == 6) {
		float n = vnoise(p * 7.0);
		float m = fbm(p * 0.3);
		alb = mix(vec3(0.26, 0.24, 0.22), vec3(0.38, 0.35, 0.31), n) * (0.85 + 0.25 * m);
		// Schwellen quer zum Gleis lassen sich ohne Richtung nicht zeichnen: Rostflecken
		alb = mix(alb, vec3(0.3, 0.2, 0.14), smoothstep(0.6, 0.8, m) * 0.5);
		rough = 0.95;
	} else if (k == 7) {
		alb = vec3(0.5, 0.5, 0.52);
		metal = 0.9;
		rough = 0.3;
	} else if (k == 8) {
		// Sandstein (Brücken, Ufer)
		vec2 q = vec2(UV.x * 1.6, wpos.y * 2.2);
		float row = floor(q.y);
		vec2 f = abs(fract(vec2(q.x + row * 0.5, q.y)) - 0.5);
		float joint = smoothstep(0.44, 0.5, max(f.x, f.y));
		float soot = fbm(vec2(UV.x * 0.3, wpos.y * 0.4) + 5.0);
		alb = vec3(0.56, 0.5, 0.4) * (0.75 + 0.3 * hash12(floor(vec2(q.x + row * 0.5, q.y))));
		alb *= mix(1.0, 0.45, smoothstep(0.45, 0.85, soot));
		alb *= 1.0 - 0.3 * joint;
		rough = 0.9;
	}
	// Nässe: Pfützen auf Asphalt, alles etwas dunkler
	if (wetness > 0.0) {
		float puddle = smoothstep(0.55, 0.7, fbm(p * 0.15 + 21.0)) * float(k == 0 || k == 1);
		float w = wetness * wet_ok;
		alb *= 1.0 - 0.35 * w;
		rough = mix(rough, 0.08, w * max(puddle, 0.4));
		spec = mix(spec, 0.6, w);
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
}
