shader_type spatial;
render_mode cull_disabled;
// Prozedurale Fassade. UV.x = Meter entlang der Wand (ab Wandanfang), UV.y = Höhe in Metern.
// Neue Wände: UV2.x = -(1 + Stil + Laden * 8 + Zufall), UV2.y = Länge (Eingangsseite negativ).
// COLOR.a = Wandhöhe in Viertelmetern / 255. Alte Kacheln und Anbauten behalten positive UV2.x.
// Stil: 0 Wohnblock, 1 Büro, 2 Halle, 3 Altbau, 4 Sandstein, 5 Gesims, 6 Markise, 7 Giebel.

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

// Alle Eckpunkte einer Wand tragen dieselben Werte. Ohne flache Interpolation
// reichen Rundungsfehler der Rasterung aus, um die Fensterzufallswerte zu verändern.
varying flat vec3 wall_info;

void vertex() {
	wall_info = vec3(UV2, COLOR.a);
}

void fragment() {
	vec3 wall = pow(COLOR.rgb, vec3(2.2));
	bool mapped = wall_info.x < -0.5;
	float code = max(0.0, -wall_info.x - 1.0);
	float seed = mapped ? fract(code) : wall_info.x;
	float style = mapped ? mod(floor(code), 8.0) : floor(wall_info.y + 0.0005);
	float elen = mapped ? abs(wall_info.y) : fract(wall_info.y + 0.0005) * 1000.0;
	bool front = mapped && wall_info.y < 0.0;
	bool shop = code >= 8.0;
	float eaves = mapped ? wall_info.z * 63.75 : 200.0;
	float u = UV.x;
	float y = UV.y;
	float px = max(max(fwidth(u), fwidth(y)), 0.002);
	float aa = 0.56 * px;
	float near_detail = 1.0 - smoothstep(0.055, 0.30, px);
	float mid_detail = 1.0 - smoothstep(0.25, 1.15, px);
	float edge = min(u, elen - u);
	vec3 trim = mix(vec3(0.89, 0.81, 0.68), vec3(0.67, 0.73, 0.72), seed);
	vec3 accent = seed < 0.33 ? vec3(0.39, 0.15, 0.08) :
			(seed < 0.65 ? vec3(0.09, 0.22, 0.20) : vec3(0.13, 0.20, 0.29));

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

	// Ganze Geschosse bis zur Traufe, auch bei niedrigen Häusern. Die Geschosshöhe
	// der Wohnblöcke folgt weiterhin den echten Balkonplatten aus dem Stadtbau.
	float last = eaves - 0.12;
	if (mapped && (style == 1.0 || style == 3.0) && eaves < 63.0) {
		float floors = max(1.0, floor((eaves - gh) / fh + 1.5));
		float scale_h = eaves / (gh + (floors - 1.0) * fh);
		gh *= scale_h;
		fh *= scale_h;
		wy0 *= scale_h;
		wh *= scale_h;
	}
	float is_win = 0.0;
	float portal = 0.0;
	float landing = 0.0;
	float lower = 0.0;
	float transom = 0.0;
	float win_cap = 0.0;
	float door_line = 0.0;
	float handle = 0.0;
	float inside = 0.0;
	float frame = 0.0;
	float sill = 0.0;
	float bars = 0.0;
	float reveal = 0.0;
	float blind = 0.0;
	float height_in_pane = 0.5;
	vec2 cell = vec2(0.0);
	if (style < 3.5 && elen > sp * 0.9) {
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
			bool entrance = front && cell.x == floor(n * 0.5);
			bool street_level = fl == 0.0;
			if (street_level && shop) {
				h0 = 0.32;
				h1 = 2.48;
				wwi = sp - 0.32;
			} else if (street_level && style == 3.0) {
				h1 = min(gh - 0.48, h1 + 0.28);
			}
			if (entrance && street_level) {
				h0 = 0.02;
				h1 = shop ? 2.48 : 2.34;
				wwi = shop ? 1.95 : 1.60;
				portal = box_mask(vec2(cx, y), vec2(-wwi * 0.5 - 0.22, 0.0), vec2(wwi * 0.5 + 0.22, h1 + 0.18), aa);
				door_line = 1.0 - smoothstep(0.026 - aa, 0.026 + aa, abs(cx));
				handle = box_mask(vec2(abs(cx), y), vec2(0.055, 0.88), vec2(0.105, 1.32), aa);
				lower = 1.0 - smoothstep(0.44 - aa, 0.44 + aa, y);
			}
			if (entrance && style == 0.0 && !street_level) {
				h0 = 0.46;
				h1 = 2.43;
				wwi = 1.64;
				landing = 1.0;
			}
			if (style == 2.0) {
				h0 = (n < 2.0 || eaves < 4.0) ? 0.10 : 3.2;
				h1 = min(eaves - 0.24, 4.5);
				if (!street_level) { h1 = h0; }
			}
			float valid = step(h0 + 0.35, h1) * step(y - fy + h1, last);
			if (mapped && eaves >= 63.0) { valid = step(h0 + 0.35, h1); }
			float win = box_mask(vec2(cx, fy), vec2(-wwi * 0.5, h0), vec2(wwi * 0.5, h1), px * 0.6);
			float outer = box_mask(vec2(cx, fy), vec2(-wwi * 0.5 - 0.12, h0 - 0.12), vec2(wwi * 0.5 + 0.12, h1 + 0.12), px * 0.6);
			win *= valid;
			frame = clamp(outer * valid - win, 0.0, 1.0);
			sill = box_mask(vec2(cx, fy), vec2(-wwi * 0.5 - 0.18, h0 - 0.2), vec2(wwi * 0.5 + 0.18, h0 - 0.06), px * 0.6);
			sill *= valid * step(0.1, h0);
			if (style == 3.0 && !street_level) {
				win_cap = box_mask(vec2(cx, fy), vec2(-wwi * 0.5 - 0.26, h1 + 0.10),
					vec2(wwi * 0.5 + 0.26, h1 + 0.23), aa) * valid;
			}
			is_win = win;
			if (win > 0.0 && h1 > h0 && style < 3.5) {
				// Schmale Profile, tiefe Laibung und unterschiedlich weit geschlossene Rollos.
				float y0 = fy - h0;
				height_in_pane = clamp(y0 / (h1 - h0), 0.0, 1.0);
				float side = wwi * 0.5 - abs(cx);
				float bar_x = abs(cx);
				if (wwi > 2.0) {
					bar_x = abs(bar_x - wwi / 6.0);
				}
				float bar_y = abs(fy - (h1 - 0.40));
				float split = style > 2.5 || fl < 0.5 ? min(bar_x, bar_y) : bar_x;
				bars = (1.0 - smoothstep(0.023 - aa, 0.023 + aa, split)) * near_detail;
				reveal = (1.0 - smoothstep(0.0, 0.14 + aa, min(side, h1 - fy))) * near_detail;
				if (entrance && street_level) {
					bars = max(door_line, 1.0 - smoothstep(0.025 - aa, 0.025 + aa, abs(y - 2.0))) * mid_detail;
				}
				if (shop && street_level) {
					transom = (1.0 - smoothstep(0.03 - aa, 0.03 + aa, abs(y - 2.04))) * mid_detail;
					inside = smoothstep(0.28, 0.64, y) * (1.0 - smoothstep(1.5, 2.28, y));
				}
				float choice = hash12(cell + seed * 113.0);
				float drop = mix(0.28, 0.86, fract(choice * 7.0));
				blind = (street_level && (entrance || shop) ? 0.0 : 1.0) * step(0.68, choice) * smoothstep(drop - aa, drop + aa, height_in_pane) * near_detail;
			}
		}
	}

	// Der Sockel fasst das Erdgeschoss zusammen. An der Traufe liegt ein schmaler Schatten.
	if (mapped && style < 4.5) {
		float lip = 1.0 - smoothstep(0.05, 0.40 + px, eaves - y);
		if (eaves < 63.0) { alb *= 1.0 - 0.22 * lip * mid_detail; }
		float base = 1.0 - smoothstep(0.54 - aa, 0.54 + aa, y);
		alb = mix(alb, wall * vec3(0.46, 0.44, 0.42), base);
	}
	if (style == 3.0 || style == 4.0) {
		float stone = style == 4.0 ? 1.0 : max(1.0 - smoothstep(gh - aa, gh + aa, y),
				1.0 - smoothstep(0.44 - aa, 0.44 + aa, edge));
		float row = floor(y / 0.48);
		vec2 q = vec2((u + row * 0.52) / 1.04, y / 0.48);
		vec2 joint = abs(fract(q) - vec2(0.5));
		float mortar = smoothstep(0.457, 0.50, max(joint.x, joint.y)) * near_detail;
		float grain = (hash12(floor(q) + seed) - 0.5) * mid_detail;
		vec3 stone_col = mix(wall, vec3(0.64, 0.51, 0.35), style == 4.0 ? 0.09 : 0.32);
		alb = mix(alb, stone_col * (0.86 + 0.17 * grain - 0.28 * mortar) * (0.81 + 0.24 * big), stone);
		float band = 1.0 - smoothstep(0.095 - aa, 0.095 + aa, abs(y - gh));
		alb = mix(alb, trim, band * mid_detail);
		alb *= 1.0 - 0.24 * (1.0 - smoothstep(0.04, 0.28 + px, abs(y - gh + 0.18))) * mid_detail;
	} else if (style == 0.0) {
		float jy = min(mod(y, fh), fh - mod(y, fh));
		float jx = abs(mod(u - elen * 0.5 + sp, 2.0 * sp) - sp);
		float seam = 1.0 - smoothstep(0.018 - aa, 0.018 + aa, min(jx, jy));
		alb *= 1.0 - 0.28 * seam * near_detail;
		float n = floor((elen - 0.6) / sp);
		float dx = abs(u - elen * 0.5 - (1.0 - mod(n, 2.0)) * sp * 0.5);
		float stairs = 1.0 - smoothstep(1.29 - aa, 1.29 + aa, dx);
		if (front) { alb = mix(alb, accent, stairs * 0.72); }
		if (elen > 14.0) {
			float stripe = 1.0 - smoothstep(0.95 - aa, 0.95 + aa, edge);
			alb = mix(alb, accent, 0.65 * stripe);
		}
	} else if (style == 1.0) {
		float floor_y = y < gh ? y : mod(y - gh, fh);
		float beam = 1.0 - smoothstep(0.36 - aa, 0.36 + aa, floor_y);
		alb = mix(alb, vec3(0.085, 0.11, 0.125), beam * 0.72);
	} else if (style == 2.0) {
		alb *= 1.0 - 0.13 * near_detail * abs(sin(18.0 * u));
	}
	if (style == 4.0) {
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
				float surround = 1.0 - smoothstep(1.13 - aa, 1.13 + aa, arch);
				float tracery = min(abs(cx2), abs(fy2 - 5.94));
				bars = (1.0 - smoothstep(0.044 - aa, 0.044 + aa, tracery)) * mid_detail;
				frame = max(0.0, surround - w2) * mid_detail;
				is_win = w2;
				cell = vec2(floor(lx2 / 6.5), floor((y - 3.0) / 11.0));
			}
		}
	} else if (style == 5.0) {
		alb = wall * 1.05;
	} else if (style == 6.0) {
		float stripe = smoothstep(-0.2, 0.2, cos(13.0 * u));
		alb = mix(wall, vec3(0.88, 0.77, 0.54), 0.60 * mix(0.5, stripe, mid_detail));
		alb *= 1.0 - 0.24 * smoothstep(1.09, 1.14, y);
	} else if (style == 7.0) {
		alb = wall * (0.90 + 0.12 * big);
	}
	if (shop) {
		float base = 1.0 - smoothstep(3.12 - aa, 3.12 + aa, y);
		alb = mix(alb, accent * 0.63, base);
	}
	alb = mix(alb, accent * 0.62, portal);
	alb = mix(alb, trim, win_cap * mid_detail);

	// Fensterrahmen und Fensterbänke
	vec3 casing = style == 1.0 ? vec3(0.105, 0.15, 0.18) : trim;
	alb = mix(alb, casing, frame * 0.89 * mid_detail);
	alb = mix(alb, wall * 0.56, sill * mid_detail);

	// Glas: dunkel, spiegelnd; je Fenster leicht anders (Vorhänge, Licht)
	float wr = hash12(cell + seed * 37.0);
	vec3 glass = mix(vec3(0.035, 0.045, 0.055), vec3(0.08, 0.09, 0.1), wr);
	if (style > 0.5 && style < 1.5) {
		glass = mix(vec3(0.03, 0.05, 0.07), vec3(0.06, 0.08, 0.09), wr);
	}
	// Im oberen Glas spiegelt sich der Himmel, darunter die dunklere Häuserzeile.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float sky = smoothstep(0.26, 0.83, height_in_pane + 0.24 * (1.0 - facing));
	glass = mix(glass * 0.65, vec3(0.14, 0.23, 0.32), sky * (0.52 + wr * 0.30) * (1.0 - night));
	glass = mix(glass, vec3(0.36, 0.235, 0.135), inside * (0.23 + 0.32 * wr));
	glass = mix(glass, accent * 0.36, lower);
	bars = max(bars, transom);
	glass = mix(glass, vec3(0.22, 0.21, 0.19), blind * 0.85);
	glass *= 1.0 - 0.60 * reveal;
	vec3 profile = style > 0.5 && style < 2.5 ? vec3(0.055, 0.065, 0.08) : wall * 0.68;
	if (shop && y < 2.55) { profile = vec3(0.11, 0.09, 0.075); }
	profile = mix(profile, vec3(0.075, 0.065, 0.055), portal);
	alb = mix(alb, mix(glass, profile, bars), is_win);
	alb = mix(alb, vec3(0.79, 0.62, 0.32), handle * near_detail);
	float pane = is_win * (1.0 - bars);
	rough = mix(rough, 0.09 + 0.13 * (1.0 - near_detail), pane);
	spec = mix(spec, 0.76, pane);
	metal = mix(metal, 0.12, pane);

	// Nachts: manche Fenster leuchten warm
	float lit = step(0.57, hash12(cell * 1.7 + seed * 11.0 + 0.5)) * pane;
	vec3 warm = mix(vec3(1.0, 0.58, 0.25), vec3(0.81, 0.9, 1.0), step(0.82, wr));
	float room = (0.50 + 1.6 * wr) * (0.58 + 0.84 * height_in_pane);
	if (shop && y < 2.55) {
		warm = vec3(1.0, 0.65, 0.34);
		lit = (0.16 + 0.66 * inside) * pane;
	} else if (portal > 0.0 || landing > 0.0) {
		lit = 0.44 * pane;
	}
	emis = warm * lit * night * room * (1.0 - 0.80 * blind) * (1.0 - 0.67 * reveal) * (1.0 - lower);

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
