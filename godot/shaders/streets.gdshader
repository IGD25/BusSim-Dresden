shader_type spatial;
// Pro Modell eine Oberfläche. UV.x mischt die Akzentfarbe, UV.y markiert
// Leuchten. UV2 enthält die Beweglichkeit von Stoff und Pflanzen.
uniform float night = 0.0;
uniform float wetness = 0.0;
varying vec3 paint;
varying float lamps;

void vertex() {
    vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    if (UV2.x > 0.0) {
        float phase = TIME * 3.2 + wp.x * 0.57 + wp.z * 0.36;
        float gust = sin(phase + VERTEX.x * 3.1) + 0.35 * sin(1.7 * phase - VERTEX.y * 1.9);
        VERTEX.z += UV2.x * gust * (1.0 + 0.5 * wetness);
    }
    paint = mix(COLOR.rgb, INSTANCE_CUSTOM.rgb, UV.x);
    lamps = UV.y;
}

void fragment() {
    ALBEDO = paint * (1.0 - 0.14 * wetness);
    ROUGHNESS = 0.72 - 0.37 * wetness;
    EMISSION = lamps * night * vec3(3.2, 1.65, 0.52);
}
