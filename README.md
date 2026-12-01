# Civ Proto

Protótipo de jogo 4X com grade hexagonal 3D e câmera de inclinação fixa, no estilo do Civ V.
Todo o código é próprio: o único componente externo é o motor Godot (MIT), usado como biblioteca.
Nada foi copiado do Unciv, do OpenCiv3 ou de qualquer outro projeto.

![Mapa hexagonal com unidades e cidade](capturas/shot3.png)

![Barra de recursos, pesquisa e avisos sobre o mapa](capturas/hud.png)

![Prévia de ataque sobre um inimigo ferido](capturas/combate.png)

Requer Godot 4.7 ou mais novo.

## Como abrir

- `jogar.cmd` abre o jogo direto.
- `editor.cmd` abre o editor do Godot no projeto.

Se o Godot estiver em outro lugar, troque o caminho dentro dos dois arquivos.

## Executável

`exportar.cmd` gera `build/CivProto.exe`, um arquivo único de cerca de 104 MB com o pacote de dados embutido: copia para qualquer pasta do Windows e abre com duplo clique, sem editor e sem instalar nada. O binário não é versionado.

Para exportar é preciso ter os templates de exportação do 4.7.2 em `%APPDATA%\Godot\export_templates\4.7.2.stable`. Sem eles o script avisa e para. O preset fica em `export_presets.cfg`, com recursos todos incluídos e capturas e documentação de fora.

## Controles

| Ação | Tecla |
|---|---|
| Mover a câmera | W A S D ou setas |
| Aproximar e afastar | roda do mouse (aproxima no ponto do cursor) |
| Selecionar unidade | clique esquerdo |
| Mover unidade | clique direito no destino |
| Atacar | clique esquerdo ou direito sobre o inimigo com a prévia válida |
| Fundar cidade | B, com uma unidade do jogador selecionada |
| Abrir o painel da cidade | C |
| Próximo turno | N ou o botão no canto |
| Novo mapa | R |
| Cancelar seleção | Esc |

## O que já funciona

- Mapa 34 por 24 hexágonos gerado por ruído, com seis tipos de terreno: água, planície, campo, floresta, colina e montanha.
- Relevo em 3D: cada hexágono é um prisma com altura própria, e montanha tem pico.
- Terreno com cel shading em três bandas: shader próprio em `shaders/terreno.gdshader`, com luz quantizada e sem gradiente suave.
- Câmera em perspectiva com inclinação fixa de 52 graus, pan e zoom no cursor, sem rotação (a rotação existe no código atrás de `allow_rotation`, desligada).
- Simulação separada da cena, em `scripts/sim/`: mesma semente gera o mesmo mapa e a mesma partida, e toda ação passa por comandos (`mover`, `fundar`, `pesquisar`, `produzir`, `turno`) que devolvem ok, motivo e eventos.
- Quatro unidades, seleção, caminho por busca em largura, animação de movimento e gasto de movimentos.
- Fundação de cidade, crescimento por comida, rendimento de ouro, ciência, cultura e produção por cidade.
- Fila de produção na cidade: um item por vez acumula a produção do turno e sai como unidade ou edifício quando o custo fecha.
- Pesquisa com as 30 tecnologias do contrato: pré-requisito, custo por era, conclusão automática e escolha da próxima.
- HUD com turno, ouro, ciência por turno, cultura, cidades, cartão de pesquisa com progresso, avisos de evento, cartão da unidade com o botão de fundar e painel da cidade com a fila de produção na tecla `C`.
- Combate: `scripts/sim/combate.gd` com a matemática pura do dano de ataque, da retaliação, da defesa, da vida e do tiro de cidade, tudo sem estado e sem arquivo.
- Barra de vida em 3D sobre cada unidade, desenhada com `SurfaceTool` e virada para a câmera, com a cor mudando por faixa de vida e o mesmo tamanho na tela em qualquer zoom.
- Prévia de ataque ao passar o mouse sobre um inimigo: dano no alvo, dano no atacante e se mata, com disco vermelho marcando o alvo; o clique confirma o ataque e a animação de golpe responde.
- Rival que joga sozinho, em `scripts/sim/ia_rival.gd`: a cada turno produz, funda cidade até o limite, marcha para o alvo, ataca quando a conta fecha e escolhe pesquisa, decidindo só pela visão que a partida monta, sem sorteio e sem relógio.
- Fim de partida: vitória por eliminação do rival, derrota por perda das cidades e limite de 300 turnos, com painel de fase, motivo e botão de nova partida.
- Captura de tela automática para conferência visual (`--shot=arquivo.png`, com `--cidade` e `--combate` para abrir os painéis) e teste da simulação sem abrir janela. No `build/CivProto.exe` o caminho relativo do `--shot` cai dentro de `build/`, então capture com caminho absoluto.

## Estrutura

