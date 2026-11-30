shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;

// Rampa de 3 bandas, no espírito do cel shading escolhido em docs/estudio/02-arte.md.
// A cor vem do vértice, já em espaço linear, então aqui só se decide quanto de luz cada banda recebe.

uniform float banda_baixa : hint_range(0.0, 1.0) = 0.28;
uniform float banda_alta : hint_range(0.0, 1.0) = 0.66;
uniform float forca_baixa : hint_range(0.0, 1.5) = 0.40;
uniform float forca_media : hint_range(0.0, 1.5) = 0.74;
uniform float forca_alta : hint_range(0.0, 1.5) = 1.02;
uniform float aspereza : hint_range(0.0, 1.0) = 0.92;
uniform float quebra : hint_range(0.0, 0.2) = 0.0;

void fragment() {
	ALBEDO = COLOR.rgb;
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
