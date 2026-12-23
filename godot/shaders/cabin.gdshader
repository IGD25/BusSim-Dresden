shader_type spatial;
// Kleine Leuchten und schwaches Streulicht im Innenraum ohne zusätzliche Lichtquellen.
uniform float night : hint_range(0.0,1.0) = 0.0;
varying float lamp;
varying float bounce;

void vertex() {
	lamp = UV.x;
	bounce = 0.14 + 0.46 * max(0.0, dot(NORMAL, normalize(vec3(-0.3,0.82,0.48))));
}

void fragment() {
	vec3 paint = COLOR.rgb;
	ALBEDO = paint * 0.70;
	ROUGHNESS = 0.53;
	SPECULAR = 0.24;
	EMISSION = paint * (bounce * mix(1.0,0.55,night) + lamp * (0.85 + 0.42*night));
}
