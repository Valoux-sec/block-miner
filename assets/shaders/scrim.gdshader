shader_type canvas_item;
// Voile dégradé pour détacher le HUD et la barre de navigation du décor.

uniform vec4 tint : source_color = vec4(0.016, 0.03, 0.075, 0.90);
uniform bool from_bottom = false;
uniform float strength : hint_range(0.0, 1.5) = 1.0;

void fragment() {
	float k = from_bottom ? smoothstep(0.0, 0.42, UV.y) : (1.0 - smoothstep(0.55, 1.0, UV.y));
	COLOR = vec4(tint.rgb, tint.a * k * strength);
}
