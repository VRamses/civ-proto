shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;

// Rampa de 3 bandas, no espírito do cel shading escolhido em docs/estudio/02-arte.md.
// A cor vem do vértice, já em espaço linear, então aqui só se decide quanto de luz cada banda recebe
// e quanto de cor sobra depois de tirar saturação.
//
// A textura é procedural: não existe arquivo de imagem de terreno neste projeto. Ela faz duas coisas,
// e a segunda é a que dá forma ao mapa:
//   1. mancha de cor do bioma, em escala grande, projetada em três planos pela normal de mundo;
//   2. falso relevo: o gradiente de um grão vira luz multiplicada no albedo, então o topo plano do
//      hexágono ganha sombra e brilho de terreno acidentado sem custar um triângulo a mais.
// Nada disso pinta cor nova: tudo multiplica a cor do vértice, então mudar a paleta em hex_grid.gd
// acompanha sem ajuste.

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
uniform float textura_forca : hint_range(0.0, 1.0) = 0.98;
// Repetições do padrão por unidade de mundo. O hexágono tem raio 1, então 1.6 põe uma mancha grande
// a cada terço de hexágono, que é a escala que sobrevive na câmera de abertura.
uniform float textura_escala : hint_range(0.05, 4.0) = 1.9;
// Abre ou fecha o contraste da mancha sem mexer na cor.
uniform float textura_contraste : hint_range(0.2, 3.0) = 1.60;
// Quanto do detalhe sobrevive ao longe, para o mapa aberto não virar chuvisco.
uniform float textura_longe : hint_range(0.0, 1.0) = 0.40;
// Água: deslocamento lento do marulho, em unidade por segundo. Zero congela a superfície.
uniform float ondulacao : hint_range(0.0, 0.5) = 0.16;
// Falso relevo: quanto o gradiente do grão vira luz no albedo. Zero deixa o topo liso e chapado.
uniform float relevo : hint_range(0.0, 0.4) = 0.10;
// Frequência do grão do falso relevo, em repetições por unidade de mundo.
uniform float relevo_escala : hint_range(0.5, 8.0) = 3.4;
// Exposição da rampa de luz do terreno. A medição na captura de abertura mostrava planície em 69% de
// valor, acima da faixa de 25% a 55% que docs/estudio/02-arte.md fixa; este ajuste traz o render para
// dentro da faixa sem mexer na paleta de hex_grid.gd.
// Luz mínima nas faces inclinadas. Sem ela a face na sombra fica com a cor do ambiente do céu, que
// é azul, e a serra inteira puxa para o azul-escuro em vez de cinza de rocha.
uniform float piso_de_luz : hint_range(0.0, 1.0) = 0.55;
uniform float exposicao : hint_range(0.2, 2.0) = 1.0;
// Diferença de brilho entre dois hexágonos vizinhos: dá identidade a cada casa sem virar xadrez.
uniform float variacao_tom : hint_range(0.0, 0.4) = 0.20;
// Variação de brilho em escala de província, medida em dezenas de hexágonos. Quebra o tapete
// uniforme do mapa aberto.
uniform float mancha_regional : hint_range(0.0, 0.4) = 0.12;

// Mar: três tons do raso para o fundo, mais a onda. A faixa de profundidade não é uniforme: ela
// chega pelo alfa da cor do vértice, calculada em hex_grid.gd pela distância até a costa.
uniform vec3 agua_rasa : source_color = vec3(0.19, 0.44, 0.46);
uniform vec3 agua_meia : source_color = vec3(0.13, 0.32, 0.39);
uniform vec3 agua_funda : source_color = vec3(0.085, 0.22, 0.31);
uniform float velocidade_da_onda : hint_range(0.0, 4.0) = 1.35;
uniform float brilho_da_onda : hint_range(0.0, 0.4) = 0.16;

