shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;

// Rampa de 3 bandas, no espírito do cel shading escolhido em docs/estudio/02-arte.md.
// A cor vem do vértice, já em espaço linear, então aqui só se decide quanto de luz cada banda recebe
// e quanto de cor sobra depois de tirar saturação.
//
// A textura é procedural: não existe arquivo de imagem de terreno neste projeto. O detalhe de cada
// bioma sai da conta no fragmento, projetado em três planos a partir da normal de mundo, e desloca o
// albedo do vértice com um multiplicador. Nunca desenha cor nova por cima: se a cor do bioma muda em
// hex_grid.gd, a textura acompanha.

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

// Quanto o detalhe mexe no albedo. Zero devolve o terreno chapado de antes desta rodada.
uniform float textura_forca : hint_range(0.0, 1.0) = 0.75;
// Repetições do padrão por unidade de mundo: o hexágono tem raio 1, então 0.55 cabe em um hexágono.
uniform float textura_escala : hint_range(0.05, 6.0) = 2.6;
// Abre ou fecha o contraste do detalhe sem mexer na cor.
uniform float textura_contraste : hint_range(0.2, 3.0) = 1.5;
// Quanto do detalhe sobrevive ao longe, para o mapa aberto não virar chuvisco.
uniform float textura_longe : hint_range(0.0, 1.0) = 0.35;
// Água: deslocamento lento das faixas, em unidade por segundo. Zero congela a superfície.
uniform float ondulacao : hint_range(0.0, 1.0) = 0.22;

varying vec3 mundo;
varying vec3 normal_mundo;
varying float bioma;
varying float variacao;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Ruído de valor com interpolação suave. Quatro hashes por amostra, barato o bastante para rodar
// três vezes por fragmento em três projeções.
float valor(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float soma = 0.0;
	float peso = 0.5;
	float norm = 0.0;
	for (int i = 0; i < 3; i++) {
		soma += peso * valor(p);
		norm += peso;
		p = p * 2.03 + vec2(11.3, 5.7);
		peso *= 0.5;
	}
	return soma / norm;
}

// Padrão de um bioma numa projeção plana. A saída fica perto de 0.5, e é o multiplicador que
// devolve 1.0 para "sem efeito". O tamanho de cada mancha foi medido na tela a 1600 por 900 com a
// câmera em 24: a mancha grande fica em volta de 8 a 15 px e a marca fina perto de 3 px, que é o
// menor tamanho que ainda sobrevive à resolução sem virar chuvisco cinza.
float padrao_do_bioma(vec2 p, float camada) {
	if (camada < 0.5) {
		// Água: uma família de onda com a crista entortada pelo ruído. Duas famílias cruzadas viravam
		// contorno de mármore, então ficou uma faixa só, mais fina.
		vec2 q = p + vec2(TIME * ondulacao, TIME * ondulacao * 0.35);
		float m = valor(q * 1.1);
		float onda = sin(q.x * 7.0 + q.y * 1.5 + m * 3.0);
		return 0.5 + onda * 0.14 + (m - 0.5) * 0.10;
	}
	if (camada < 1.5) {
		// Planície: mancha de grama com fio curto por cima, puxado no eixo do pasto.
		float m = fbm(p * 2.1);
		float fio = valor(p * vec2(9.0, 6.0));
		float tufo = smoothstep(0.55, 0.75, fbm(p * 4.3));
		return 0.5 + (m - 0.5) * 0.26 + (fio - 0.5) * 0.14 + tufo * 0.06;
	}
	if (camada < 2.5) {
		// Campo: restolho pontilhado e, em algumas manchas, sulco de plantio.
		float m = fbm(p * 1.7);
		float ponto = smoothstep(0.64, 0.80, valor(p * 9.0));
		float sulco = sin(p.x * 24.0 + m * 4.0) * smoothstep(0.48, 0.62, m);
		return 0.5 + (m - 0.5) * 0.20 + ponto * 0.12 + sulco * 0.10;
	}
	if (camada < 3.5) {
		// Floresta: copas em blocos com chão escuro entre elas.
		float m = fbm(p * 2.0);
		float copa = smoothstep(0.42, 0.60, m);
		float folha = valor(p * 7.0);
		return 0.5 + (copa - 0.5) * 0.26 + (folha - 0.5) * 0.14;
	}
	if (camada < 4.5) {
		// Colina: terra com pedrisco, esticada no eixo do declive.
		float m = fbm(p * vec2(2.2, 1.5));
		float pedra = smoothstep(0.68, 0.86, valor(p * 8.0));
		float barranco = sin((p.y * 3.0 + p.x * 1.4) * 7.0 + m * 4.0);
		return 0.5 + (m - 0.5) * 0.24 + pedra * 0.12 + barranco * 0.05;
	}
	// Montanha: estria de rocha com falha escura no meio.
	float m = fbm(p * 1.9);
	float estria = sin((p.y * 9.0 + p.x * 2.0) + m * 6.0) * 0.5 + 0.5;
	float falha = 1.0 - abs(valor(p * 4.0) * 2.0 - 1.0);
	return 0.5 + (estria - 0.5) * 0.24 + (falha - 0.5) * 0.18;
}

// Três projeções ponderadas pela normal de mundo: o tampo do hexágono pesa no plano XZ e a parede
// vertical pesa no plano que contém a altura. Sem isso a textura escorrega na lateral do morro.
// O domínio é contínuo no mapa inteiro, sem deslocamento por hexágono, para o padrão não cortar na
// divisa entre duas casas de mesmo bioma.
float detalhe_triplanar(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	float soma = w.x + w.y + w.z;
	if (soma < 0.0001) {
		w = vec3(0.0, 1.0, 0.0);
		soma = 1.0;
	}
	w /= soma;
	float x = padrao_do_bioma(p.zy, bioma);
	float y = padrao_do_bioma(p.xz, bioma);
	float z = padrao_do_bioma(p.xy, bioma);
	return x * w.x + y * w.y + z * w.z;
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// O que chega em UV2 vem de hex_grid.gd: x é a camada do bioma, y é o deslocamento do hexágono.
	bioma = UV2.x;
	variacao = UV2.y;
}

void fragment() {
	vec3 linear = COLOR.rgb;
	float cinza = dot(linear, vec3(0.2126, 0.7152, 0.0722));
	vec3 cor = mix(vec3(cinza), linear, saturacao) * ganho_cor;

	float detalhe = detalhe_triplanar(mundo * textura_escala, normal_mundo);
	// Contraste em torno de 0.5, e o resultado vira multiplicador em torno de 1.0.
	detalhe = clamp(0.5 + (detalhe - 0.5) * textura_contraste, 0.0, 1.0);
	float multiplicador = 0.65 + detalhe * 0.70;

	// Ao longe o detalhe some para o multiplicador 1.0 e o mapa não fica granuloso.
	float perto = clamp(1.0 - length(VERTEX) / 85.0, 0.0, 1.0);
	float forca = textura_forca * mix(textura_longe, 1.0, perto);
	cor *= mix(1.0, multiplicador, forca);
	// Tom próprio de cada hexágono, bem leve, que quebra a repetição sem virar xadrez.
	cor *= 1.0 + (variacao - 0.5) * 0.06;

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
