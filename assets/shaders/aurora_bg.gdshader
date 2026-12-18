shader_type canvas_item;
// Fond « aurore » animé : dégradé, rubans de lumière, étoiles et énergie de Ruée.

uniform vec3 color_top : source_color = vec3(0.024, 0.071, 0.149);
uniform vec3 color_bottom : source_color = vec3(0.063, 0.169, 0.271);
uniform vec3 accent_a : source_color = vec3(0.373, 0.953, 0.878);
uniform vec3 accent_b : source_color = vec3(1.0, 0.827, 0.416);
uniform float energy : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float tier : hint_range(0.0, 4.0) = 0.0;
// Temps piloté par le script : il s'arrête quand l'onglet Mine n'est pas affiché.
uniform float shader_time = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Bruit du ciel à deux octaves au lieu de quatre : les deux plus grandes échelles
// gardent les mêmes entrées et poids (0.5 puis 0.25). Les deux petites octaves sont
// retirées et le total est multiplié par 1.25 (0.9375 / 0.75) pour conserver la moyenne
// et l'étendue d'origine (0.46875 et 0.9375) ; seuls les petits détails sont lissés.
float fbm(vec2 p) {
	float v = 0.5 * vnoise(p);
	v += 0.25 * vnoise(p * 2.03 + vec2(17.1, 9.2));
	return v * 1.25;
}

void fragment() {
	vec2 uv = UV;
	float t = shader_time;
	float tk = clamp(tier / 4.0, 0.0, 1.0);
	vec3 col = mix(color_top, color_bottom, smoothstep(0.0, 1.0, uv.y));

	// Lueur centrale derrière le cristal.
	vec2 p = (uv - vec2(0.5, 0.43)) * vec2(1.0, 0.82);
	float d = length(p);
	col += accent_a * exp(-d * d * 6.0) * (0.26 + 0.18 * energy) * intensity;
	col += accent_b * exp(-dot(p * vec2(1.4, 1.0), p * vec2(1.4, 1.0)) * 14.0) * (0.12 + 0.12 * energy) * intensity;
	// Palier d'aurore : anneaux prismatiques discrets autour du cristal.
	float rings = pow(0.5 + 0.5 * sin(d * 38.0 - t * 0.85 + tier * 1.7), 7.0);
	vec3 ring_col = mix(accent_a, accent_b, 0.5 + 0.5 * sin(uv.x * 3.0 + t * 0.12 + tier));
	col += ring_col * rings * exp(-d * 2.4) * (0.05 + 0.11 * tk) * intensity;

	// Rubans d'aurore.
	float warp = fbm(vec2(uv.x * 2.4 + t * 0.035, uv.y * 1.8 - t * 0.022));
	float ribbon = exp(-pow((uv.y - 0.20 - 0.20 * (warp - 0.5)) * 5.2, 2.0));
	float wave = 0.55 + 0.45 * sin(uv.x * 5.0 + t * 0.16 + warp * 3.0);
	col += mix(accent_a, accent_b, smoothstep(0.15, 0.85, uv.x)) * ribbon * wave * (0.16 + 0.14 * energy) * intensity;

	float warp2 = fbm(vec2(uv.x * 3.2 - t * 0.025, uv.y * 2.2 + t * 0.03 + 5.0));
	float ribbon2 = exp(-pow((uv.y - 0.34 - 0.16 * (warp2 - 0.5)) * 7.0, 2.0));
	col += accent_a * ribbon2 * (0.5 + 0.5 * sin(uv.x * 7.0 - t * 0.2 + warp2 * 4.0)) * (0.08 + 0.10 * energy) * intensity;

	// Palier d'aurore : troisième ruban et voile doré supplémentaire.
	float ribbon3 = exp(-pow((uv.y - 0.47 - 0.10 * (warp - 0.5)) * 8.0, 2.0));
	col += mix(accent_b, accent_a, smoothstep(0.2, 0.8, uv.x)) * ribbon3 * (0.5 + 0.5 * sin(uv.x * 8.0 + t * 0.22 + warp2 * 3.0)) * (0.04 + 0.17 * tk) * intensity;
	col += accent_b * exp(-pow((uv.y - 0.10 - 0.08 * (warp2 - 0.5)) * 9.0, 2.0)) * (0.5 + 0.5 * sin(uv.x * 6.0 - t * 0.15)) * 0.14 * tk * intensity;

	// Étoiles scintillantes.
	vec2 grid = vec2(72.0, 128.0);
	vec2 cell = floor(uv * grid);
	vec2 f = fract(uv * grid) - 0.5;
	float rnd = hash21(cell);
	float star = step(mix(0.977, 0.952, tk), rnd) * smoothstep(0.20, 0.0, length(f));
	star *= 0.55 + 0.45 * sin(t * (0.7 + rnd * 2.2) + rnd * 57.0);
	col += mix(vec3(0.82, 0.92, 1.0), accent_b, rnd * 0.6) * star * (0.9 + 0.6 * energy + 0.35 * tk);

	// Ondes de chaleur de la Ruée : un seul échantillon de bruit au lieu du fractal.
	// La phase reprend l'octave principale d'origine (0.5 * 6 = 3.0) et la moyenne des
	// octaves retirées (6 * (0.25 + 0.125 + 0.0625) * 0.5 = 1.3125), uniquement si la Ruée est active.
	if (energy > 0.004) {
		float heat = sin(uv.y * 34.0 - t * 4.0 + 3.0 * vnoise(uv * 4.0 + t * 0.2) + 1.3125);
		col += accent_b * 0.065 * energy * (0.5 + 0.5 * heat) * smoothstep(0.1, 0.9, uv.y);
	}

	// Vignettage doux.
	float vig = smoothstep(0.95, 0.35, length((uv - 0.5) * vec2(1.05, 0.92)));
	col *= mix(0.58, 1.0, vig);

	COLOR = vec4(col, 1.0);
}
