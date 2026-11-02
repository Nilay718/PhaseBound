shader_type canvas_item;

// Phase attunement: primary phase energy color (Cyan #00d4ff or Magenta #ff2982)
uniform vec4 phase_color : source_color = vec4(0.0, 0.831373, 1.0, 1.0);

// Cosmetic Skin Uniforms
uniform vec4 armor_color : source_color = vec4(0.10, 0.13, 0.22, 1.0);
uniform vec4 visor_color : source_color = vec4(1.0, 1.0, 1.0, 0.95);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 0.9);
uniform vec4 accent_color : source_color = vec4(0.0, 0.831373, 1.0, 0.0);

// Visual FX
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float outline_thickness : hint_range(0.0, 4.0) = 1.0;
uniform vec4 outline_color : source_color = vec4(0.0, 0.831373, 1.0, 0.7);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05) {
		// Sleek outer phase rim outline
		bool is_outline = false;
		float max_neighbor_a = 0.0;
		if (outline_thickness > 0.0) {
			vec2 px = TEXTURE_PIXEL_SIZE * outline_thickness;
			float a_right = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
			float a_left = texture(TEXTURE, UV - vec2(px.x, 0.0)).a;
			float a_down = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
			float a_up = texture(TEXTURE, UV - vec2(0.0, px.y)).a;
			max_neighbor_a = max(max(a_right, a_left), max(a_down, a_up));
			if (max_neighbor_a > 0.3) {
				is_outline = true;
			}
		}
		if (is_outline) {
			COLOR = vec4(outline_color.rgb, max_neighbor_a * outline_color.a);
		} else {
			discard;
		}
	} else {
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

		// Detect energy / conduit pixels vs armor plating
		bool is_cyan = (tex.g > 0.35) && (tex.b > 0.35) && ((tex.b - tex.r) > 0.08);
		bool is_magenta = (tex.r > 0.35) && (tex.b > 0.25) && ((tex.r - tex.g) > 0.08);
		bool is_bright = (lum > 0.65);
		bool is_energy = is_cyan || is_magenta || is_bright;

		// Region segmentation
		bool is_visor = is_energy && (UV.y < 0.35) && (tex.g > 0.35) && (tex.b > 0.35) && (tex.r < 0.40);
		bool is_crest = is_energy && (UV.y < 0.35) && !is_visor;
		bool is_core = is_energy && (UV.y >= 0.28) && (UV.y < 0.52) && (UV.x >= 0.35) && (UV.x <= 0.65);
		bool is_conduit = is_energy && !is_visor && !is_core;

		vec3 final_rgb = tex.rgb;

		if (!is_energy) {
			// Shaded graphite / composite armor plating
			final_rgb = lum * 1.8 * armor_color.rgb;
		} else if (is_visor) {
			// Visor glow with skin tint
			float v_lum = lum * 0.7 + 0.45;
			final_rgb = clamp(visor_color.rgb * v_lum, vec3(0.0), vec3(1.0));
		} else if (is_core) {
			// Chest core: phase attuned with core_color enhancement
			vec3 blend_core = mix(phase_color.rgb, core_color.rgb, 0.4);
			float c_lum = lum * 0.8 + 0.5;
			final_rgb = clamp(blend_core * c_lum, vec3(0.0), vec3(1.0));
		} else {
			// Helmet crest and body conduits: primary phase attunement
			float cond_lum = lum * 0.9 + 0.35;
			vec3 cond_rgb = phase_color.rgb * cond_lum;
			if (accent_color.a > 0.1) {
				cond_rgb = mix(cond_rgb, accent_color.rgb * (lum * 0.6 + 0.3), 0.30);
			}
			final_rgb = clamp(cond_rgb, vec3(0.0), vec3(1.0));
		}

		// Hit flash on damage
		if (hit_flash > 0.0) {
			final_rgb = mix(final_rgb, vec3(1.0, 0.2, 0.2), hit_flash);
		}

		COLOR = vec4(final_rgb, tex.a);
	}
}
