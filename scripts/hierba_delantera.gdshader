shader_type canvas_item;
render_mode unshaded;
uniform sampler2D raices : filter_nearest, repeat_disable;
uniform float pie = 1.1;

void fragment() {
	// La textura de color es el mismo terreno, con encuadre idéntico.
	float raiz = texture(raices, UV).r;
	COLOR.a *= step(0.003, raiz) * smoothstep(pie - 0.012, pie + 0.012, raiz);
}

