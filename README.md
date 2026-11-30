# Civ Proto

Protótipo de jogo 4X com grade hexagonal 3D e câmera de inclinação fixa, no estilo do Civ V.
Todo o código é próprio: o único componente externo é o motor Godot (MIT), usado como biblioteca.
Nada foi copiado do Unciv, do OpenCiv3 ou de qualquer outro projeto.

![Mapa hexagonal com unidades e cidade](capturas/shot3.png)

![Barra de recursos, pesquisa e avisos sobre o mapa](capturas/hud.png)

Requer Godot 4.7 ou mais novo.

## Como abrir

- `jogar.cmd` abre o jogo direto.
- `editor.cmd` abre o editor do Godot no projeto.

Se o Godot estiver em outro lugar, troque o caminho dentro dos dois arquivos.

## Controles

| Ação | Tecla |
|---|---|
| Mover a câmera | W A S D ou setas |
| Aproximar e afastar | roda do mouse (aproxima no ponto do cursor) |
| Selecionar unidade | clique esquerdo |
| Mover unidade | clique direito no destino |
| Fundar cidade | B, com uma unidade do jogador selecionada |
| Próximo turno | N ou o botão no canto |
| Novo mapa | R |
| Cancelar seleção | Esc |

## O que já funciona

- Mapa 34 por 24 hexágonos gerado por ruído, com seis tipos de terreno: água, planície, campo, floresta, colina e montanha.
- Relevo em 3D: cada hexágono é um prisma com altura própria, e montanha tem pico.
- Terreno com cel shading em três bandas: shader próprio em `shaders/terreno.gdshader`, com luz quantizada e sem gradiente suave.
- Câmera em perspectiva com inclinação fixa de 52 graus, pan e zoom no cursor, sem rotação (a rotação existe no código atrás de `allow_rotation`, desligada).
- Simulação separada da cena, em `scripts/sim/`: mesma semente gera o mesmo mapa e a mesma partida, e toda ação passa por comandos (`mover`, `fundar`, `pesquisar`, `turno`) que devolvem ok, motivo e eventos.
- Quatro unidades, seleção, caminho por busca em largura, animação de movimento e gasto de movimentos.
- Fundação de cidade, crescimento por comida, rendimento de ouro, ciência, cultura e produção por cidade.
- Pesquisa com as 30 tecnologias do contrato: pré-requisito, custo por era, conclusão automática e escolha da próxima.
- HUD com turno, ouro, ciência por turno, cultura, cidades, cartão de pesquisa com progresso, avisos de evento e cartão da unidade com o botão de fundar.
- Captura de tela automática para conferência visual e teste da simulação sem abrir janela.

## Estrutura

| Arquivo | Papel |
|---|---|
| `main.tscn` | cena raiz, só um nó com o script |
| `scripts/main.gd` | ambiente, peças 3D, entrada e tradução de clique em comando |
| `scripts/hud.gd` | barra de recursos, cartão de pesquisa, avisos e cartão da unidade |
| `scripts/hex_grid.gd` | matemática hexagonal, geração do terreno e malha |
| `shaders/terreno.gdshader` | rampa de luz em três bandas sobre a cor do vértice |
| `scripts/sim/mapa.gd` | mapa da simulação: terreno, altura, custo de movimento e vizinhos |
| `scripts/sim/jogo.gd` | estado da partida: jogadores, unidades, cidades, pesquisa, turnos |
| `scripts/camera_rig.gd` | câmera de inclinação fixa com pan e zoom |
| `data/schema/v1.json` | contrato dos dados de jogo, versão 1 |
| `data/sim/` | conteúdo: tecnologias, edifícios e unidades |
| `tools/validar.gd` | validador de dados, roda sem abrir janela |
| `tools/teste_sim.gd` | teste da simulação, roda sem abrir janela |
| `validar.cmd` | atalho do validador na raiz |
| `capturas/` | imagens de conferência |

## Verificação automática

```
godot --headless --path . --quit-after 30
godot --headless --path . --script tools/teste_sim.gd
godot --path . --autotest
godot --path . --bench --resolution 1600x900
validar.cmd
```

O primeiro comando pega erro de script. O segundo roda 69 provas da simulação e termina com `TESTE DA SIMULAÇÃO OK`. O terceiro move uma unidade, funda cidade, vira doze turnos e imprime o estado, terminando com `AUTOTEST OK`. O quarto mede quadro por segundo da cena parada, um número por segundo. O quinto confere o conteúdo de `data/sim/` contra o contrato e sai com código 1 quando alguma regra quebra.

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

1. Fronteira de território desenhada no mapa e trabalho de casa mudando o rendimento da cidade.
2. Painel de cidade com fila de produção, para gastar a produção que a simulação já calcula.
3. Shader de terreno em três bandas e o primeiro kit CC0 de construção, dentro do teto de triângulo.
4. Névoa de guerra, rival com comportamento de expansão e combate.
