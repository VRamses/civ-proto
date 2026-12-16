# 107. A release 1.3.1: as duas correções publicadas e o atalho do dono

**Data:** 15/12/2026, à noite.
**Pedido do dono:** publicar a 1.3.1 com as correções dos dois defeitos da 1.3.0. A opção escolhida
dizia: "Gero o exe, envio zip e manifesto, podo a 1.2.0 e verifico. O atalho passa a abrir a 1.3.1 e
seu amigo consegue atualizar." O limite anterior, "Eu irei testar como funciona o fluxo de atualização
eu mesmo", continuou valendo: o agente publicou e verificou por fora; o dono abriu o jogo e testou.
**O que este documento cobre:** a publicação da 1.3.1, o que mudou desde a 1.3.0, a verificação do
manifesto, do zip e do executável, a prova do cliente, o atalho do dono e a correção da suposição de
que a instalação dele estava na 1.1.0.

## 1. O que foi publicado

| o quê | número |
|---|---|
| versão | `1.3.1` no `project.godot`, no manifesto e no título |
| executável | `build/CivProto.exe`, 118.249.704 bytes, exportado da árvore com as correções |
| zip | `build/CivProto-1.3.1.zip`, 46.293.710 bytes |
| sha256 do executável | `DD8CEA4D82ABF5F5BD017DBD33D94DD6DCCD94B596D0E53633C4E1910E723EC3` |
| sha256 do zip | `3AADEFD55D4432EFE9FB295D278577A4A6C8A06EA6D4C9B1C6107743405E7D42` |
| manifesto | `https://servidor.tail056d02.ts.net/versao.json`, 305 bytes, sha256 `B2DBC17D3F84BFD92F1FEF71EDB7107E8B41799E9C5E6CA7F275F7B9CFB8B04C` |
| download | `https://servidor.tail056d02.ts.net/CivProto-1.3.1.zip` |

O zip tem uma entrada só, `CivProto.exe`, com o mesmo sha256 do `build/CivProto.exe`. O manifesto
traz a nota:

> Corrige o cartão de Partida nova e a entrada do Começar: a cortina agora aparece opaca e o mapa
> antigo não pisca mais. A 1.3.1 lê saves da 1.3.0 e anteriores; a 1.2.0 não abre save da 1.3.1.

O executável foi gravado às 21:41:48, e o zip e o manifesto às 21:41:56. O zip da 1.3.1 responde 200
com 46.293.710 bytes. A poda manteve os dois últimos zips: a 1.3.0 continua no ar e a 1.3.1 entrou;
a 1.1.0 e a 1.2.0 respondem 404.

## 2. O que mudou desde a 1.3.0

O diff de jogo entre a 1.3.0 publicada (commit `5cf3f70`) e a 1.3.1 (`861661f`) toca três arquivos de
jogo: `scripts/ui/escolha_de_partida.gd`, `scripts/ui/carregamento.gd` e o caminho de `Começar` em
`scripts/main.gd`; os testes `tools/teste_escolha.gd` e `tools/prova_musica_jogo.gd`; o guia; e a
versão. Nenhum arquivo de save, simulação, IA, diplomacia ou balanceamento foi alterado.

As duas correções estão descritas, com as medidas antes e depois, na
[nota 106](106-dois-defeitos-da-1-3-0.md). O cartão de Partida nova passou de 880 x 620 para
880 x 760, com o bloco de dificuldade abaixo das nove nações e o rodapé 136 px mais baixo; a cortina
do Começar nasce opaca e o reset deixou de ser feito duas vezes. O formato de save não mudou: as
duas versões usam a v7, a 1.3.1 continua aceitando a v6 e a v7, e a 1.2.0 não abre a v7.

## 3. Provas antes de publicar

- **Os oito portões.** A bateria inteira rodou na árvore da 1.3.1 e fechou com `RESULTADO: ok` em
  `build/portoes_131.txt`: 15.896 provas de suíte e 0 falhas, autoteste de cena com 1.008 provas e 0
  falhas, estado com 200 turnos, 20 de 20 pontos iguais e 0 divergentes, referências, fontes,
  travessões, silhuetas e dados sem apontamento. As provas de save incluem a leitura da v6 e o
  envelope da v7. Os logs estão em `build/portoes_logs_131/`.
- **Autoteste no executável exportado.** `build/CivProto.exe --autotest --quit-after 2400`, com
  APPDATA isolado em `build/appdata_artefato_131`, fechou 1.008 provas, 0 falhas, código 0 e
  `AUTOTEST OK`. O stderr registra duas falhas de gravação de PNG de conferência
  (`build/grao_com.png` e `build/grao_sem.png`), porque o executável exportado não grava em `build/`;
  nenhuma prova falhou. Log em `build/prova_artefato_131.log`.
- **Capturas do executável.** O título em 1600 x 900 mostra `versão 1.3.1`
  (`build/capturas_131/titulo_131_artefato.png`), e o cartão de Partida nova mostra as nove nações,
  a dificuldade abaixo delas e o rodapé sem sobreposição
  (`build/capturas_131/partida_nova_131_artefato.png`). As duas saíram do executável exportado, em
  21:48, com APPDATA isolado.
- **Sonda do cliente.** Com a lógica real de `scripts/atualizacoes.gd`, contra o manifesto público,
  em APPDATA isolado: um cliente 1.1.0, um 1.2.0 e um 1.3.0 viram estado disponível, leram `1.3.1`,
  mostraram "Baixar a versão 1.3.1" e "versão 1.3.1 disponível", guardaram o endereço do zip e
  emitiram o pedido de download no clique, sem baixar nem gravar o zip. Um cliente 1.3.1 ficou como
  atualizado, sem pedido de download. Foram **36 provas, 0 falhas**. Log em
  `build/prova_cliente_131.log`; a sonda é `build/sonda_cliente_131.gd`.

