shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_burley;

// Rampa de 3 bandas, no espírito do cel shading escolhido em docs/estudio/02-arte.md.
// A cor vem do vértice, já em espaço linear, então aqui só se decide quanto de luz cada banda recebe
// e quanto de cor sobra depois de tirar saturação.
//
// A textura é procedural: não existe arquivo de imagem de terreno neste projeto. Ela é uma marca por
// bioma, com direção própria e entre 8 e 40 px na câmera de abertura (o hexágono tem uns 160 px ali),
// projetada em três planos pela normal de mundo. A amplitude do albedo fica em ±27 %, que mede uns
// ±12 % de brilho em sRGB: marca de 100 px com ±45 % de amplitude, que era a de 03/12, lia como
// camuflagem de pântano e é o defeito que esta rodada corrige.
// O falso relevo (gradiente do grão virando luz) saiu: somado à marca, ele era metade da mancha.
// Nada aqui pinta cor nova: tudo multiplica a cor do vértice, então mudar a paleta em hex_grid.gd
// acompanha sem ajuste.

uniform float banda_baixa : hint_range(0.0, 1.0) = 0.30;
uniform float banda_alta : hint_range(0.0, 1.0) = 0.68;
// A face na sombra não pode passar da metade da face iluminada. Com 0.50 de força e 0.55 de
// enchimento ela somava 1.05, mais que o tampo plano (0.80): a serra inteira lia como chapa cinza
// sem face escura, que é o defeito apontado pelo autor em 08/12/2026.
uniform float forca_baixa : hint_range(0.0, 1.5) = 0.34;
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
// Repetições do padrão por unidade de mundo. Com 1.9 a marca de 25 px e o grão fino de 8 px cabem na
// câmera de abertura, onde o hexágono ocupa uns 160 px. Marca de 100 px, que era a de 03/12, volta a
// ler como mancha de nuvem.
uniform float textura_escala : hint_range(0.05, 4.0) = 1.9;
// Amplitude total do albedo: 0.55 faz a marca clara chegar a 1.275 e a escura a 0.725, que mede uns
// ±12 % de brilho em sRGB na captura de abertura. O teto da faixa é 1.2 porque daí para cima a marca
// de 25 px começa a ler como camuflagem de novo.
uniform float textura_contraste : hint_range(0.0, 1.2) = 0.64;
// Quanto do detalhe sobrevive ao longe, para o mapa aberto não virar chuvisco.
uniform float textura_longe : hint_range(0.0, 1.0) = 0.30;
// Água: deslocamento lento do marulho, em unidade por segundo. Zero congela a superfície.
uniform float ondulacao : hint_range(0.0, 0.5) = 0.16;
// O falso relevo foi aposentado em 08/12/2026: o gradiente do grão virando luz, somado à marca de
// 100 px, era metade da mancha que o autor leu como pântano. O uniforme continua declarado porque é
// do contrato com tools/teste_textura.gd e com hex_grid.gd, e virou o atenuador do grão: em 1 o
// terreno fica chapado. O jogo manda zero.
uniform float relevo : hint_range(0.0, 0.4) = 0.0;
// Frequência do grão do falso relevo. Sem uso no desenho de hoje, mantida pelo mesmo contrato.
uniform float relevo_escala : hint_range(0.5, 8.0) = 3.4;
// Exposição da rampa de luz do terreno. A medição na captura de abertura mostrava planície em 69% de
// valor, acima da faixa de 25% a 55% que docs/estudio/02-arte.md fixa; este ajuste traz o render para
// dentro da faixa sem mexer na paleta de hex_grid.gd.
// Luz mínima nas faces inclinadas. Sem ela a face na sombra fica com a cor do ambiente do céu, que
// é azul, e a serra inteira puxa para o azul-escuro em vez de cinza de rocha. Com 0.20 o enchimento
// só completa a banda baixa até 0.54, abaixo do tampo plano em 0.80: a sombra continua sombra.
uniform float piso_de_luz : hint_range(0.0, 1.0) = 0.20;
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

// Grão fino de superfície: duas oitavas para o brilho não ficar com cara de ruído de televisão.
float grao(vec2 p) {
	float a = valor(p);
	float b = valor(p * 2.3 + vec2(3.7, 9.1));
	return a * 0.78 + b * 0.22;
}

