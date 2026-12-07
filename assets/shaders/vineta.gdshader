// Viñeta de color en los bordes de la pantalla.
// Se usa para la cordura (negro) y para el aroma de la Dama (violeta -> verde).
shader_type canvas_item;

uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float intensidad : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float distancia = distance(UV, vec2(0.5));
	float borde = smoothstep(0.2, 0.75, distancia);
	COLOR = vec4(color.rgb, borde * intensidad);
}