| Arquivo | Papel |
|---|---|
| `main.tscn` | cena raiz, só um nó com o script |
| `scripts/main.gd` | ambiente, peças 3D, entrada e tradução de clique em comando |
| `scripts/hud.gd` | barra de recursos, cartão de pesquisa, avisos, cartão da unidade e painel da cidade |
| `scripts/hex_grid.gd` | matemática hexagonal, geração do terreno e malha |
| `shaders/terreno.gdshader` | rampa de luz em três bandas sobre a cor do vértice |
| `scripts/sim/mapa.gd` | mapa da simulação: terreno, altura, custo de movimento e vizinhos |
| `scripts/sim/jogo.gd` | estado da partida: jogadores, unidades, cidades, fila de produção, pesquisa, turnos |
| `scripts/sim/combate.gd` | matemática do combate: dano, retaliação, defesa, vida e tiro de cidade |
| `scripts/sim/ia_rival.gd` | decisão do rival para um turno, a partir da visão do estado |
| `scripts/camera_rig.gd` | câmera de inclinação fixa com pan e zoom |
| `data/schema/v1.json` | contrato dos dados de jogo, versão 1 |
| `data/sim/` | conteúdo: tecnologias, edifícios e unidades |
| `tools/validar.gd` | validador de dados, roda sem abrir janela |
| `tools/teste_sim.gd` | teste da simulação, roda sem abrir janela |
| `tools/teste_combate.gd` | teste da matemática do combate, roda sem abrir janela |
| `tools/teste_ia.gd` | teste da decisão do rival, roda sem abrir janela |
| `tools/teste_partida.gd` | teste de uma partida inteira de 60 turnos, roda sem abrir janela |
| `validar.cmd` | atalho do validador na raiz |
| `capturas/` | imagens de conferência |

## Verificação automática

```
godot --headless --path . --quit-after 30
godot --headless --path . --script tools/teste_combate.gd
godot --headless --path . --script tools/teste_sim.gd
godot --headless --path . --script tools/teste_ia.gd
godot --headless --path . --script tools/teste_partida.gd
godot --path . --autotest
godot --path . --bench --resolution 1600x900
validar.cmd
```

O primeiro comando pega erro de script. Os quatro seguintes rodam as baterias sem abrir janela: combate (63 provas), simulação (120), decisão do rival (99) e partida inteira (104), somando 386 provas. A partida inteira inclui o rival fundando cidade e produzindo em 60 turnos, quarenta turnos do rival sem nenhuma ordem recusada, e duas partidas com a mesma semente terminando com a mesma assinatura. O `--autotest` roda 20 provas de cena: confere que o raio do clique devolve a mesma casa que está desenhada nas 275 casas visíveis, move a unidade pela função que o botão direito chama, aciona as teclas N e B pelo mesmo `_unhandled_input` do jogo, e prova que o clique na cidade abre, fecha e reabre o painel e que escolher a produção põe o item na fila, além de fundar cidade, virar doze turnos e matar um inimigo pela cena. Termina com `AUTOTEST OK` e código de saída 0, ou `AUTOTEST FALHOU` e código 1 quando alguma prova cai. O `--bench` mede quadro por segundo da cena parada, um número por segundo. O `validar.cmd` confere o conteúdo de `data/sim/` contra o contrato e sai com código 1 quando alguma regra quebra.

## Documentos do estúdio

O plano de produção fica em `docs/estudio/`. É o contrato de trabalho das faixas paralelas.

| Documento | Conteúdo |
|---|---|
| [Visão do produto](docs/estudio/00-estudio.md) | Missão, pilares, referências e escopo fechado da versão 1 |
| [Equipe e execução](docs/estudio/01-equipe.md) | Papéis, agentes, faixas paralelas, contratos e uso do motor gratuito |
| [Arte](docs/estudio/02-arte.md) | Decisão sobre cel shading, paleta, orçamento de modelo e consistência |
| [UX e interface](docs/estudio/03-ux.md) | Princípios, referências, telas, padrões e acessibilidade |
| [Wireframes](docs/estudio/03-ux-wireframes.md) | Seis telas em ASCII, com hierarquia e decisão de layout |
| [Sistemas](docs/estudio/04-sistemas.md) | Inventário do Civ V, o que herda e o que corta, e o modelo de agendas |
| [Backlog](docs/estudio/05-backlog.md) | Tarefas por sprint, dono, dependência e critério de pronto |
| [Tom de voz](docs/estudio/06-tom-de-voz.md) | Regras de texto, vocabulário oficial e exemplos de antes e depois |
| [Testes](docs/estudio/07-testes.md) | Verificação automática, plano de usabilidade e escala de severidade |
| [Componentes](docs/estudio/08-componentes.md) | Os 12 componentes de interface, com tokens, medida e teclado |

## Licença

Proprietária, todos os direitos reservados. O repositório é privado e o código não é aberto.
O texto está em `LICENSE`, os componentes de terceiros e suas licenças em `CREDITOS.md`, e a decisão registrada em [decisões/001](docs/estudio/decisoes/001-licenca-e-plataforma.md).

## Próximos passos

1. Tiles trabalhados: textura procedural do terreno, altura por tile e props.
2. Território e tiles trabalhados da cidade, com a fronteira desenhada e o rendimento vindo do tile.
3. Só depois disso: IA, combate e save.
