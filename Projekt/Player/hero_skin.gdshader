shader_type canvas_item;

// 0 = default, 1 = mono_red (monochrome + crimson red eyes), 2 = orange (citrus orange + green leaf scarf)
uniform int skin_id = 0;

bool is_sclera(vec4 c) {
	if (c.a < 0.5) return false;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	return lum > 0.78 && abs(c.r - c.b) < 0.18;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (col.a < 0.05 || skin_id == 0) {
		COLOR = col;
	} else if (skin_id == 1) {
		// Surgical eye pupil detection: sits inside white sclera (L+R or U+D) or exact pupil RGB (16,20,32) adjacent to sclera
		bool is_dark_pupil = (col.r > 0.038 && col.r < 0.106 && col.g > 0.047 && col.g < 0.122 && col.b > 0.086 && col.b < 0.177);
		bool is_exact_pupil = (abs(col.r - 16.0 / 255.0) < 0.01 && abs(col.g - 20.0 / 255.0) < 0.01 && abs(col.b - 32.0 / 255.0) < 0.01);
		bool is_red_eye = false;
		if (is_dark_pupil) {
			vec2 px = TEXTURE_PIXEL_SIZE;
			bool sL = is_sclera(texture(TEXTURE, UV + vec2(-px.x, 0.0)));
			bool sR = is_sclera(texture(TEXTURE, UV + vec2(px.x, 0.0)));
			bool sU = is_sclera(texture(TEXTURE, UV + vec2(0.0, -px.y)));
			bool sD = is_sclera(texture(TEXTURE, UV + vec2(0.0, px.y)));
			is_red_eye = (sL && sR) || (sU && sD) || (is_exact_pupil && (sL || sR || sU || sD));
		}
		if (is_red_eye) {
			// Blazing crimson-red eyes!
			COLOR = vec4(1.0, 0.11, 0.18, col.a);
		} else {
			// High-contrast horror monochrome
			float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
			lum = clamp((lum - 0.5) * 1.16 + 0.5, 0.0, 1.0);
			COLOR = vec4(vec3(lum * 0.96, lum * 0.96, lum), col.a);
		}
	} else if (skin_id == 2) {
		// Orange citrus skin: map blue feathers -> juicy tangerine/gold, red scarf -> citrus leaf green
		if (col.b > col.r + 0.08 && col.b >= col.g - 0.04) {
			float lum = dot(col.rgb, vec3(0.2, 0.45, 0.35));
			float t = clamp((lum - 0.25) / 0.55, 0.0, 1.0);
			vec3 c_dark = vec3(0.72, 0.24, 0.03);
			vec3 c_mid = vec3(1.0, 0.50, 0.08);
			vec3 c_hi = vec3(1.0, 0.84, 0.28);
			vec3 out_c = t < 0.5 ? mix(c_dark, c_mid, t * 2.0) : mix(c_mid, c_hi, (t - 0.5) * 2.0);
			COLOR = vec4(out_c, col.a);
		} else if (col.r > col.g + 0.20 && col.r > col.b + 0.20) {
			float lum = clamp((col.r - 0.55) / 0.40, 0.0, 1.0);
			vec3 g_dark = vec3(0.11, 0.54, 0.23);
			vec3 g_hi = vec3(0.30, 0.86, 0.40);
			COLOR = vec4(mix(g_dark, g_hi, lum), col.a);
		} else {
			COLOR = col;
		}
	} else {
		COLOR = col;
	}
}
