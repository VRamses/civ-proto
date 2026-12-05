# Quadro de escopos do lote de pendências (04/12/2026)

Um dono por arquivo. Nenhum subagente roda Godot, git ou captura: o lead é o único que executa
`--headless`, `tools/capturar.ps1`, exportação e as capturas do exe. Arquivo fora do escopo do dono
não se toca, nem para "arrumar rapidinho".

| tarefa | dono | pode escrever | não pode escrever | entrega |
|---|---|---|---|---|
| Construções do Blender ligadas no lugar das malhas procedurais | `obras` | `scripts/construcao.gd`, `scripts/construcao_modelos.gd` (novo) | todo o resto | tabela arquétipo → arquivo → triângulos antes e depois |
| Suíte das unidades exclusivas | `provas` | `tools/teste_exclusivas.gd` (novo), `rodar_testes.cmd` | todo o resto, inclusive `scripts/sim/jogo.gd` | suíte registrada com prova por unidade |
| Documentação sem referência morta | `papeis` | `docs/**`, `ferramentas/forma/LEIA.md` | código e testes | tabela arquivo:linha antes → depois |
| Código morto e caminho relativo | `limpeza` | `scripts/ui/marca.gd`, `tools/vitrine_identidade.gd` | todo o resto | grep provando que o que saiu não tinha uso |
| Pesquisa em fluxograma | `fluxo` | `scripts/ui/fluxo_pesquisa.gd` (novo), `scripts/hud.gd` | todo o resto | desenho do grafo com era em coluna e aresta por pré-requisito |

| Tela de partida nova com dois líderes por povo | `lead` | `scripts/ui/escolha_de_partida.gd`, `tools/teste_escolha.gd` (novo), `rodar_testes.cmd`, `data/sim/lideres.json` | `scripts/sim/jogo.gd`, `scripts/hud.gd` | suíte nova de 180 provas, tela julgada na captura de `build/capturas/partida-nova.png` |
## Depois dos cinco

Sequencial, no lead, porque Godot é um processo por árvore: bateria completa, conserto das suítes que
dependem de texto ou contagem mudada, exportação para `build\CivProto.exe` e capturas de conferência.
Ficam com o lead, nesta ordem: purga de "rival" nos comentários de `hud.gd`, `jogo.gd` e `main.gd`;
som (áudio gerado em código, sem arquivo de terceiro); promoção dos checkouts irmãos
`CivProto-malha`, `CivProto-civ`, `CivProto-hud` e `CivProto-sim`.
