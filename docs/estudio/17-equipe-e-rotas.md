# Equipe de agentes e rotas

Documento de trabalho: quem faz o que, por qual rota, e como o trabalho de um agente entra no
repositorio. Escrito em 01/12/2026, depois da primeira leva de quatro agentes em paralelo.

## Regra de ouro

Um agente, um escopo de arquivo. Dois agentes nunca editam o mesmo arquivo ao mesmo tempo, e o
arquivo da cena (`scripts/main.gd`) so tem um dono por rodada. O lead guarda copia de seguranca
em `build/backup-*/` antes de liberar o arquivo, confere o diff inteiro e roda as baterias de
novo. Trabalho de agente que nao passa nas baterias volta como pendencia escrita, nao como
"quase pronto".

## Rotas

| Rota | Para que serve | O que nao vai para ela |
| --- | --- | --- |
| `auto` (subagente) | escrever codigo, provas, documento com citacao de arquivo e linha | texto solto de tela, que e mais barato gerar por lote |
| Rota Livre (proxy local, chamado de dentro de um script `codigo`) | gerar conteudo em lote: proposta de dados, microcopy, variacoes de texto | qualquer coisa que exija citar arquivo e linha: a rota inventa citacao |

As rotas gratuitas de subagente (`google/gemini-3.1-flash-lite`, `openrouter/...:free`) estavam
fora do ar nesta data: o filho falhava antes de fechar a primeira mensagem. A rota `fcc` da
Rota Livre nao entra como provedor de subagente sem reiniciar o Harness, porque a configuracao
do plugin e resolvida na montagem da sessao. Por isso a Rota Livre e chamada por script proprio,
fora da arvore de subagentes.

## Rodada de 01/12/2026

| Agente | Escopo | Entrega |
| --- | --- | --- |
| `engenheiro-entrada` | `scripts/main.gd`, `scripts/hud.gd` | 12 caminhos de entrada que respondiam calados, 19 provas de cena |
| `engenheiro-tecnologias2` | `scripts/sim/tecnologias.gd`, `tools/teste_tecnologias.gd` | helpers da arvore de tecnologia, 60 provas headless |
| `engenheiro-painel-tec` | `scripts/hud.gd`, `scripts/main.gd`, `docs/estudio/15-painel-tecnologia.md` | tela de escolha de tecnologia, provas de cena |
| `engenheiro-validador-conteudo` | `tools/validar_proposta.gd` | validador da proposta de conteudo novo |

A proposta de conteudo (`data/sim/propostas/conteudo-v1.json`) saiu da Rota Livre em duas
chamadas, com validador proprio conferindo contagem, ids, campos e referencia de tecnologia. O
jogo ainda nao carrega esse arquivo: ele e insumo para a fase de conteudo.

## Ritual de integracao

1. Antes de liberar arquivo compartilhado, copiar para `build/backup-<rodada>/` e registrar o
   SHA256.
2. Depois que o agente fecha, ler o diff inteiro, nao so o resumo dele.
3. Rodar `--check-only` em cada arquivo tocado, as sete baterias headless, o `validar.cmd` e o
   `--autotest`.
4. Corrigir no lugar o que o agente deixou torto, com prova nova quando a correcao for regra.
5. Atualizar a contagem de provas em `README.md`, `docs/estudio/05-backlog.md` e
   `docs/estudio/07-testes.md`, e so entao commitar e empurrar.

## O que nunca se delega

- Decidir regra de jogo ou mudar `scripts/sim/jogo.gd` sem o lead ler o diff.
- Commit, push, exportacao do executavel e `data/sim/` em uso.
- Afirmar que uma prova passa sem rodar o comando.
