shader_type spatial;
render_mode unshaded;
// Ampellichter auf einer Fläche: oben Rot, Mitte Gelb, unten Grün. Takt 30 s, Phase je Ampel
// über INSTANCE_CUSTOM.r. Grün 0-12 s, Gelb 12-15 s, Rot 15-27 s, Rot-Gelb 27-30 s.

varying float phase;

void vertex() {
	phase = INSTANCE_CUSTOM.r;
}

void fragment() {
	float t = fract(TIME / 30.0 + phase) * 30.0;
	bool g = t < 12.0;
	bool y = (t >= 12.0 && t < 15.0) || t >= 27.0;
	bool r = t >= 15.0;
	float slot = floor((1.0 - UV.y) * 3.0);   // 0 unten, 2 oben
	vec2 c = vec2(UV.x, fract((1.0 - UV.y) * 3.0)) - 0.5;
	float disc = 1.0 - smoothstep(0.32, 0.36, length(c * vec2(1.0, 0.85)));
	vec3 col = vec3(0.04);
	if (slot > 1.5 && r) { col = vec3(1.0, 0.05, 0.02) * 3.0; }
	if (slot > 0.5 && slot < 1.5 && y) { col = vec3(1.0, 0.6, 0.0) * 3.0; }
	if (slot < 0.5 && g) { col = vec3(0.1, 1.0, 0.35) * 3.0; }
	ALBEDO = mix(vec3(0.02), col, disc);
}
