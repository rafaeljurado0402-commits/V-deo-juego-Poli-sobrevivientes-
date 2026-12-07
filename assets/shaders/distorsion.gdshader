shader_type canvas_item;
// Efecto de pantalla de terror: grano de película siempre, y con poca
// cordura la imagen ondula, se separa en colores y pierde saturación.

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float miedo : hint_range(0.0, 1.0) = 0.0;
uniform float grano : hint_range(0.0, 0.2) = 0.045;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float m = miedo * miedo;
	// Ondulación lenta.
	uv.x += sin(uv.y * 18.0 + TIME * 2.3) * 0.004 * m;
	uv.y += cos(uv.x * 14.0 + TIME * 1.7) * 0.003 * m;
	// Separación de colores hacia los bordes.
	vec2 desde_centro = uv - 0.5;
	float separacion = 0.006 * m * length(desde_centro) * 2.0;
	vec3 col;
	col.r = texture(pantalla, uv + desde_centro * separacion).r;
	col.g = texture(pantalla, uv).g;
	col.b = texture(pantalla, uv - desde_centro * separacion).b;
	float gris = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(gris), m * 0.6);
	// Grano de película.
	float n = azar(UV * vec2(1280.0, 720.0) + fract(TIME * 7.13)) - 0.5;
	col += n * (grano + m * 0.05);
	COLOR = vec4(col, 1.0);
}
