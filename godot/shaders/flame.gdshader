shader_type spatial;
// Nitro-Flamme am Auspuff: Kegel, additiv, flackert. Spitze zeigt nach +Y (wird im Modell nach hinten gedreht).
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float height = 1.0;
uniform vec3 core_col : source_color = vec3(0.85, 0.95, 1.0);
uniform vec3 edge_col : source_color = vec3(0.15, 0.35, 1.0);
uniform float energy = 3.0;

varying float h;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void vertex() {
	h = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);   // 0 = Rohr, 1 = Spitze
	float t = TIME * 38.0;
	float wob = 1.0 + 0.18 * sin(t + h * 9.0) + 0.1 * sin(t * 1.7 + h * 17.0);
	VERTEX.xz *= wob;
	VERTEX.y *= 0.85 + 0.25 * hash(floor(TIME * 24.0));
}

void fragment() {
	float rim = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float body = pow(rim, 1.6);
	float fade = 1.0 - smoothstep(0.15, 1.0, h);
	// Leuchtringe (Schockdiamanten) im vorderen Teil
	float rings = 0.6 + 0.4 * smoothstep(0.55, 1.0, sin(h * 34.0 - TIME * 60.0));
	vec3 c = mix(core_col, edge_col, smoothstep(0.0, 0.7, h + (1.0 - rim) * 0.5));
	ALBEDO = c * energy * body * fade * rings;
}
