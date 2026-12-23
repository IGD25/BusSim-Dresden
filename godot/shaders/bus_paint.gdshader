shader_type spatial;
// Lack des Busses mit Muster (Skin). Koordinaten im Modell: vorne = -Z, rechts = +X, Boden y = 0.
// pattern 14 Gold, 15 Diamant (Skin-Stufen, garage.gd)
// pattern: 0 einfarbig, 1 Streifen, 2 zweifarbig, 3 diagonal, 4 Welle, 5 Rallye, 6 Verlauf, 7 Karo,
//          8 Limousine (Chromlinie), 9 Gelände, 10 Flammen, 11 Tarnmuster, 12 Neon, 13 Elektro (Lichtband)
uniform vec3 col_a : source_color = vec3(0.98, 0.78, 0.1);
uniform vec3 col_b : source_color = vec3(0.35, 0.36, 0.38);
uniform vec3 col_c : source_color = vec3(0.9, 0.9, 0.9);
uniform int pattern = 1;
uniform float metal = 0.2;
uniform float rough = 0.32;
uniform float damage = 0.0;      // Seitenschaden: Kratzer und Schmutz
uniform float dirt = 0.0;
uniform vec3 lp_scale = vec3(1.0);   // Auto: Modellmaße auf Busmaße hochrechnen, damit die Muster passen

varying vec3 lp;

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

void vertex() {
	lp = VERTEX * lp_scale;
}