// Marca de um bioma numa projeção plana, recebendo p já escalado. Sai perto de 0.5, e é o
// multiplicador do fragmento que converte o desvio em albedo.
//
// A escala é a decisão desta rodada. Na câmera de abertura o hexágono ocupa uns 160 px, então
// - marca de 25 a 40 px (frequência 1 a 2 aqui) lê como terreno;
// - marca de 100 px (frequência 0.4, a de 03/12) lia como mancha de nuvem sobreposta, que é o
//   "aspecto camuflagem" apontado pelo autor;
// - marca de 3 px vira textura de tecido.
// `nitidez` vem da pegada do pixel: 1 de perto, 0 no fim do mapa. Ela segura o grão fino ao longe,
// senão a marca de 8 px vira chuvisco no mapa aberto.
// Nenhum padrão de terreno daqui para baixo usa seno com direção. A captura de 08/12/2026 mostrou
// que seno direcional no tampo lê como chapa de metal ondulado, mesmo curto e mesmo apagado na
// divisa do talhão: o olho acha a periodicidade antes de achar o bioma, e o autor chamou de ranhura.
// A marca agora sai de ruído de valor em duas ou três escalas, que não tem direção nem fase, então
// não desenha listra e não desenha anel. Quem separa os biomas é o tom e o tamanho do grumo.


float padrao_do_bioma(vec2 p, float camada, float nitidez) {
	if (camada < 0.5) {
		// Água: marulho largo e lento, e uma mancha de fundo em escala de dezenas de hexágonos para o
		// oceano não ser uma cor só. Nada de onda curta: em duas direções ela virava hachura de tecido.
		vec2 q = p * 0.50 + vec2(TIME * ondulacao * 0.55, TIME * ondulacao * 0.20);
		float marulho = fbm2(q);
		float fundo = fbm2(p * 0.22 + vec2(7.0, 3.0));
		return 0.5 + (marulho - 0.5) * 0.30 + (fundo - 0.5) * 0.26;
	}
	if (camada < 1.5) {
		// Planície: capim em moita curta e redonda, sem direção. A versão anterior esticava o tufo na
		// direção de um vento local, crossado com frequência maior do outro lado, e na captura de
		// 08/12/2026 o resultado foram ranhuras paralelas de chapa ondulada na casa inteira. A moita
		// de ruído não tem para onde correr: o grumo é redondo e muda de lugar a cada casa.
		float moita = valor(p * 2.0 + vec2(41.0, 7.0));
		float onde = smoothstep(0.34, 0.62, valor(p * 0.55 + vec2(31.0, 19.0)));
		float folha = grao(p * 5.4 + vec2(3.0, 11.0));
		return 0.5 + (moita - 0.5) * 0.40 * mix(0.45, 1.0, onde)
			+ (folha - 0.5) * 0.24 * nitidez;
	}
	if (camada < 2.5) {
		// Campo: lavoura em talhão largo, cada talhão um tom, com restolho por cima. O sulco de seno
		// saiu: com passo fixo de 22 ele lia como chapa corrugada, e com passo sorteado desenhava o
		// anel de sempre. O que separa campo de planície agora é o talhão de tom, que é lote de ruído
		// em quatro degraus, mais o restolho grosso. A divisa do talhão é reta de degrau de propósito:
		// lavoura tem divisa, e é ela que diz de longe que aqui é lavoura e não capim.
		float lote = valor(p * 0.42 + vec2(13.0, 29.0));
		float talhao = mix(0.34, 0.66, floor(lote * 4.0) / 3.0);
		float restolho = valor(p * 4.2 + vec2(5.0, 2.0));
		float grumo = grao(p * 2.6 + vec2(9.0, 21.0));
		return 0.5 + (talhao - 0.5) * 0.40 + (restolho - 0.5) * 0.22 * nitidez
			+ (grumo - 0.5) * 0.14 * nitidez;
	}
	if (camada < 3.5) {
		// Floresta: copa cheia com vão fino e escuro entre as copas. O vão é o que dá dossel visto de
		// cima; sem ele a floresta vira mancha verde lisa.
		float copa = valor(p * 1.5 + vec2(23.0, 5.0));
		float vao = smoothstep(0.52, 0.80, valor(p * 2.6 + vec2(7.0, 19.0)));
		float folha = valor(p * 6.0 + vec2(2.0, 9.0));
		return 0.5 + (copa - 0.5) * 0.70 - vao * 0.42 + (folha - 0.5) * 0.18 * nitidez;
	}
	if (camada < 4.5) {
		// Colina: terra com pedra miúda solta. O risco de encosta saiu, que era seno e virava ranhura
		// como o sulco do campo; o que dá relevo agora é a pedra pequena e separada mais o grumo de
		// terra. Pedra pequena e separada, não veio: veio é da montanha, aqui a terra é o que manda.
		float terra = valor(p * 1.15 + vec2(4.0, 17.0));
		float pedra = smoothstep(0.52, 0.74, valor(p * 3.4 + vec2(11.0, 3.0)));
		float grumo = grao(p * 2.2 + vec2(7.0, 33.0));
		return 0.5 + (terra - 0.5) * 0.50 + (pedra - 0.30) * 0.46
			+ (grumo - 0.5) * 0.16 * nitidez;
	}
	// Montanha: junta de rocha, não mancha. As versões anteriores falharam pelo mesmo motivo: padrão
	// grande lia como decalque colado na encosta, e o mesmo desenho reaparecia a cada casa. Agora o
	// que existe é uma rede de fratura fina, que é o que o olho lê como pedra partida, mais um grão
	// fino que segura a superfície de perto. A amplitude é baixa de propósito: o volume quem faz é a
	// luz, e o padrão só precisa dizer que a superfície é mineral.
	float junta = 1.0 - abs(valor(p * 3.1 + vec2(23.0, 12.0)) * 2.0 - 1.0);
	junta = pow(clamp(junta, 0.0, 1.0), 7.0);
	float junta_fina = 1.0 - abs(valor(p * 7.9 + vec2(5.0, 41.0)) * 2.0 - 1.0);
	junta_fina = pow(clamp(junta_fina, 0.0, 1.0), 9.0);
	float po = valor(p * 21.0 + vec2(9.0, 2.0));
	return 0.5 - junta * 0.20 - junta_fina * 0.10 + (po - 0.5) * 0.14;
}

