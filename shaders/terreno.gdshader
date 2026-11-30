shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;

// Rampa de 3 bandas, no espírito do cel shading escolhido em docs/estudio/02-arte.md.
// A cor vem do vértice, já em espaço linear, então aqui só se decide quanto de luz cada banda recebe
// e quanto de cor sobra depois de tirar saturação.

uniform float banda_baixa : hint_range(0.0, 1.0) = 0.30;
uniform float banda_alta : hint_range(0.0, 1.0) = 0.68;
uniform float forca_baixa : hint_range(0.0, 1.5) = 0.50;
uniform float forca_media : hint_range(0.0, 1.5) = 0.80;
uniform float forca_alta : hint_range(0.0, 1.5) = 0.96;
uniform float aspereza : hint_range(0.0, 1.0) = 0.92;
uniform float quebra : hint_range(0.0, 0.2) = 0.0;
// 1 é a cor original do vértice, 0 é cinza puro. Abaixo de 1 a cena fica menos ácida.
uniform float saturacao : hint_range(0.0, 1.0) = 0.78;
// Clareia a cor sem estourar o branco, útil para o topo da banda mais alta.
uniform float ganho_cor : hint_range(0.8, 1.2) = 1.0;

void fragment() {
	vec3 linear = COLOR.rgb;
	float cinza = dot(linear, vec3(0.2126, 0.7152, 0.0722));
	vec3 cor = mix(vec3(cinza), linear, saturacao) * ganho_cor;
	ALBEDO = cor;
	ROUGHNESS = aspereza;
	METALLIC = 0.0;
}

void light() {
	float n = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// Pequena quebra na fronteira da banda para o contorno não ficar serrilhado.
	// A função de luz não recebe VERTEX, então o ruído sai da normal.
	float ruido = fract(sin(dot(NORMAL.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float b = banda_baixa + (ruido - 0.5) * quebra;
	float fator;
	if (n < b) {
		fator = forca_baixa;
	} else if (n < banda_alta) {
		fator = forca_media;
	} else {
		fator = forca_alta;
	}
	DIFFUSE_LIGHT += fator * ATTENUATION * LIGHT_COLOR / PI;
}
