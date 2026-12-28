shader_type canvas_item;

uniform float sway_speed : hint_range(0.2, 5.0) = 1.65;
uniform float kelp_sway_amp : hint_range(0.0, 0.03) = 0.011;
uniform float surface_ripple_amp : hint_range(0.0, 0.015) = 0.0035;
uniform float caustic_strength : hint_range(0.0, 0.25) = 0.06;

void fragment() {
	vec2 uv = UV;
	float y_norm = fract(uv.y);

	float kelp_top_fade = smoothstep(0.46, 0.64, y_norm);
	float kelp_root_pin = 1.0 - smoothstep(0.84, 0.94, y_norm);
	float kelp_mask = kelp_top_fade * kelp_root_pin;

	float wave_primary = sin(TIME * sway_speed + uv.x * 7.5 + y_norm * 9.0);
	float wave_secondary = cos(TIME * (sway_speed * 1.7) + uv.x * 13.0 - y_norm * 6.0) * 0.45;
	float kelp_dx = (wave_primary + wave_secondary) * kelp_sway_amp * kelp_mask;

	float water_mask = 1.0 - smoothstep(0.08, 0.62, y_norm);
	float water_dx = sin(TIME * 2.1 + y_norm * 18.0 + uv.x * 5.0) * surface_ripple_amp * water_mask;

	vec2 warped_uv = vec2(uv.x + kelp_dx + water_dx, uv.y);
	vec4 col = texture(TEXTURE, warped_uv);

	float caustic_band = sin(uv.x * 22.0 + TIME * 1.4 + y_norm * 8.0) * sin(uv.x * 11.0 - TIME * 0.9);
	float caustic_mask = smoothstep(0.08, 0.22, y_norm) * (1.0 - smoothstep(0.45, 0.80, y_norm));
	col.rgb += vec3(0.09, 0.14, 0.13) * max(0.0, caustic_band) * caustic_strength * caustic_mask * col.a;

	COLOR = col;
}