// Névoa de guerra pintada na superfície do terreno, e não num plano por cima dele: a chapa flutuante
// foi reprovada em 03/12/2026 porque entre duas casas de alturas diferentes a parede do degrau subia
// acima da tinta e o campo de névoa lia como mosaico com rejunte brilhante. Aqui a casa coberta pinta
// o próprio terreno, parede e cume incluídos, então não existe geometria de névoa para vazar.
//
// O estado vem de scripts/nevoa3d.gd numa imagem de duas bandas do tamanho do mapa: R é o estado da
// casa (0 desconhecida, 128 explorada, 255 em visão) e G é o tom próprio da casa, já sorteado lá para
// esta conta não se repetir em dois lugares. A casa do pixel chega no UV do vértice, que hex_grid.gd
// preenche com coluna e linha exatas.
uniform sampler2D nevoa_estado : filter_nearest, repeat_disable;
// Tamanho da imagem de névoa, em casas. A casa do UV vira o centro do texel com meio texel de folga.
uniform vec2 nevoa_tamanho = vec2(1.0, 1.0);
// Zero devolve o terreno intacto: é o interruptor que as provas antigas de cena usam.
uniform float nevoa_ligada : hint_range(0.0, 1.0) = 0.0;
// As três tintas chegam em espaço linear, direto das constantes de scripts/nevoa3d.gd, por isso não
// levam o hint source_color: a conversão de sRGB aconteceria duas vezes.
uniform vec3 nevoa_cor_desconhecida = vec3(0.015, 0.0165, 0.0195);
uniform vec3 nevoa_cor_anel = vec3(0.039, 0.0429, 0.0507);
uniform vec3 nevoa_cor_explorada = vec3(0.62, 0.64, 0.68);
// Raio da casa e raio onde o corpo chapado termina e o anel de contorno começa, em unidades de mundo.
uniform float nevoa_raio_da_casa : hint_range(0.5, 4.0) = 1.0;
uniform float nevoa_raio_do_miolo : hint_range(0.5, 1.0) = 0.985;
// Metade da faixa de tom de cada casa coberta: é o que separa uma casa da vizinha sem desenhar aresta.
uniform float nevoa_jitter_maximo : hint_range(0.0, 0.1) = 0.02;


varying vec3 mundo;
varying vec3 normal_mundo;
varying float bioma;
varying float variacao;
// Casa do fragmento, em coluna e linha. Os três vértices de toda face levam a mesma casa, então não
// há interpolação entre casas e a emenda da tinta cai na aresta.
varying vec2 casa;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Ruído de valor com interpolação suave. Quatro hashes por amostra.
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

// Duas oitavas: a terceira já cai abaixo de quatro pixels na câmera de abertura e vira chuvisco cinza.
float fbm2(vec2 p) {
	float a = valor(p);
	float b = valor(p * 2.07 + vec2(11.3, 5.7));
	return a * 0.68 + b * 0.32;
}

// Grão do falso relevo: uma oitava manda nas formas e a segunda só firma a borda do brilho.
float grao(vec2 p) {
	float a = valor(p);
	float b = valor(p * 2.3 + vec2(3.7, 9.1));
	return a * 0.78 + b * 0.22;
}

