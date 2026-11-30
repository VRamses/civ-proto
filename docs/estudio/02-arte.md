# Arte: decisão de estilo e bíblia v0.1

## A pergunta: cel shading cai bem?

Cai, mas **não do jeito clássico**. Cel shading com contorno preto em tudo, do tipo anime, briga com o nosso mapa por três motivos concretos:

1. O hexágono já tem aresta. Contorno preto em cada hexágono desenha a grade duas vezes e o mapa vira uma colcha de retalhos.
2. Contorno engole relevo. A leitura de altura depende de sombra e de gradiente; traço duro achata a montanha em adesivo.
3. Em zoom afastado o contorno vira ruído e serrilhado, e a grade já tem linha própria.

O alvo é outro: **cel shading suave, de duas a três bandas, sem contorno no terreno, com contorno fino só em unidade e edifício**. A luz continua fazendo volume, a cor fica chapada e limpa, e o modelo barato não denuncia o próprio polígono, que é exatamente o que você pediu: modelo simples, cenário e textura caprichados.

Vale registrar o que o Civ VI realmente faz, porque a memória engana: ele **não é cel shading**. É PBR estilizado, com proporção exagerada, paleta saturada, sombra suave, textura pintada à mão e quase nenhum contorno. O que dá a impressão de "desenho" é a silhueta e a cor, não a banda de luz. Ou seja, o seu instinto de "Civ VI, mas com modelo menos detalhado" leva naturalmente para o híbrido, não para o toon puro.

## As três opções

| Opção | Como fica | Custo de arte | Risco | Veredito |
|---|---|---|---|---|
| A. Realista estilizado (PBR) | Volume realista, textura pintada, sem banda | Alto: textura 1k a 2k por bioma, normal map, muito retrabalho | Alto: modelo simples fica feio ao lado de textura realista | Descartado |
| B. Toon puro com contorno | Chapado, traço preto em tudo, cara de anime | Baixo em textura, alto em consistência de traço | Alto no mapa: grade duplicada, relevo achatado | Descartado |
| **C. Cel shading suave, sem contorno no terreno** | 2 a 3 bandas de luz, cor chapada, contorno fino em unidade | Médio e previsível | Baixo | **Escolhido** |

## Decisão

Adotamos a opção C, com estas regras fixas:

- **Terreno:** shader com rampa de 3 bandas (sombra, meio-tom, luz), sem contorno, rugosidade alta, textura tiling 512 px com variação por cor de vértice.
- **Água:** exceção consciente. Brilho especular, duas cores (raso e fundo) e espuma na costa. Água chapada demais parece plástico.
- **Unidade e edifício:** mesma rampa, mais contorno por casco invertido (inverted hull) de 1,5 px, mais rim light. É o que separa a peça do chão.
- **Sombra:** suave e direcional, uma só fonte de luz. Sem segunda luz colorida.
- **Nada de normal map na versão 1.** Detalhe vem de silhueta e de cor, não de mapa.

## Implementação no Godot

O caminho é um `ShaderMaterial` com `spatial`, uma textura de rampa de 3 pixels e a luz difusa quantizada:

```glsl
shader_type spatial;
uniform sampler2D ramp : hint_default_white, filter_nearest;
uniform sampler2D tex : hint_default_white, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);

void fragment() {
    vec3 base = texture(tex, UV).rgb * COLOR.rgb * tint;
    ALBEDO = base;
    ROUGHNESS = 0.85;
    SPECULAR = 0.1;
}

void light() {
    float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
    float banda = texture(ramp, vec2(ndl, 0.5)).r;
    DIFFUSE_LIGHT += banda * ATTENUATION * LIGHT_COLOR / PI;
}
```

O contorno é um segundo passe com `cull_front`, material `unshaded` preto e vértice deslocado na normal, aplicado só no `MultiMesh` de unidades. O custo é baixo e o ganho de leitura é grande.

### O que está de fato no jogo

O shader do terreno é `shaders/terreno.gdshader`. Ele não usa textura de rampa: as três bandas são decididas por comparação com dois limiares, e a cor vem do vértice já em espaço linear. Os valores que estão no arquivo hoje:

| Uniforme | Valor | Para que serve |
|---|---|---|
| `banda_baixa` | 0,30 | onde termina a sombra |
| `banda_alta` | 0,68 | onde começa a luz cheia |
| `forca_baixa`, `forca_media`, `forca_alta` | 0,50, 0,80, 0,96 | quanto cada banda recebe |
| `saturacao` | 0,78 | 1 é a cor original, 0 é cinza |
| `ganho_cor` | 1,0 | clareia sem estourar |

A saturação ficou abaixo de 1 porque a primeira versão com as cores originais do vértice ficou ácida demais na tela. Com 0,78 o verde de campo vira sálvia e a água continua legível como água. Para voltar ao visual anterior, basta subir `saturacao` para 1,0 no arquivo do shader.

A textura de tiling 512 px por bioma continua pendente: hoje a variação de cor vem só do vértice e de um ruído de semente.


## Bíblia de arte v0.1

### Paleta de bioma

Valores já em uso no protótipo, com o hexadecimal equivalente e a luminância aproximada. A coluna de luminância existe para o teste de leitura em preto e branco.

