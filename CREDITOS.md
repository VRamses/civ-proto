# Créditos e licenças de terceiros

O jogo é proprietário, mas usa componentes de terceiros que mantêm a licença original. Este arquivo é a lista obrigatória. Todo item novo entra aqui no mesmo commit que o adiciona.

## Motor

| Componente | Versão | Licença | Uso |
|---|---|---|---|
| Godot Engine | 4.7.2 | MIT | Motor, usado como biblioteca. A licença MIT permite uso em software proprietário desde que o aviso de copyright seja mantido |

## Assets

| Asset | Versão | Autor | Origem | Licença | Uso no jogo |
|---|---|---|---|---|---|
| Nenhum. Toda a arte do jogo é autoral | | | | | As peças de unidade e de cenário saem de `ferramentas/forma/*.forma`, e as construções da cidade saem de `ferramentas/blender/construcoes.py`. O jogo não carrega arquivo de modelo de terceiro |

Em 04/12/2026 o dono do projeto recusou o kit CC0 da Kenney Castle Kit 2.0, que estava importado desde 02/12/2026: o pedido dele foi que as construções fossem novas e feitas aqui, não peças compradas. O kit saiu do repositório na mesma data, e o crédito dele saiu deste arquivo junto, porque crédito de coisa que não está no repositório é licença mentida.

O caminho da arte de construção passou a ser o mesmo das unidades: fonte versionada mais `.glb` gerado. A fonte é `ferramentas/blender/construcoes.py`, que roda no Blender sem interface e escreve um `.glb` por arquétipo em `assets/modelos/construcao/`. A cor continua sendo do jogo, aplicada por regra de vértice em `scripts/construcao.gd`: o `.glb` entrega só geometria, sem textura e sem material.

A regra para os próximos assets:

- Só entra asset com licença **CC0** (domínio público) ou comprado com direito de uso comercial.
- Nada de CC-BY, nada de "free for personal use", nada de asset sem licença escrita.
- Cada asset entra nesta tabela com autor, origem, licença e link.
- Asset CC0 preserva a opção de abrir o código no futuro, porque a licença não muda com o tempo.

Banco de onde saiu a primeira pesquisa, toda ela descartada: Kenney, KayKit, Quaternius e Poly Pizza, todos com pack CC0. O KayKit Medieval Builder Pack foi baixado e medido, e ficou de fora porque o edifício dele tem de 4.032 a 11.760 triângulos, até vinte vezes o teto de 600 do estúdio. O Quaternius não distribui o pacote de construção medieval em glTF, só em FBX, OBJ e Blend, e o Poly Pizza é acervo de modelo avulso, não kit de construção. O Kenney chegou a ser importado e foi recusado pelo dono em 04/12/2026, com o motivo escrito acima: kit comprado não serve, a construção tem que ser autoral.

## Referência de estudo (não entra no jogo)

Arquivo de terceiro que fica no repositório só como referência de trabalho também entra nesta lista, porque agora o repositório é público e ler o repositório é baixar o arquivo: quem olha precisa saber de quem é e sob qual licença.

| Referência | Versão | Autor | Origem | Licença | Uso |
|---|---|---|---|---|---|
| Human Base Meshes Bundle, `ferramentas/retratos/base/human-base-meshes-bundle-v1.4.1/` e o zip `human-base-meshes.zip` ao lado | 1.4.1 | Blender Studio e contribuições da comunidade | https://www.blender.org/download/demo-files/, seção Asset Bundles | CC0 1.0 | Malha base para a cabeça dos retratos do estúdio, usada por `ferramentas/retratos/preparar_cabeca.py`. O jogo não carrega o `.blend` nem distribui malha de terceiro: o que chega em `assets/retratos/` é PNG gerado aqui. O pacote não traz arquivo de licença dentro; o CC0 está na ficha de origem, e é esta |
| `ferramentas/retratos/base/fotos/getulio-vargas.jpg` | 960x1445 | foto enviada pelo dono do projeto | acervo do próprio dono | cedida pelo dono para uso do projeto | Referência de rosto para o retrato do líder `pai_dos_pobres` em `ferramentas/retratos/retrato_da_foto.py`. Não entra no jogo |
| `ferramentas/retratos/base/fotos/dom-pedro-ii.jpg` | foto histórica do século XIX | autor não registrado no repositório | não registrada no repositório | domínio público pela data | Referência de rosto para o retrato do líder `patrono_das_artes`. Não entra no jogo. A regra do estúdio, escrita em `docs/estudio/57-retrato-a-partir-de-foto.md`, é que só entra foto de domínio público ou enviada pelo dono; a origem desta não ficou anotada, e fica anotada aqui como pendência de registro, não como licença duvidosa |

## Ferramentas de desenvolvimento

Ferramenta de build não entra no executável do jogo, mas entra nesta lista: a licença dela obriga o aviso de copyright, e o repositório guarda o texto da licença ao lado dos fontes.

