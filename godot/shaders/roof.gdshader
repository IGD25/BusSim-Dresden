shader_type spatial;
// Dächer. COLOR.rgb = Dachfarbe (sRGB). UV2.x = Zufall, UV2.y = Art (0 flach, 1 geneigt, 2 Kuppel)

uniform float wetness = 0.0;
uniform float night = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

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
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float kind = UV2.y;
	float seed = UV2.x;
	vec3 alb = base;
	float rough = 0.85;
	float metal = 0.0;
	if (kind < 0.5) {
		// Flachdach: Kies, Flecken, Lüftungsfelder
		float n1 = vnoise(wpos.xz * 0.15 + seed * 40.0);
		float n2 = vnoise(wpos.xz * 3.0);
		alb = base * (0.75 + 0.35 * n1) * (0.9 + 0.15 * n2);
		rough = 0.95;
	} else if (kind < 1.5) {
		// Ziegel oder Schiefer: Reihen parallel zur Traufe (Höhe), Spalten entlang der Traufe
		vec3 t = normalize(cross(wnrm, vec3(0.0, 1.0, 0.0)) + vec3(1e-4));
		float along = dot(wpos, t);
		float slope_y = wpos.y;
		// In der Ferne die Ziegelreihe ausblenden, bevor einzelne Fugen flimmern.
		float detail = 1.0 - smoothstep(0.16, 0.9, max(fwidth(along) * 2.4, fwidth(slope_y) * 3.2));
		float row = floor(slope_y * 3.2);
		float cx = fract(along * 2.4 + row * 0.5);
		float ry = fract(slope_y * 3.2);
		float tile = smoothstep(0.0, 0.08, cx) * (1.0 - smoothstep(0.92, 1.0, cx)) * smoothstep(0.0, 0.15, ry);
		float var = hash12(vec2(floor(along * 2.4 + row * 0.5), row) + seed * 17.0);
		float grime = vnoise(vec2(along * 0.2, slope_y * 0.5) + seed * 9.0);
		float clay = (0.69 + 0.31 * tile) * (0.88 + 0.24 * var) * (0.9 + 0.1 * ry);
		alb = base * mix(0.87, clay, detail) * (0.85 + 0.28 * grime);
		rough = 0.7;
		if (wnrm.y > 0.98) {
			alb = base * 0.8;
		}
	} else {
		// Kuppel: Kupfer mit Patina
		float n1 = vnoise(wpos.xz * 0.6 + wpos.y * 0.4);
		alb = base * (0.8 + 0.3 * n1);
		rough = 0.45;
		metal = 0.4;
	}
	alb *= 1.0 - wetness * 0.3;
	rough = mix(rough, rough * 0.4, wetness);
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.4;
}
