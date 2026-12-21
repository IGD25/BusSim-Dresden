shader_type spatial;
render_mode cull_disabled;
// Prozedurale Fassade. UV.x = Meter entlang der Wand (ab Wandanfang), UV.y = Höhe in Metern.
// UV2.x = Zufallswert des Gebäudes, UV2.y = Stil + Wandlänge/1000.
// Stil: 0 Wohnblock, 1 modern/Büro, 2 Industrie/Garage, 3 Altbau, 4 Wahrzeichen (Sandstein), 5 Gesims
// COLOR.rgb = Wandfarbe (sRGB)

uniform float night = 0.0;
uniform float wetness = 0.0;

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

float box_mask(vec2 p, vec2 lo, vec2 hi, float blur) {
	vec2 a = smoothstep(lo - blur, lo + blur, p);
	vec2 b = 1.0 - smoothstep(hi - blur, hi + blur, p);
	return a.x * a.y * b.x * b.y;
}

void fragment() {
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	float seed = UV2.x;
	float style = floor(UV2.y + 0.0005);
	float elen = fract(UV2.y + 0.0005) * 1000.0;
	float u = UV.x;
	float y = UV.y;
	float px = max(fwidth(u) + fwidth(y), 0.002);

	// Wandputz: leichte Flecken, unten dunkler (Spritzwasser), oben etwas heller
	float big = vnoise(vec2(u * 0.12 + seed * 50.0, y * 0.08));
	float fine = vnoise(vec2(u * 2.3, y * 2.3) + seed * 13.0);
	vec3 alb = wall * (0.86 + 0.18 * big + 0.06 * fine);
	alb *= mix(0.72, 1.0, smoothstep(0.0, 1.4, y));
	float rough = 0.9;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emis = vec3(0.0);

	// Fensterraster je Stil
	float fh = 3.1;     // Geschosshöhe
	float gh = 3.4;     // Erdgeschoss
	float ww = 1.25;    // Fensterbreite
	float sp = 3.0;     // Achsabstand
	float wy0 = 0.85;   // Brüstungshöhe
	float wh = 1.45;    // Fensterhöhe
	if (style < 0.5) {          // Wohnblock
		fh = 2.85; gh = 2.85; ww = 1.4; sp = 2.9; wy0 = 0.9; wh = 1.4;
	} else if (style < 1.5) {   // modern
		fh = 3.6; gh = 4.6; ww = 2.7; sp = 3.0; wy0 = 0.55; wh = 2.6;
	} else if (style < 2.5) {   // Industrie
		fh = 5.0; gh = 5.0; ww = 2.4; sp = 6.0; wy0 = 3.0; wh = 1.2;
	} else if (style < 3.5) {   // Altbau
		fh = 3.6; gh = 4.2; ww = 1.3; sp = 3.2; wy0 = 0.95; wh = 1.9;
	} else if (style < 4.5) {   // Wahrzeichen
		fh = 9.0; gh = 9.0; ww = 1.8; sp = 6.5; wy0 = 2.2; wh = 5.0;
	}

	float is_win = 0.0;
	float frame = 0.0;
	float sill = 0.0;
	float bars = 0.0;
	float reveal = 0.0;
	float blind = 0.0;
	float height_in_pane = 0.5;
	float near_detail = 1.0 - smoothstep(0.055, 0.30, px);
	vec2 cell = vec2(0.0);
	if (style < 4.5 && elen > sp * 0.9) {
		float n = floor((elen - 0.6) / sp);
		float margin = (elen - n * sp) * 0.5;
		float lx = u - margin;
		if (n >= 1.0 && lx > 0.0 && lx < n * sp) {
			float cx = mod(lx, sp) - sp * 0.5;
			float fy;
			float fl;
			if (y < gh) {
				fy = y;
				fl = 0.0;
			} else {
				fy = mod(y - gh, fh);
				fl = 1.0 + floor((y - gh) / fh);
			}
			cell = vec2(floor(lx / sp), fl);
			float h0 = wy0;
			float h1 = wy0 + wh;
			float wwi = ww;
			// Erdgeschoss: Läden bei Altbau/modern (je Gebäude und Achse zufällig)
			if (fl < 0.5 && (style > 2.5 && style < 3.5 || style > 0.5 && style < 1.5)) {
				if (hash12(vec2(seed * 91.0, 3.0)) > 0.45) {
					h0 = 0.35; h1 = gh - 0.6; wwi = sp - 0.55;
				}
			}
			if (fl < 0.5 && style < 0.5) {
				h0 = 1.0; h1 = 2.3;
			}
			if (style > 1.5 && style < 2.5) {   // Industrie: Fensterband oben
				h0 = gh - 1.8; h1 = gh - 0.5;
				if (y > gh) { h0 = -1.0; h1 = -1.0; }
			}
			float win = box_mask(vec2(cx, fy), vec2(-wwi * 0.5, h0), vec2(wwi * 0.5, h1), px * 0.6);
			float outer = box_mask(vec2(cx, fy), vec2(-wwi * 0.5 - 0.12, h0 - 0.12), vec2(wwi * 0.5 + 0.12, h1 + 0.12), px * 0.6);
			frame = clamp(outer - win, 0.0, 1.0);
			sill = box_mask(vec2(cx, fy), vec2(-wwi * 0.5 - 0.18, h0 - 0.2), vec2(wwi * 0.5 + 0.18, h0 - 0.06), px * 0.6);
			is_win = win;
			if (win > 0.0 && h1 > h0 && style < 3.5) {
				// Schmale Profile, tiefe Laibung und unterschiedlich weit geschlossene Rollos.
				float y0 = fy - h0;
				height_in_pane = clamp(y0 / (h1 - h0), 0.0, 1.0);
				float side = wwi * 0.5 - abs(cx);
				float aa = px * 0.56;
				float bar_x = abs(cx);
				if (wwi > 2.0) {
					bar_x = abs(bar_x - wwi / 6.0);
				}
				float bar_y = abs(fy - (h1 - 0.40));
				float split = style > 2.5 || fl < 0.5 ? min(bar_x, bar_y) : bar_x;
				bars = (1.0 - smoothstep(0.023 - aa, 0.023 + aa, split)) * near_detail;
				reveal = (1.0 - smoothstep(0.0, 0.14 + aa, min(side, h1 - fy))) * near_detail;
				float choice = hash12(cell + seed * 113.0);
				float drop = mix(0.28, 0.86, fract(choice * 7.0));
				blind = step(0.68, choice) * smoothstep(drop - aa, drop + aa, height_in_pane) * near_detail;
			}
		}
	}

	// Gliederung: Altbau mit Gesimsbändern, Wohnblock mit Plattenfugen, Sandstein mit Quadern
	if (style > 2.5 && style < 3.5) {
		float band = 1.0 - smoothstep(0.0, px + 0.03, abs(mod(y - gh, fh) - 0.02) - 0.1);
		alb *= 1.0 - 0.12 * band * step(gh - 0.2, y);
		float plinth = 1.0 - step(0.75, y);
		alb = mix(alb, wall * 0.62, plinth);
	} else if (style < 0.5) {
		float jy = 1.0 - smoothstep(0.0, px + 0.02, abs(mod(y, fh) - fh * 0.5) - fh * 0.5 + 0.03);
		float jx = 1.0 - smoothstep(0.0, px + 0.02, abs(mod(u, 6.0) - 3.0) - 2.97);
		alb *= 1.0 - 0.18 * max(jx, jy);
	} else if (style > 3.5 && style < 4.5) {
		float row = floor(y / 0.55);
		float jx = abs(mod(u + row * 0.6, 1.2) - 0.6) - 0.585;
		float jy = abs(mod(y, 0.55) - 0.275) - 0.265;
		float joint = max(1.0 - smoothstep(-0.005, px + 0.005, jx), 1.0 - smoothstep(-0.005, px + 0.005, jy));
		float soot = vnoise(vec2(u * 0.35, y * 0.25) + seed * 7.0);
		alb *= mix(1.0, 0.45, smoothstep(0.35, 0.85, soot));
		alb *= 1.0 - 0.25 * joint;
		// hohe Bogenfenster
		float n2 = floor(elen / 6.5);
		if (n2 >= 1.0) {
			float margin2 = (elen - n2 * 6.5) * 0.5;
			float lx2 = u - margin2;
			if (lx2 > 0.0 && lx2 < n2 * 6.5 && y > 3.0) {
				float cx2 = mod(lx2, 6.5) - 3.25;
				float fy2 = mod(y - 3.0, 11.0);
				float arch = length(vec2(cx2, max(0.0, fy2 - 6.3)));
				float w2 = (1.0 - smoothstep(0.9 - px, 0.9 + px, arch)) * step(0.0, fy2) * (1.0 - step(7.2, fy2));
				is_win = max(is_win, w2);
				cell = vec2(floor(lx2 / 6.5), floor((y - 3.0) / 11.0));
			}
		}
	} else if (style > 4.5) {   // Gesims: hell, sauber
		alb = wall * 1.05;
	}

	// Fensterrahmen und Fensterbänke
	alb = mix(alb, vec3(0.86, 0.85, 0.82), frame * (style > 0.5 && style < 1.5 ? 0.0 : 0.85));
	alb = mix(alb, wall * 0.75, sill);

	// Glas: dunkel, spiegelnd; je Fenster leicht anders (Vorhänge, Licht)
	float wr = hash12(cell + seed * 37.0);
	vec3 glass = mix(vec3(0.035, 0.045, 0.055), vec3(0.08, 0.09, 0.1), wr);
	if (style > 0.5 && style < 1.5) {
		glass = mix(vec3(0.03, 0.05, 0.07), vec3(0.06, 0.08, 0.09), wr);
	}
	glass *= mix(0.68, 1.32, height_in_pane);
	glass = mix(glass, vec3(0.22, 0.21, 0.19), blind * 0.85);
	glass *= 1.0 - 0.60 * reveal;
	vec3 profile = style > 0.5 && style < 2.5 ? vec3(0.055, 0.065, 0.08) : wall * 0.68;
	alb = mix(alb, mix(glass, profile, bars), is_win);
	float pane = is_win * (1.0 - bars);
	rough = mix(rough, 0.09 + 0.13 * (1.0 - near_detail), pane);
	spec = mix(spec, 0.76, pane);
	metal = mix(metal, 0.12, pane);

	// Nachts: manche Fenster leuchten warm
	float lit = step(0.57, hash12(cell * 1.7 + seed * 11.0 + 0.5)) * pane;
	vec3 warm = mix(vec3(1.0, 0.58, 0.25), vec3(0.81, 0.9, 1.0), step(0.82, wr));
	float room = (0.50 + 1.6 * wr) * (0.58 + 0.84 * height_in_pane);
	emis = warm * lit * night * room * (1.0 - 0.80 * blind) * (1.0 - 0.67 * reveal);

	// Nässe (Regen): dunkler und glänzender
	alb *= 1.0 - wetness * 0.25 * (1.0 - is_win);
	rough = mix(rough, rough * 0.45, wetness);

	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emis;
	// Fenster etwas zurückgesetzt: dunkle Kante (Laibung) als Verschattung
	AO = 1.0 - 0.45 * frame * (1.0 - is_win);
	AO_LIGHT_AFFECT = 0.4;
}