| Ferramenta | Versão | Licença | Uso |
|---|---|---|---|
| forma | `forma-3d` 0.4.1 | MIT, Copyright (c) 2026 wrong-nebula | Modelagem por código. As peças de unidade e de cenário são escritas em texto próprio, `ferramentas/forma/*.forma`, e o `npx forma-3d` gera o `.glb` de `assets/modelos/`. O jogo nunca chama a ferramenta: ele lê o `.glb` já gerado, e o executável não leva nem o Node nem o formato `.forma`. Fonte em https://github.com/wrong-nebula/forma, pacote em https://www.npmjs.com/package/forma-3d, licença copiada em `ferramentas/forma/LICENSE-forma.txt` |
| Blender | 5.3.0, compilado em 10/11/2026 | GPL-3.0-or-later, Blender Foundation | Modelagem das construções da cidade. Roda sem interface por `ferramentas/blender/construcoes.py`, que escreve um `.glb` por arquétipo em `assets/modelos/construcao/`. O jogo não distribui o Blender, não o chama e não liga a ele: só lê a geometria exportada, que é autoral e não carrega licença de terceiro. Origem https://www.blender.org, código em https://projects.blender.org/blender/blender |

A regra é a mesma dos assets: ferramenta de build só entra com licença que permita uso comercial, com o texto da licença junto e linha nesta tabela. O forma é MIT, o que exige manter o aviso de copyright, feito por este parágrafo e pelo arquivo copiado.

## Fonte tipográfica

O repositório guarda duas fontes próprias desde 02/12/2026, quando o commit `b68e4f0` trouxe os arquivos. As duas são **SIL Open Font License 1.1**, com o texto da licença copiado ao lado do arquivo, e esta seção corrige o que estava escrito antes: até 02/12/2026 não havia `.ttf` nenhum no repositório.

| Fonte | Versão | Autor | Origem | Licença | Uso no jogo |
|---|---|---|---|---|---|
| Inter, variável, `assets/ui/fontes/Inter-Variable.ttf`, 876.576 bytes | 4.001, nome interno `Version 4.001;git-66647c0bb` | The Inter Project Authors, Copyright 2016 | https://github.com/google/fonts/tree/main/ofl/inter, com a licença em `assets/ui/fontes/LICENCA-Inter.txt` | SIL OFL 1.1 | Fonte de interface escolhida para rótulo, botão e texto curto: sans-serif de eixo variável, peso 100 a 900 |
| Source Serif 4, variável, `assets/ui/fontes/SourceSerif4-Variable.ttf`, 1.209.508 bytes | 4.004, nome interno `Version 4.004;hotconv 1.0.116;makeotfexe 2.5.65601` | Adobe (Source Serif), Copyright 2014 a 2021 Adobe Systems Incorporated, com o nome reservado `Source` | https://github.com/google/fonts/tree/main/ofl/sourceserif4, com a licença em `assets/ui/fontes/LICENCA-SourceSerif4.txt` | SIL OFL 1.1 | Fonte de título e de texto longo: a serifa que separa o cabeçalho do corpo da interface |

O estado de 03/12/2026 é este: os dois arquivos estão versionados, e a interface ainda desenha com a **fonte padrão do tema do motor**, porque nenhum script carrega os dois `.ttf` e o `project.godot` não define tema próprio. Os dois também não têm arquivo `.import` versionado, diferente dos 76 `.import` de modelo e textura que o repositório guarda: quem for aplicar as fontes precisa abrir o projeto no editor uma vez e versionar os dois `.import` junto. A linha fica aqui desde já porque o arquivo está no repositório e a OFL 1.1 pede o aviso de copyright junto de cada cópia.

A OFL 1.1 permite embutir e redistribuir a fonte junto de um software, inclusive proprietário, desde que o aviso de copyright e o texto da licença acompanhem a cópia, o que é feito pelos dois `LICENCA-*.txt` da pasta `assets/ui/fontes/`. Nenhuma das duas foi modificada, então o nome reservado `Source` continua valendo.

A regra para a próxima fonte é a mesma dos assets: só com licença que permita uso comercial em jogo (OFL ou SIL), com arquivo de licença junto e linha nesta tabela.

## Registro de mudança

| Data | Item | Licença | Autor |
|---|---|---|---|
| 29/11/2026 | Godot 4.7.2 | MIT | Godot Engine contributors |
| 02/12/2026 | Fonte padrão do tema do Godot, sem arquivo de fonte no repositório (linha substituída em 03/12/2026) | Apache 2.0, dentro do pacote do motor | Godot Engine contributors |
| 03/12/2026 | Inter 4.001 e Source Serif 4 4.004, os dois `.ttf` variáveis e os arquivos de licença original | SIL OFL 1.1 | The Inter Project Authors e Adobe (Source Serif) |
| 02/12/2026 | Kenney Castle Kit 2.0, 64 peças de construção, as texturas de paleta e o arquivo de licença original. Saiu do repositório em 04/12/2026, por recusa do dono | CC0 1.0 | Kenney |
| 04/12/2026 | Blender 5.3.0, modelagem das construções em `ferramentas/blender/construcoes.py` | GPL-3.0-or-later | Blender Foundation |
| 02/12/2026 | forma 0.4.1, npm `forma-3d` | MIT | wrong-nebula |
| 13/12/2026 | Human Base Meshes Bundle 1.4.1, referência de estudo dos retratos | CC0 1.0 | Blender Studio e contribuições da comunidade |
| 13/12/2026 | Fotos de referência `dom-pedro-ii.jpg` e `getulio-vargas.jpg`, referência de estudo dos retratos | domínio público pela data e foto cedida pelo dono, respectivamente | autor da foto histórica não registrado; a segunda é do dono do projeto |
| 13/12/2026 | Repositório passou a público para leitura, sem licença de uso: o texto do `LICENSE` foi corrigido na mesma data, porque dizia que o repositório era privado | proprietário, todos os direitos reservados | Victor Ramsés |
