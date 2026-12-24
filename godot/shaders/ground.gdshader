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
	float detail = 1.0 - smoothstep(0.035, 0.24, px);
	int k = kind;
	if (k == 9) {
		k = UV2.x > 0.5 ? 8 : 0;
	}
	if (k == 0) {
		float n = fbm(p * 0.08);
		// Feine Körnung und dunklerer Reparaturasphalt, in der Ferne weich ausblenden.
		float grain = (vnoise(p * 8.0) - 0.5) * detail;
		float patch = smoothstep(0.57, 0.61, vnoise(p * 0.056 + 7.0) + 0.08 * n);
		alb = mix(vec3(0.082, 0.092, 0.104), vec3(0.15, 0.145, 0.135), n);
		alb *= (1.0 + 0.45 * grain) * (1.0 - 0.35 * patch);
		if (UV2.x > 0.5 && kind == 0) {
			// Wasserdurchlässiges Verbundpflaster auf den Parkflächen.
			vec2 blocks = p / vec2(0.24, 0.16);
			blocks.x += 0.5 * mod(floor(blocks.y), 2.0);
			vec2 edge = abs(fract(blocks) - 0.5);
			float gap = smoothstep(0.43, 0.49, max(edge.x, edge.y));
			alb = mix(alb, vec3(0.23, 0.22, 0.205), 0.68);
			alb *= 1.0 + detail * (0.32 * (hash12(floor(blocks)) - 0.5) - 0.45 * gap);
		}
		rough = 0.83 - 0.13 * patch + 0.16 * grain;
	} else if (k == 1) {
		// Versetzt verlegte Gehwegplatten mit schmalen Fugen
		float n = fbm(p * 0.12);
		// In der Altstadt liegen warme Granitsteine mit dunklen Bändern.
		vec2 square = mat2(vec2(0.978, -0.209), vec2(0.209, 0.978)) * p;
		float old_town = 1.0 - smoothstep(380.0, 620.0, length(p));
		vec2 q = old_town > 0.5 ? square / vec2(0.32, 0.24) : p / vec2(0.60, 0.4);
		q.x += mod(floor(q.y), 2.0) * 0.5;
		vec2 f = abs(fract(q) - 0.5);
		float joint = smoothstep(0.47, 0.5, max(f.x, f.y)) * (1.0 - clamp(px * 3.0, 0.0, 1.0));
		float var = mix(0.5, hash12(floor(q)), detail);
		alb = vec3(0.37, 0.36, 0.345) * (0.85 + 0.15 * var) * (0.85 + 0.25 * n);
		alb *= 1.0 - 0.35 * joint;
		vec2 bands = abs(fract(square / vec2(6.4, 4.8)) - 0.5);
		float border = smoothstep(0.442, 0.455, max(bands.x, bands.y));
		alb *= mix(vec3(1.0), vec3(1.15, 1.04, 0.90) * (1.0 - 0.32 * border * detail), old_town);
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
		float chips = (1.0 - smoothstep(0.20, 0.31, wear)) * detail;
		alb = mix(vec3(0.73, 0.74, 0.72), vec3(0.11), chips);
		rough = 0.57 + 0.2 * chips;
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
		float w = wetness * wet_ok;
		alb *= 1.0 - 0.33 * w;
		rough *= 1.0 - 0.32 * w;
		if (k == 0 || k == 1 || k == 5) {
			// Die Pfützen laufen über Fahrbahn und Markierungen hinweg.
			float pool = smoothstep(0.53, 0.65, fbm(p * 0.24 + 21.0));
			float film = w * mix(k == 1 ? 0.18 : 0.43, 1.0, pool);
			rough = mix(rough, 0.085, film);
			spec = mix(spec, 0.65, film);
			alb *= 1.0 - 0.20 * film;
			// Kleine bewegte Reflexe, keine Zusatztextur und keine weitere Kamera.
			vec2 ripple = sin(p * vec2(18.0, 29.0) + p.yx * 7.0 + TIME * vec2(4.0, -6.0));
			vec3 tilt = mat3(VIEW_MATRIX) * vec3(ripple.x, 0.0, ripple.y);
			NORMAL = normalize(NORMAL + tilt * (0.013 * pool * film * detail));
		}
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
}