void fragment() {
	float y = lp.y;
	float z = lp.z;
	float side = lp.x;
	vec3 c = col_a;
	vec3 emis = vec3(0.0);
	if (pattern == 1) {
		if (y > 0.95 && y < 1.12) { c = col_b; }
		if (y > 1.12 && y < 1.17) { c = col_c; }
	} else if (pattern == 2) {
		c = y < 1.15 ? col_a : col_b;
		if (abs(y - 1.15) < 0.04) { c = col_c; }
	} else if (pattern == 3) {
		float d = fract((z * 0.5 + y * 0.6) * 0.5);
		if (z > -1.0 && d < 0.32) { c = col_b; }
		if (z > -1.0 && d > 0.32 && d < 0.38) { c = col_c; }
	} else if (pattern == 4) {
		float w = 1.0 + 0.35 * sin(z * 1.1);
		c = y < w ? col_b : col_a;
		if (abs(y - w) < 0.05) { c = col_c; }
	} else if (pattern == 5) {
		if (abs(side) < 0.5 && y > 2.0) { c = col_b; }
		if (abs(side) < 0.2 && y > 2.0) { c = col_c; }
		if (y > 0.5 && y < 0.9) { c = col_b; }
	} else if (pattern == 6) {
		c = mix(col_a, col_b, smoothstep(-6.0, 6.0, z));
		if (y > 2.9) { c = col_c; }
	} else if (pattern == 7) {
		vec2 q = floor(vec2(z * 1.6, y * 1.6));
		float ch = mod(q.x + q.y, 2.0);
		c = (z < -3.0 && y < 1.1) ? mix(col_a, col_b, ch) : col_a;
		if (y > 1.1 && y < 1.16) { c = col_c; }
	} else if (pattern == 8) {
		// Limousine: eine Metallicfarbe, Chromlinie unter den Fenstern, dunkler Schweller mit Chromkante
		if (y > 1.10 && y < 1.15) { c = col_c; }
		if (y > 0.5 && y < 0.82) { c = col_b; }
		if (y > 0.82 && y < 0.85) { c = col_c; }
	} else if (pattern == 9) {
		// Gelände: unten dunkler Kunststoff, Seitenstreifen
		if (y < 1.0) { c = col_b; }
		if (y > 1.38 && y < 1.5 && z > -4.5) { c = col_c; }
	} else if (pattern == 10) {
		// Flammen von vorn nach hinten
		float u = z + 6.0;
		float h = 2.15 - u * 0.2 + 0.32 * sin(u * 3.1) + 0.12 * sin(u * 7.3 + y * 2.0);
		if (u < 10.0 && y < h) {
			float k = clamp(y / max(h, 0.1), 0.0, 1.0);
			c = mix(col_b, col_c, k);
			if (h - y < 0.07) { c = mix(col_b, vec3(0.05), 0.6); }
		}
	} else if (pattern == 11) {
		// Tarnmuster aus Flecken
		float n2 = vnoise(vec2(z, y) * 0.9 + vec2(side * 0.3, 0.0)) * 0.65 + vnoise(vec2(z, y) * 2.3) * 0.35;
		c = n2 < 0.42 ? col_b : (n2 < 0.6 ? col_a : col_c);
	} else if (pattern == 12) {
		// Neon: dunkle Grundfarbe, leuchtende Linien
		bool line = (y > 1.12 && y < 1.16) || (y > 0.56 && y < 0.6) || (y > 2.86 && y < 2.9);
		if (line) { c = col_c; emis = col_c * 2.5; }
		if (y > 0.6 && y < 1.12 && z > -6.0 && z < -4.2) { c = col_b; }
	} else if (pattern == 13) {
		// Elektro: helles Weiß, dunkles Band unten, blaues Lichtband
		if (y < 0.86) { c = col_b; }
		if (y > 0.86 && y < 0.97) { c = col_c; emis = col_c * 2.0; }
		if (z < -5.6 && y > 0.9 && y < 1.1) { c = col_c; emis = col_c * 2.0; }
	}
	if (pattern == 14) {
		// Gold: gebürstetes Metall mit wandernden Lichtstreifen
		float br = vnoise(vec2(z * 1.5, y * 60.0)) * 0.18 + vnoise(vec2(z * 0.7 + side, y * 1.3)) * 0.35;
		c = mix(col_b, col_a, clamp(0.35 + br * 1.6, 0.0, 1.0));
		float s = smoothstep(0.985, 1.0, sin(z * 0.55 + y * 0.35 - TIME * 0.9));
		c = mix(c, col_c, s * 0.7);
		emis = col_a * 0.1 + col_c * s * 0.35;
		if (y > 1.10 && y < 1.15) { c = col_c; }
	} else if (pattern == 15) {
		// Diamant: geschliffene Flächen und funkelnde Punkte
		vec2 q = vec2(z * 2.2 + y * 1.1, y * 2.6 - z * 0.6) + side * 0.4;
		vec2 id = floor(q);
		vec2 fr = fract(q);
		float tri = fr.x > fr.y ? 0.0 : 17.0;
		float h = hash12(id + tri);
		c = mix(col_b, col_c, h * h * 0.9 + 0.1);
		float edge = min(min(fr.x, fr.y), abs(fr.x - fr.y));
		c = mix(col_c, c, smoothstep(0.0, 0.05, edge));
		vec2 sp = floor(vec2(z * 26.0, y * 26.0 + side * 9.0));
		float g = hash12(sp);
		float fun = step(0.965, g) * pow(abs(sin(TIME * 1.7 + g * 700.0)), 12.0);
		emis = vec3(0.75, 0.9, 1.0) * (fun * 2.4 + pow(abs(sin(TIME * 0.6 + h * 40.0)), 30.0) * 0.5) + col_a * 0.04;
	}
	// Schürze unten etwas dunkler, Dach hell
	if (y < 0.5) { c *= 0.55; }
	if (y > 2.98 && pattern != 6 && pattern < 14) { c = mix(c, vec3(0.92), 0.7); }
	float n = vnoise(lp.zy * 6.0 + lp.x * 3.0);
	float scratch = step(0.78, vnoise(vec2(lp.z * 14.0, lp.y * 2.0))) * damage;
	vec3 alb = c;
	alb = mix(alb, alb * 0.45 + vec3(0.04), damage * 0.55 * (0.6 + 0.4 * n));
	alb = mix(alb, vec3(0.55, 0.55, 0.55), scratch * 0.7);
	alb = mix(alb, vec3(0.18, 0.16, 0.13), dirt * (1.0 - smoothstep(0.3, 1.4, y)) * 0.6);
	ALBEDO = alb;
	EMISSION = emis * (1.0 - damage * 0.7);
	METALLIC = metal;
	ROUGHNESS = mix(rough, 0.8, max(damage * 0.6, scratch));
	CLEARCOAT = 0.6 * (1.0 - damage);
	CLEARCOAT_ROUGHNESS = 0.15;
}
