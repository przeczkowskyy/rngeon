shader_type canvas_item;

uniform float glow_size  : hint_range(2.0, 60.0) = 28.0;
uniform vec4  glow_color : source_color = vec4(1.0, 0.78, 0.08, 1.0);
uniform float glow_power : hint_range(0.0, 1.0)  = 0.0;

void fragment() {
	vec4  base         = texture(TEXTURE, UV);
	float halo         = 0.0;
	float total_weight = 0.0;

	// 6 pierścieni o rosnącym promieniu — każdy kolejny słabszy (kwadratowe zanikanie)
	// Brak twardej krawędzi: waga → 0 płynnie wraz z odległością
	const int RINGS = 6;
	const int STEPS = 16;

	for (int r = 1; r <= RINGS; r++) {
		float t      = float(r) / float(RINGS);
		float radius = glow_size * t;
		float weight = (1.0 - t) * (1.0 - t);   // kwadratowy spadek → miękkie zanikanie

		for (int s = 0; s < STEPS; s++) {
			float angle = float(s) * TAU / float(STEPS);
			vec2  off   = vec2(cos(angle), sin(angle)) * radius * TEXTURE_PIXEL_SIZE;
			halo += texture(TEXTURE, UV + off).a * weight;
		}
		total_weight += weight * float(STEPS);
	}

	halo  = clamp(halo / total_weight, 0.0, 1.0);
	halo *= 1.0 - base.a;   // blask tylko tam gdzie sprite przezroczysty
	halo *= glow_power;

	vec4 glow_px = vec4(glow_color.rgb, halo * glow_color.a);
	COLOR = base + glow_px * (1.0 - base.a);
}