// Padrão de um bioma numa projeção plana, recebendo p já escalado. A saída fica perto de 0,5 e é o
// multiplicador no fim do fragmento que devolve 1,0 para "sem efeito". Todas as frequências aqui são
// de mancha grande de propósito: a menor marca tem cerca de um terço de hexágono, porque na câmera de
// abertura (distância 24) o hexágono tem uns 70 px e a marca de 3 px do primeiro ajuste virava textura
// de tecido.
float padrao_do_bioma(vec2 p, float camada) {
	if (camada < 0.5) {
		// Água: marulho largo e lento, e uma mancha de fundo em escala de dezenas de hexágonos para o
		// oceano não ser uma cor só. Nada de onda curta: em duas direções ela virava hachura de tecido.
		vec2 q = p * 0.50 + vec2(TIME * ondulacao * 0.55, TIME * ondulacao * 0.20);
		float marulho = fbm2(q);
		float fundo = fbm2(p * 0.22 + vec2(7.0, 3.0));
		return 0.5 + (marulho - 0.5) * 0.30 + (fundo - 0.5) * 0.26;
	}
	if (camada < 1.5) {
		// Planície: capim quase uniforme com tufo escuro escasso. Marca esparsa lê como tufo; mancha
		// densa de dois tons lê como camuflagem, que foi o que apareceu na primeira tentativa.
		float tufo = smoothstep(0.58, 0.65, fbm2(p * 2.4 + vec2(13.0, 7.0)));
		float capim = fbm2(p * 6.5 + vec2(2.0, 5.0));
		return 0.5 - tufo * 0.30 + (capim - 0.5) * 0.12;
	}
	if (camada < 2.5) {
		// Campo: sulco de lavoura reto e fino, só em parte do campo. É a única marca do mapa com
		// direção, e é ela que separa o campo da planície de longe, sem precisar de matiz diferente.
		float m = fbm2(p * 0.70);
		float lavrado = smoothstep(0.42, 0.50, fbm2(p * 0.8 + vec2(3.0, 9.0)));
		float sulco = 1.0 - abs(sin(p.x * 5.0 + m * 0.9));
		return 0.5 + (sulco - 0.36) * 0.42 * lavrado + (m - 0.5) * 0.10;
	}
	if (camada < 3.5) {
		// Floresta: copa clara com vão escuro entre as copas. O vão é o que dá a sensação de dossel
		// visto de cima, e é ele que faz a floresta pesar mais que a planície no mapa.
		float copa = smoothstep(0.42, 0.50, fbm2(p * 1.6 + vec2(21.0, 4.0)));
		float vao = smoothstep(0.58, 0.64, fbm2(p * 2.6 + vec2(4.0, 12.0)));
		return 0.5 + (copa - 0.45) * 0.36 - vao * 0.22;
	}
	if (camada < 4.5) {
		// Colina: terra com pedra escassa aparecendo. Pedra em mancha pequena e separada, não em veio.
		float pedra = smoothstep(0.58, 0.65, fbm2(p * 1.9 + vec2(8.0, 2.0)));
		float terra = fbm2(p * 3.5);
		return 0.5 - pedra * 0.26 + (terra - 0.5) * 0.20;
	}
	// Montanha: crista de rocha com direção marcada e falha escura cortando. A direção é o que faz o
	// relevo ser lido como rocha em vez de nuvem.
	float m = fbm2(p * 0.90);
	// Face de rocha: pouca crista e grande, uma falha só, fundo neutro. Com 3,4 de frequência a
	// crista dava duas ondas por casa e virava papel amassado.
	float crista = 1.0 - abs(sin((p.x + p.y) * 1.6 + m * 3.0));
	float falha = smoothstep(0.62, 0.70, fbm2(p * 1.1 + vec2(4.0, 17.0)));
	return 0.5 + (crista - 0.36) * 0.34 - falha * 0.10;
}
// Quanto o falso relevo pesa em cada bioma: água é quase lisa, lavoura e rocha têm relevo forte.
float peso_do_relevo(float camada) {
	if (camada < 0.5) {
		return 0.35;
	}
	if (camada < 1.5) {
		return 0.65;
	}
	if (camada < 2.5) {
		return 1.30;
	}
	if (camada < 3.5) {
		return 0.95;
	}
	if (camada < 4.5) {
		return 1.15;
	}
	return 1.45;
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
	// O que chega em UV2 vem de hex_grid.gd: x é a camada do bioma, y é a variação de tom do hexágono.
	bioma = UV2.x;
	variacao = UV2.y;
	// UV é a casa: coluna em x e linha em y. hex_grid.gd escreve o mesmo par nos três vértices de
	// toda face, então o valor interpolado é a casa inteira e nunca um ponto no meio de duas.
	casa = UV;
}