| Bioma | RGB | Hex | Luminância | Papel |
|---|---|---|---|---|
| Água | 0.10, 0.30, 0.42 | `#1A4D6B` | 0.25 | Fundo, nunca protagonista |
| Planície | 0.42, 0.52, 0.24 | `#6B853D` | 0.45 | Terreno neutro, base de comida |
| Campo | 0.56, 0.55, 0.29 | `#8F8C4A` | 0.55 | Terreno bom, mais claro que a planície |
| Floresta | 0.17, 0.32, 0.15 | `#2B5226` | 0.28 | Terreno fechado, produção |
| Colina | 0.44, 0.40, 0.28 | `#706647` | 0.40 | Relevo médio |
| Montanha | 0.40, 0.40, 0.42 | `#666666` | 0.40 | Barreira, cinza neutro |

Problema conhecido: floresta e água têm luminância parecida, e montanha empata com colina. A correção não é mudar a cor, é mudar a **textura e a silhueta**: floresta ganha árvores em relevo, água ganha brilho e costa clara, montanha ganha pico nevado acima de certa altura. Cor sozinha não resolve leitura; silhueta resolve.

### Regra de valor

Terreno fica entre 25% e 55% de valor. Unidade e edifício ficam entre 65% e 90%. Interface fica acima de 90% sobre fundo de 10% a 20%. Isso garante que a peça que se move é sempre o ponto mais claro da tela, que é a hierarquia que o olho precisa.

### Cores de jogador

Oito cores, todas distinguíveis em deuteranopia, cada uma com um ícone próprio porque **cor nunca vai sozinha**:

`#3E8E41` verde, `#C0392B` vermelho, `#2E5FA3` azul, `#B8860B` dourado, `#7D3C98` roxo, `#16796B` turquesa, `#D35400` laranja, `#4A4A4A` grafite.

### Tipografia e componentes

Uma família só, sem serifa, com dois pesos. Tamanho mínimo 14 px na interface, 16 px em painel de leitura, 28 px em título de tela. Raio de canto 8 px em cartão e 6 px em botão. Sombra única: deslocamento 0 2 px, desfoque 6 px, preto a 35%.

### Orçamento de modelo

| Tipo | Triângulos | Textura |
|---|---|---|
| Unidade | 300 a 900 | Atlas compartilhado de 1024 px |
| Edifício de cidade | 200 a 600 | Mesmo atlas |
| Maravilha | 1.500 a 3.000 | Textura própria de 512 px |
| Prop de terreno (árvore, rocha) | 50 a 200 | Atlas compartilhado |
| Hexágono de terreno | 12 a 40 | 1 textura tiling por bioma, 512 px |

Somando: 6 texturas de bioma, 1 atlas de unidade, 1 atlas de prop, 6 texturas de maravilha.

### Fonte de asset

Sem artista contratado (decisão 001), a arte vem de três fontes, sempre nesta ordem:

1. **Kit CC0 de construção** (Kenney, KayKit, Quaternius, Poly Pizza): modelo pronto, silhueta ajustada ao nosso estilo. Um kit só, escolhido no Sprint 1, porque a proporção das casas define a escala de tudo.
2. **Prop procedural:** árvore, rocha e campo gerados por script com semente. Dá variação sem custo e resolve o defeito clássico do kit, que é repetir o mesmo objeto no mapa inteiro.
3. **Modelo próprio**, só onde o kit falha e a silhueta importa.

Três regras valem para qualquer asset, inclusive kit:

- Nada de CC-BY nem de "grátis para uso pessoal". Só CC0 ou comprado com uso comercial.
- Todo asset entra em `CREDITOS.md` no mesmo commit, senão a opção de abrir o código no futuro morre sem aviso.
- O teto de triângulo vale para kit também: kit é feito para outro jogo e costuma vir com o dobro do nosso orçamento, então passa por decimação na importação.

## Consistência entre telas

Toda tela, do mapa ao menu de salvar, obedece a estas cinco regras. A revisão de arte reprova a tela que violar qualquer uma:

1. Mesma paleta de interface (cinza escuro `#1B1F24`, cartão `#242A31`, destaque `#D9A441`).
2. Mesmo raio de canto e mesma sombra.
3. Mesmo par tipográfico com os mesmos três tamanhos.
4. Ícones com traço de 2 px, sempre monocromáticos, coloridos só por estado.
5. Nenhuma tela usa imagem de fundo diferente do padrão do jogo.
6. Nenhum modelo entra com material próprio: todo asset recebe o shader do estúdio, mesmo que perca detalhe na conversão. É o que faz um kit genérico parecer do jogo.

## Teste de leitura

Antes de aprovar qualquer marco visual, a captura passa por três provas:

1. **Preto e branco:** converter a captura para escala de cinza e conferir se terreno, unidade e interface continuam separáveis.
2. **Miniatura:** reduzir para 320 px de largura e conferir se ainda se entende onde tem terra, onde tem água e onde tem peça.
3. **Olho novo:** alguém que nunca viu o jogo descreve a cena em uma frase. Se a frase não bater com a intenção, a culpa é da arte, não do observador.