## 4. A verificação da release

`build/verificar_release_131.ps1` rodou depois da publicação, com o dono já jogando, e terminou com
0 falhas e `VERIFICACAO DA RELEASE 1.3.1: OK`; o log está em `build/prova_release_131.log`. O que ele
conferiu:

- O manifesto local e o público, baixado do servidor, têm os mesmos 305 bytes, o mesmo sha256 e a
  mesma nota; o público anuncia `1.3.1`, aponta para o zip da 1.3.1 e responde 200.
- O zip local e o baixado do servidor têm os mesmos 46.293.710 bytes e o mesmo sha256; o zip tem uma
  entrada, e o `CivProto.exe` de dentro dele tem o mesmo sha256 do `build/CivProto.exe`.
- O zip da 1.3.1 responde 200; o da 1.3.0 continua com 46.291.019 bytes; a 1.1.0 e a 1.2.0 respondem
  404.
- O atalho do desktop aponta para `build\CivProto.exe`, e o sha256 desse arquivo é o do executável
  publicado da 1.3.1.
- Os sete arquivos de save do dono continuam os mesmos nomes e a pasta não ganhou arquivo novo.

A comparação dos saves foi **5 de 7**, não 7 de 7: o dono estava jogando a 1.3.1 desde as 21:42:07, e
o par `autosave.json` e `autosave.json.bak` foi rotacionado durante o teste (último registro às
21:49:50). Os cinco arquivos fora do autosave (`config.cfg`, `partida.json`, `partida.json.bak`,
`partida.json.dono` e `partida.json.bak.dono`) estavam byte a byte iguais ao backup de antes da
release; os cinco arquivos fixos são 5 de 5 iguais. Nenhuma ferramenta desta rodada abriu o jogo com
o APPDATA do dono; o autoteste e as capturas usaram APPDATA isolado.

## 5. O atalho do dono e a correção da 1.1.0

As notas 105 e 106 diziam que a instalação do dono seguia na 1.1.0. Isso estava errado. O atalho
`CivProto.lnk` do desktop aponta para `build\CivProto.exe`, o mesmo arquivo que `exportar.cmd` gera e
que `distribuir.ps1` substitui a cada build. Não havia uma instalação 1.1.0 separada: quando a 1.3.0
foi publicada, o atalho já passou a abrir a 1.3.0. As duas notas foram corrigidas.

O agente não abriu o jogo do dono, não tocou nos saves e não matou o processo do dono em nenhuma das
duas releases. Isso não impedia que a publicação substituísse o executável no caminho do atalho, e foi
o que aconteceu. A autorização da 1.3.1 já dizia, na opção escolhida, que o atalho passaria a abrir a
1.3.1.

A prova de que o dono está na 1.3.1: o processo dele começou às 21:42:07, 11 segundos depois de o
manifesto ser gravado; o caminho do processo é `build\CivProto.exe`; o sha256 do alvo do atalho é o do
executável publicado; e a captura do título do mesmo executável mostra `versão 1.3.1`. O agente não
iniciou esse processo: o jogo do dono já estava aberto quando o restante da verificação rodou.

## 6. A atualização do amigo

O manifesto público aponta para a 1.3.1. A sonda mostra que um cliente 1.1.0, 1.2.0 ou 1.3.0 vê a
oferta "Baixar a versão 1.3.1" e que um cliente 1.3.1 fica como atualizado. Os zips 1.1.0 e 1.2.0 não
estão mais no servidor; o botão de buscar atualizações lê o manifesto atual, e o download do zip
publicado é o caminho que funciona.

O que não foi testado por inteiro nesta rodada: o download pelo navegador e a troca manual do exe na
máquina do amigo. A sonda exercita a lógica do cliente e o clique no botão, sem baixar nem gravar o
zip; o fluxo real na máquina do dono é o que ele está testando. O manifesto e o zip públicos foram
baixados e conferidos byte a byte, mas isso não substitui o teste do amigo.

## 7. O minimapa à esquerda

Durante o teste da 1.3.1, o dono perguntou por que o minimapa estava à esquerda. A posição não é
mudança da 1.3.1: em 15/12/2026, na rodada que virou 1.3.0, o minimapa, o botão de turno e o painel do
progresso passaram do canto inferior direito para a coluna esquerda, para liberar o canto inferior
direito ao cartão único de 360 px, que cresce para cima com a prévia de combate. A 1.3.1 não tocou
nessa geometria.

O canto inferior direito fica vazio enquanto nenhuma unidade está selecionada; com uma unidade
selecionada, o cartão aparece ali. O registro da decisão e das medidas está em
[nota 96](96-a-hud-depois-do-rework.md), [nota 104](104-o-que-faltava-depois-da-1-2-0.md),
[nota 103](103-a-release-da-versao-1-2-0.md) e [nota 36](36-interface-estado.md). Se o dono quiser o
minimapa de volta à direita, é uma mudança de HUD separada, que precisa decidir onde fica o cartão; não
é uma correção da 1.3.1.

## 8. O que fica aberto

- O dono está testando a 1.3.1 e a atualização pelo botão; o resultado do teste é dele.
- A posição do minimapa é uma decisão de layout a confirmar: manter a coluna esquerda, como está
  desde a 1.3.0, ou mudar o par minimapa e cartão. Nada foi mudado nesta rodada.
- Não foi montado pacote de teste novo; o zip de atualização é só o executável, e o guia e as licenças
  continuam no pacote de teste.