void fragment() {
	vec3 linear = COLOR.rgb;
	float cinza = dot(linear, vec3(0.2126, 0.7152, 0.0722));
	vec3 cor = mix(vec3(cinza), linear, saturacao) * ganho_cor;

	float detalhe = detalhe_triplanar(mundo * textura_escala, normal_mundo);
	// Contraste em torno de 0.5, e o resultado vira multiplicador em torno de 1.0.
	detalhe = clamp(0.5 + (detalhe - 0.5) * textura_contraste, 0.0, 1.0);
	float multiplicador = 0.55 + detalhe * 0.90;

	// Ao longe o detalhe some para o multiplicador 1.0 e o mapa não fica granuloso.
	float perto = clamp(1.0 - length(VERTEX) / 85.0, 0.0, 1.0);
	float forca = textura_forca * mix(textura_longe, 1.0, perto);

	// A marca é contínua de propósito. Quantizar em três degraus foi testado e piorou: o ruído se
	// concentra perto de 0,5, então quase tudo caía no degrau do meio e o terreno ficava mais liso.

	// Falso relevo: o gradiente do grão no plano do tampo, projetado na direção do sol. O sol de
	// scripts/main.gd está em (-48°, -38°), então a luz chega de -x e +z no mundo: o declive que
	// olha para lá clareia e o que olha para o lado oposto escurece.
	float tampo = clamp(normal_mundo.y, 0.0, 1.0);
	// O gradiente sai do próprio padrão do bioma, e não de um ruído à parte: assim a luz acompanha a
	// marca que existe (sulco de lavoura, copa, crista) em vez de criar uma mancha nova por cima, que
	// foi o que virou camuflagem na primeira tentativa.
	vec2 pw = mundo.xz * textura_escala;
	float passo = 0.25;
	float d0 = padrao_do_bioma(pw, bioma);
	float ddx = padrao_do_bioma(pw + vec2(passo, 0.0), bioma);
	float ddz = padrao_do_bioma(pw + vec2(0.0, passo), bioma);
	float inclinacao = (0.62 * (ddx - d0) - 0.79 * (ddz - d0)) / passo;
	float brilho = 1.0 + clamp(inclinacao * relevo * peso_do_relevo(bioma) * tampo, -0.32, 0.32);

	cor *= mix(1.0, multiplicador, forca);
	cor *= mix(1.0, brilho, forca);
	// Mancha regional: uns 18 hexágonos de diâmetro, para o mapa não ser um tapete de cor só.
	cor *= 1.0 + (fbm2(mundo.xz * 0.055) - 0.5) * mancha_regional * 2.0;
	// Tom próprio de cada hexágono: diferença de brilho, não de matiz, para não virar xadrez colorido.
	cor *= 1.0 + (variacao - 0.5) * variacao_tom;

	// Mar em três faixas. O alfa do vértice vem de hex_grid.gd com a distância até a costa, então a
	// borda de cada faixa cai na aresta do hexágono e nenhuma faixa precisa de triângulo próprio.
	// A água era chapada: um azul só, com o mesmo brilho do tampo da montanha, e o olho não achava
	// onde o continente termina. Aqui ela escurece para o fundo, e a onda é uma frente só.
	if (COLOR.a > 0.05) {
		// O mar não herda o multiplicador do terreno: a água chapada que o autor viu era justamente
		// o tampo do hexágono com textura de lavoura e falso relevo, que no mar vira duna branca.
		// Aqui a cor sai só da faixa, do marulho fino e da onda.
		float t = clamp((COLOR.a - 0.2) / 0.6, 0.0, 1.0);
		vec3 mar = t < 0.5 ? mix(agua_rasa, agua_meia, t * 2.0) : mix(agua_meia, agua_funda, (t - 0.5) * 2.0);
		// Marulho em frequência alta: na frequência do tampo, a mancha larga do bioma voltava a
		// aparecer na água como faixa clara atravessando o azul, que é a duna de novo. Fina, ela lê
		// como brilho de superfície. Todo o detalhe do mar respeita a força da textura: é o mesmo
		// botão que liga o grão do terreno, então o mar chapado da prova de quadro (força zero) é
		// chapado de verdade, sem marulho nem onda.
		// A revisão de 03/12/2026 disse que a textura da água tinha decaído, e a primeira resposta
		// foi subir o peso do marulho largo de 0,34 para 0,95. Errado: aquele peso multiplica a soma
		// do bioma, que já traz a mancha do tamanho do hexágono, e a mancha foi de ±5 % para ±14 % do
		// brilho: lê como nuvem sobre o azul, não como superfície. A marca que faltava não era essa.
		// O peso largo volta ao de sempre e a superfície entra separada, três vezes mais curta, que é
		// a escala em que o olho lê água em vez de névoa. Toda ela respeita a força da textura.
		float marulho = padrao_do_bioma(mundo.xz * textura_escala * 2.6, 0.0);
		vec2 q_fino = mundo.xz * textura_escala * 7.8
			+ vec2(TIME * ondulacao * 0.85, -TIME * ondulacao * 0.55);
		float fino = fbm2(q_fino);
		mar *= 0.90 + ((marulho - 0.5) * 0.34 + (fino - 0.5) * 0.45) * forca;
		// Onda direcional: a frente anda na diagonal, e a crista é estreita de propósito. Uma crista
		// larga num mar de cor quase uniforme não lê como onda: lê como faixa clara atravessando o
		// azul, que é a mesma duna de antes com outro nome. Estreita, ela lê como linha de onda.
		float frente = dot(mundo.xz, vec2(0.62, 0.78));
		float onda = sin(frente * 2.2 + TIME * velocidade_da_onda) * 0.5 + 0.5;
		float crista = smoothstep(0.86, 1.0, onda);
		mar *= 0.94 + crista * 0.30 * forca;
		// Cintilância curta na crista: é o que diz que a superfície é líquida, já que o material não
		// tem especular (o `specular_disabled` do topo do arquivo é do shader do terreno).
		mar += mar * smoothstep(0.92, 1.0, onda) * brilho_da_onda * 2.0 * forca;
		// A espuma fica toda na beirada da casa de terra (hex_grid.gd clareia o bisel), não aqui: no
		// mar a faixa é por casa inteira, então qualquer espuma no fragmento virava um anel largo e
		// claro em volta de todo continente.
		cor = mar;
	}

	ALBEDO = cor;
	ROUGHNESS = aspereza;
	METALLIC = 0.0;

	// Névoa de guerra na própria superfície do terreno. Nenhum plano, nenhuma malha, nenhum desvio:
	// o que está coberto é este fragmento, e o que não está coberto não é tocado.
	if (nevoa_ligada > 0.5) {
		vec2 amostra = (casa + vec2(0.5)) / nevoa_tamanho;
		vec4 da_imagem = texture(nevoa_estado, amostra);
		// Centro da casa no mundo, pela mesma conta de tile_to_world em scripts/hex_grid.gd:
		// x = raiz(3) * raio * (coluna + linha / 2), z = 1,5 * raio * linha. Como a casa do pixel vem
		// do UV e não de uma projeção de tela, a conta fecha em qualquer canto do mapa.
		vec2 centro = vec2(1.7320508075688772 * nevoa_raio_da_casa * (casa.x + casa.y * 0.5),
			1.5 * nevoa_raio_da_casa * casa.y);
		vec2 d = mundo.xz - centro;
		// Métrica do hexágono de topo pontudo: a distância até a aresta é o maior dos três eixos
		// normais, e o divisor é o raio inscrito, então a aresta vale exatamente 1,0 e a tinta para
		// no raio da casa, sem invadir a vizinha.
		float inraio = 0.8660254037844386 * nevoa_raio_da_casa;
		float raio = max(abs(d.x), max(abs(0.5 * d.x + inraio * d.y),
			abs(0.5 * d.x - inraio * d.y))) / inraio;
		float jitter = da_imagem.g * 2.0 - 1.0;
		if (da_imagem.r < 0.25) {
			// Casa desconhecida: chapa opaca e chapada. Sem albedo não entra luz do sol (o diffuse
			// multiplica o albedo), e o especular do topo do arquivo já está desligado no render_mode,
			// então não há brilho de sol para escrever aqui. O ambiente do céu é outra história: ele é
			// lido do SH do céu, não multiplica o albedo e é a NORMAL que decide quanto cada face
			// recebe. Com o sol fora e o ambiente dentro, o cume da montanha continuava com uma face
			// mais clara que a outra dentro da tinta, e o relevo aparecia como fantasma de 46 a 53.
			// Achatar a normal em "para cima" na casa coberta iguala o ambiente em toda a superfície
			// dela, e como a tinta é só EMISSION o resto do desenho não muda. Custo: uma conta por
			// fragmento, sem leitura de textura a mais.
			// A parede do degrau é superfície da casa mais alta, então ela também recebe a tinta
			// desta casa, e recebe o corpo, não o anel: pintada com o anel ela virava uma cunha clara
			// de 20 a 40 px entre duas casas cobertas, que é o rejunte brilhante da chapa. Só o tampo
			// leva o contorno, e é o contorno que desenha o hexágono. A normal do mundo separa os dois
			// sem nenhum dado novo na malha: o bisel do tampo sobe 0,03 em 0,12 de raio, então ele é
			// quase horizontal e cai no anel; a parede é vertical e cai no corpo.
			vec3 normal_do_mundo = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			float tampo = smoothstep(0.55, 0.85, normal_do_mundo.y);
			vec3 tinta = nevoa_cor_desconhecida;
			if (raio > nevoa_raio_do_miolo) {
				tinta = mix(nevoa_cor_desconhecida, nevoa_cor_anel, tampo);
			}
			NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
			ALBEDO = vec3(0.0);
			EMISSION = tinta * (1.0 + jitter * nevoa_jitter_maximo);
			ROUGHNESS = 1.0;
			METALLIC = 0.0;
		} else if (da_imagem.r < 0.75) {
			// Casa explorada e fora de visão: memória, não cobertura. A cor do terreno continua
			// ali, só escurecida, para o relevo que o jogador já conhece continuar legível.
			ALBEDO = cor * nevoa_cor_explorada;
		}
	}
}

