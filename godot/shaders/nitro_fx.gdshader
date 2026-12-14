shader_type canvas_item;
// Nitro-Effekt über dem ganzen Bild: Unschärfe nach außen (Zoom-Blur), Tempostreifen, blauer Rand.
// Die Mitte bleibt scharf, damit man die Straße sieht.

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7778;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

const vec2 CENTER = vec2(0.5, 0.52);

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 suv = SCREEN_UV;
	vec2 d = suv - CENTER;
	vec2 p = d * vec2(aspect, 1.0);
	float r = length(p);
	float edge = smoothstep(0.22, 0.85, r);

	// Zoom-Blur: Proben entlang der Linie zur Bildmitte
	float blur = (0.035 * intensity + 0.05 * flash) * edge;
	vec3 acc = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float k = float(i) / 7.0;
		acc += texture(screen_tex, suv - d * blur * k).rgb;
	}
	vec3 col = acc / 8.0;

	// Tempostreifen: schmale Linien, die vom Rand nach außen fliegen
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float seg = 150.0;
	float id = floor(a * seg);
	float rnd = hash(id);
	float rnd2 = hash(id * 1.37 + 11.0);
	float ph = fract(rnd * 9.0 + TIME * (1.2 + rnd2 * 1.8));
	float rc = mix(0.2, 1.25, ph);
	float len = 0.06 + 0.22 * rnd2;
	float along = 1.0 - smoothstep(0.0, len, abs(r - rc));
	float across = 1.0 - abs(fract(a * seg) - 0.5) * 2.0;
	across = pow(clamp(across, 0.0, 1.0), 4.0);
	float streak = along * across * step(0.55, rnd) * smoothstep(0.3, 0.7, r);
	col = mix(col, vec3(0.85, 0.94, 1.0), clamp(streak * intensity * 0.75, 0.0, 1.0));

	// Blauer Rand und kurzer Blitz beim Zünden
	float vig = smoothstep(0.45, 1.15, r);
	col = mix(col, vec3(0.12, 0.35, 1.0), clamp(vig * (0.28 * intensity + 0.3 * flash), 0.0, 1.0));
	col += vec3(0.25, 0.45, 0.9) * flash * 0.18;

	// Die Farbe kommt aus dem Bild selbst, deshalb deckend
	COLOR = vec4(col, 1.0);
}