// Três projeções ponderadas pela normal de mundo: o tampo do hexágono pesa no plano XZ e a parede
// vertical pesa no plano que contém a altura. Sem isso a textura escorrega na lateral do morro.
// O domínio é contínuo no mapa inteiro, sem deslocamento por hexágono, para o padrão não cortar na
// divisa entre duas casas de mesmo bioma.
float detalhe_triplanar(vec3 p, vec3 n, float nitidez) {
	vec3 w = pow(abs(n), vec3(4.0));
	float soma = w.x + w.y + w.z;
	if (soma < 0.0001) {
		w = vec3(0.0, 1.0, 0.0);
		soma = 1.0;
	}
	w /= soma;
	float x = padrao_do_bioma(p.zy, bioma, nitidez);
	float y = padrao_do_bioma(p.xz, bioma, nitidez);
	float z = padrao_do_bioma(p.xy, bioma, nitidez);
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

	// Pegada do pixel no mundo. É ela que decide até onde a marca fina sobrevive: com o grão de 8 px
	// na câmera de abertura a pegada é 0.012, e no fim do mapa passa de 0.08. Sem essa conta o grão
	// vira chuvisco de moiré lá longe, e o mapa aberto fica sujo em vez de texturado.
	float pegada = max(length(fwidth(mundo.xz)), 0.0005);
	float nitidez = 1.0 - smoothstep(0.03, 0.10, pegada);
	float detalhe = detalhe_triplanar(mundo * textura_escala, normal_mundo, nitidez);
	// Micro-relevo: grão fino de 3 a 5 px na câmera de abertura, em duas escalas, para o tampo ter
	// material sem trazer de volta a mancha grande. Nada de seno com fase de ruído lento: a primeira
	// versão desta linha era `sin(dot(p, fio) * 12.5 + embaco * 4.0)` e a captura de 08/12/2026
	// mostrou anel concêntrico em volta de cada nó do ruído, o mesmo defeito que o sulco da colina
	// tinha. Grão de valor não tem fase, então não tem anel.
	float micro_fino = grao(mundo.xz * textura_escala * 11.0 + vec2(5.0, 37.0));
	float micro_medio = valor(mundo.xz * textura_escala * 4.6 + vec2(13.0, 3.0));
	detalhe += ((micro_fino - 0.5) * 0.36 + (micro_medio - 0.5) * 0.20) * nitidez;
	// `relevo` virou atenuador do grão: em 1 o terreno fica chapado. O material manda zero, então no
	// jogo o grão entra inteiro; o uniforme continua existindo porque é do contrato com a prova.
	detalhe = mix(detalhe, 0.5, relevo);
	// A marca entra em torno de 1.0, com a amplitude declarada em textura_contraste. Não existe mais
	// degrau, e também não existe mais gradiente virando luz: era o par marca grande + gradiente que
	// lia como camuflagem de pântano.
	float multiplicador = 1.0 + (detalhe - 0.5) * textura_contraste;

	// Ao longe o detalhe some para o multiplicador 1.0 e o mapa não fica granuloso.
	float perto = clamp(1.0 - length(VERTEX) / 85.0, 0.0, 1.0);
	float forca = textura_forca * mix(textura_longe, 1.0, perto);

	cor *= mix(1.0, multiplicador, forca);
	// Mancha regional: uns 18 hexágonos de diâmetro, para o mapa não ser um tapete de cor só.
	cor *= 1.0 + (fbm2(mundo.xz * 0.055) - 0.5) * mancha_regional * 2.0;
	// Tom próprio de cada hexágono: diferença de brilho, não de matiz, para não virar xadrez colorido.
	cor *= 1.0 + (variacao - 0.5) * variacao_tom;

	// Volume da rocha. O que apagava a montanha não era a rampa do sol: era o ambiente do céu, que
	// entra em toda superfície e é igual em toda faceta, e ele pesa mais que a luz do sol neste
	// cenário. Aqui a própria inclinação da faceta escurece o albedo da rocha, então ela separa
	// mesmo no ambiente. O sol deste jogo é fixo, então a direção entra como constante.
	if (bioma > 4.5) {
		vec3 para_o_sol = vec3(-0.412, 0.743, 0.527);
		float sol = clamp(dot(normalize(normal_mundo), para_o_sol), 0.0, 1.0);
		// A rampa de 0,52 a 1,34 era suave demais: com a normal lisa do campo de altura a encosta
		// inteira caia num cinza so e a montanha lia como nuvem de pedra. Rocha tem contraste alto,
		// entao a banda clara estoura e a escura cai fundo, e a curva fechada concentra a passagem
		// numa faixa estreita, que e o que desenha a crista em vez de manchar a encosta.
		float luz = smoothstep(0.14, 0.86, sol);
		cor *= mix(0.34, 1.46, pow(luz, 1.40));
		// Grao de rocha que nao respeita a nitidez: a pedra tem que continuar granulada no mapa
		// afastado, onde o detalhe do bioma ja desistiu por causa da pegada do pixel.
		float granulado = valor(mundo.xz * 7.0 + vec2(3.0, 19.0));
		cor *= 1.0 + (granulado - 0.5) * 0.18;
		// Estrato: banda horizontal pela altura do mundo, continua de uma casa para a outra porque
		// nao depende do hexagono. E o sinal que faz o olho ler camada de rocha e nao duna.
		float estrato = fbm2(vec2(mundo.y * 6.0, 0.5));
		cor *= 1.0 + (estrato - 0.5) * 0.16;
	}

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
		float marulho = padrao_do_bioma(mundo.xz * textura_escala * 2.6, 0.0, nitidez);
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
	// A montanha tem cinco degraus em vez de três. Com três, quase toda encosta de rocha caía na
	// banda média e o maciço lia chapado, sem sombra nenhuma: o autor apontou isso em 08/12/2026, ao
	// dizer que a montanha estava sem sombreamento. Cinco degraus separam as facetas do campo de
	// altura e não tocam na rampa de três bandas do chão plano, que é a que o resto do mapa usa.
	if (bioma > 4.5) {
		float q = clamp(n, 0.0, 1.0);
		float degrau = min(floor(q * 5.0), 4.0) / 4.0;
		// Os degraus são fundos e vão acima de 1 no topo: a encosta de rocha sempre cai abaixo da
		// banda alta, então com a faixa do chão ela ficava mais escura que a planície iluminada e o
		// maciço lia apagado. Aqui a rocha tem luz própria, com cinco saltos bem separados.
		fator = mix(0.34, 1.25, degrau);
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