void light() {
	// A normal usada aqui é a geométrica do vértice (varying), não a NORMAL do fragmento: o terreno
	// é desenhado com cull_disabled, então numa parede virada para longe do sol a NORMAL chega
	// virada para a câmera. Com ela, a parede caía na banda alta e o enchimento não entrava, e o
	// que sobrava era só o ambiente azul do céu: é a parede azul-escura que o autor apontou.
	float n = clamp(dot(normalize(normal_mundo), LIGHT), 0.0, 1.0);
	// Pequena quebra na fronteira da banda para o contorno não ficar serrilhado.
	// A função de luz não recebe VERTEX, então o ruído sai da normal.
	float ruido = fract(sin(dot(normal_mundo.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float b = banda_baixa + (ruido - 0.5) * quebra;
	float fator;
	if (n < b) {
		fator = forca_baixa;
	} else if (n < banda_alta) {
		fator = forca_media;
	} else {
		fator = forca_alta;
	}
	// Enchimento nas faces que ficaram na banda baixa. A rampa manda a face virada para longe do sol
	// para a banda baixa, e ali a única luz que sobra é o ambiente do céu, que é azul: a parede da
	// serra lia azul-escuro ao lado do cume claro, que é o defeito que o autor apontou. O enchimento
	// é luz do próprio sol (LIGHT_COLOR, quente), não passa pela sombra (ATTENUATION) e só vale
	// abaixo de banda_baixa: o tampo plano e a face iluminada continuam exatamente na rampa.
	float baixo = 1.0 - smoothstep(0.0, banda_baixa, n);
	float enchimento = piso_de_luz * baixo;
	DIFFUSE_LIGHT += (fator * ATTENUATION + enchimento) * exposicao * LIGHT_COLOR / PI;
}
