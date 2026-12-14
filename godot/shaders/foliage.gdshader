shader_type spatial;
// Baumkronen: leichte Bewegung im Wind, Farbvariation je Baum (MultiMesh-Farbe), Lichtdurchlass

uniform float night = 0.0;
uniform float wind = 1.0;
varying vec3 tint;
varying float wy;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.3 + wp.x * 0.2 + wp.z * 0.17) * 0.5 + sin(TIME * 2.7 + wp.z * 0.5) * 0.25;
	float k = clamp((VERTEX.y - 4.0) * 0.12, 0.0, 1.0) * wind;
	VERTEX.x += sway * 0.12 * k;
	VERTEX.z += sway * 0.08 * k;
	vec3 c = COLOR.rgb;
	// Grüntöne: von Gelbgrün bis Dunkelgrün, wenige rötliche Bäume
	vec3 a = vec3(0.07, 0.15, 0.03);
	vec3 b = vec3(0.16, 0.22, 0.05);
	tint = mix(a, b, c.r);
	tint = mix(tint, vec3(0.28, 0.16, 0.05), step(0.94, c.g) * 0.6);
	tint *= 0.85 + 0.3 * c.b;
	wy = VERTEX.y;
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	// Blattstruktur: feines Rauschen, unten in der Krone dunkler
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = hash13(floor(wp * 3.0));
	float shade = mix(0.6, 1.05, clamp((wy - 4.0) / 6.0, 0.0, 1.0));
	ALBEDO = tint * shade * (0.8 + 0.4 * n);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.25, 0.35, 0.1);
}
