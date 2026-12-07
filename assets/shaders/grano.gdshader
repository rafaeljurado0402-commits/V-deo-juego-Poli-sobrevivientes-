shader_type canvas_item;
// Grano de película liviano: no lee la pantalla, solo suma ruido.

uniform float grano : hint_range(0.0, 0.3) = 0.06;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float n = azar(floor(UV * vec2(640.0, 360.0)) + fract(TIME * 7.13) * 100.0);
	COLOR = vec4(vec3(step(0.5, n)), abs(n - 0.5) * grano);
}
