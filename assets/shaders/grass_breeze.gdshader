shader_type canvas_item;

uniform float wind_speed : hint_range(0.5, 5.0) = 1.9;
uniform float wind_amp : hint_range(0.0, 0.025) = 0.007;
uniform float strip_width_px : hint_range(1.0, 6000.0) = 768.0;
uniform float tex_width_px : hint_range(1.0, 2048.0) = 768.0;
uniform float growth_px : hint_range(0.0, 6000.0) = 0.0;
uniform float growth_feather_px : hint_range(16.0, 400.0) = 220.0;

void fragment() {
	// Convert repeating UV.x into local horizontal pixel coordinate along the grass strip
	float local_x_px = UV.x * tex_width_px;
	float y_norm = fract(UV.y);

	// 0.0 at/beyond growth tip, smoothly ramping to 1.0 over growth_feather_px behind the shoreline
	float grow_t = clamp((growth_px - local_x_px) / max(1.0, growth_feather_px), 0.0, 1.0);
	// Organic per-blade staggered sprouting variation
	float stagger = sin(local_x_px * 0.09) * 0.12 + cos(local_x_px * 0.23) * 0.06;
	float blade_t = clamp(grow_t * 1.15 + stagger * grow_t, 0.0, 1.0);

	if (blade_t <= 0.01) {
		COLOR = vec4(0.0);
	} else {
		// Vertical emergence: blades literally rise upward out of the soil (roots pinned at y=1.0)
		float emerge = smoothstep(0.0, 1.0, blade_t);
		float scaled_y = 1.0 - (1.0 - y_norm) / max(0.08, emerge);
		if (scaled_y < 0.0 || scaled_y > 1.0) {
			COLOR = vec4(0.0);
		} else {
			float tip_mask = 1.0 - smoothstep(0.12, 0.82, scaled_y);
			float dx = sin(TIME * wind_speed + UV.x * 10.0) * wind_amp * tip_mask * emerge;
			vec4 col = texture(TEXTURE, vec2(UV.x + dx, scaled_y));
			col.a *= smoothstep(0.0, 0.35, emerge);
			COLOR = col;
		}
	}
}
