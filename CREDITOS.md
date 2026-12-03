# Créditos e licenças de terceiros

O jogo é proprietário, mas usa componentes de terceiros que mantêm a licença original. Este arquivo é a lista obrigatória. Todo item novo entra aqui no mesmo commit que o adiciona.

## Motor

| Componente | Versão | Licença | Uso |
|---|---|---|---|
| Godot Engine | 4.7.2 | MIT | Motor, usado como biblioteca. A licença MIT permite uso em software proprietário desde que o aviso de copyright seja mantido |

## Assets

| Asset | Versão | Autor | Origem | Licença | Uso no jogo |
|---|---|---|---|---|---|
| Kenney Castle Kit, 64 peças de construção em `.glb` | 2.0, de 27/03/2024 | Kenney (https://www.kenney.nl) | https://kenney.nl/assets/castle-kit | CC0 1.0, escrita na página oficial e repetida no `LICENSE-kenney.txt` que veio dentro do pacote | Reserva de arte para edifício, muralha, portão, ponte e prop do mapa. Ficam em `assets/kits/kenney-castelo/`, com a medição de triângulo e a regra de composição no `LEIA.md` da mesma pasta. Em 02/12/2026 o kit está importado, medido e creditado, e o mapa ainda desenha a cidade com a malha própria de `scripts/construcao.gd`: peça do kit só entra no jogo depois do shader de paleta, porque a regra do estúdio é que nenhum modelo apareça com o material dele |

As 64 peças somam 11.606 triângulos, e nenhuma peça passa de 556. Duas peças foram decimadas na importação, `wall-corner-half-tower` de 632 para 556 e `tree-large` de 229 para 196, para caber no teto de `docs/estudio/02-arte.md`. Ficaram fora do pacote as 10 peças de equipamento de cerco (de 618 a 1598 triângulos, sem uso no combate abstrato do jogo) e os dois planos de chão, porque o terreno é procedural.

O estado de 02/12/2026 é este: o kit é a reserva escolhida e o mapa desenha a cidade em código, sem nenhum arquivo de modelo. A ponte entre os dois, que é o shader de paleta e a troca por arquétipo, está na seção 4.3 de `docs/estudio/26-contrato-fase-13.md`. O crédito fica aqui desde já porque a licença CC0 não pede atribuição e a lista é obrigatória de qualquer forma, e porque o arquivo está no repositório.

A regra para os próximos assets:

- Só entra asset com licença **CC0** (domínio público) ou comprado com direito de uso comercial.
- Nada de CC-BY, nada de "free for personal use", nada de asset sem licença escrita.
- Cada asset entra nesta tabela com autor, origem, licença e link.
- Asset CC0 preserva a opção de abrir o código no futuro, porque a licença não muda com o tempo.

Banco de onde saiu a primeira leva: Kenney, KayKit, Quaternius e Poly Pizza, todos com pack CC0. O KayKit Medieval Builder Pack foi baixado e medido, e ficou de fora porque o edifício dele tem de 4.032 a 11.760 triângulos, até vinte vezes o teto de 600 do estúdio. O Quaternius não distribui o pacote de construção medieval em glTF, só em FBX, OBJ e Blend, e o Poly Pizza é acervo de modelo avulso, não kit de construção.

## Ferramentas de desenvolvimento

Ferramenta de build não entra no executável do jogo, mas entra nesta lista: a licença dela obriga o aviso de copyright, e o repositório guarda o texto da licença ao lado dos fontes.

| Ferramenta | Versão | Licença | Uso |
|---|---|---|---|
| forma | `forma-3d` 0.4.1 | MIT, Copyright (c) 2026 wrong-nebula | Modelagem por código. As peças de unidade e de cenário são escritas em texto próprio, `ferramentas/forma/*.forma`, e o `npx forma-3d` gera o `.glb` de `assets/modelos/`. O jogo nunca chama a ferramenta: ele lê o `.glb` já gerado, e o executável não leva nem o Node nem o formato `.forma`. Fonte em https://github.com/wrong-nebula/forma, pacote em https://www.npmjs.com/package/forma-3d, licença copiada em `ferramentas/forma/LICENSE-forma.txt` |

A regra é a mesma dos assets: ferramenta de build só entra com licença que permita uso comercial, com o texto da licença junto e linha nesta tabela. O forma é MIT, o que exige manter o aviso de copyright, feito por este parágrafo e pelo arquivo copiado.

## Fonte tipográfica

O jogo usa **somente a fonte padrão do tema do Godot**, que vem embutida no próprio motor (a Open Sans na distribuição oficial do 4.7.2, licença Apache 2.0, já coberta pelo pacote do motor). Nenhum arquivo `.ttf` ou `.otf` de terceiro está no repositório, então não há linha de crédito separada a manter.

Se uma fonte própria entrar depois, a regra é a mesma dos assets: só com licença que permita uso comercial em jogo (OFL ou SIL), com arquivo de licença junto e linha nesta tabela.

## Registro de mudança

| Data | Item | Licença | Autor |
|---|---|---|---|
| 29/11/2026 | Godot 4.7.2 | MIT | Godot Engine contributors |
| 02/12/2026 | Fonte padrão do tema do Godot, sem arquivo de fonte no repositório | Apache 2.0, dentro do pacote do motor | Godot Engine contributors |
| 02/12/2026 | Kenney Castle Kit 2.0, 64 peças de construção, as texturas de paleta e o arquivo de licença original | CC0 1.0 | Kenney |
| 02/12/2026 | forma 0.4.1, npm `forma-3d` | MIT | wrong-nebula |
