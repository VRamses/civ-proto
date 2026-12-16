# 105. A release 1.3.0: cartão único, save 7 e desgaste de guerra

**Data:** 15/12/2026, à noite.
**Pedido do dono:** "Pode rodar a build e liberar a release", depois da release 1.2.0 e da rodada
descrita na [nota 104](104-o-que-faltava-depois-da-1-2-0.md).
**O que este documento cobre:** a publicação da 1.3.0, o conteúdo que já estava no `main`, a build, o
manifesto, o zip, a poda do servidor, as provas e o que fica pendente. "Não atualize o meu jogo"
foi lido como "não abra o jogo do dono nem mexa nos saves": o agente não abriu o jogo, mas a
publicação substituiu o `build/CivProto.exe`, que é o alvo do atalho do dono. A suposição de que a
instalação do dono seguia na 1.1.0 estava errada; a correção está na
[nota 107](107-a-release-da-versao-1-3-1.md).

## O que foi publicado

| o quê | número |
|---|---|
| versão | `1.3.0` no `project.godot`, no manifesto e no rótulo de atualizações |
| executável | `build/CivProto.exe`, 118.249.080 bytes, exportado depois dos portões |
| zip | `build/CivProto-1.3.0.zip`, 46.291.019 bytes |
| sha256 do zip | `E5A374FA4602E5D70827FEB0FE639D59A5BAFCA3CBA9AA5DC45F03C729DAE388` |
| sha256 do executável | `3CC708E88F796C964EB232B3001BB78F398A4712F831DA72B607ABDF6C9564F5` |
| manifesto | `https://servidor.tail056d02.ts.net/versao.json`, 345 bytes, sha256 `3044494337C3EC1EA092214B999C06FC2397B871DF74FCF133F243D971BA1891` |
| download | `https://servidor.tail056d02.ts.net/CivProto-1.3.0.zip` |
| commit da build | `419a560`, que já contém `a1c7283` (versão 1.3.0 e guia) e a correção da poda |
| servidor | `CivProto-1.3.0.zip` e `CivProto-1.2.0.zip`; a `1.1.0` foi removida |
| notas do manifesto | "Cartão único de 360 px com prévia de combate, save versão 7, desgaste de guerra e preço da paz, trava de tratado corrigida. Guia do jogador atualizado no repositório. A 1.3.0 lê saves anteriores; a 1.2.0 não abre save da 1.3.0." |

O conteúdo da release é o que já estava no `main` depois da 1.2.0: o cartão único de 360 px com a
prévia de combate, o save versão 7, o desgaste de guerra com preço da paz, a correção da trava de
tratado e a poda do `distribuir.ps1` com o guia novo. A 1.3.0 é a primeira release que entrega esses
itens; o zip da 1.2.0 continua sendo o anterior, sem eles.

A compatibilidade de save é a mesma da nota 104: a 1.3.0 lê os saves das versões anteriores, mas a
1.2.0 não abre um save gravado na 1.3.0. As notas do manifesto avisam isso, e o guia explica como
guardar uma cópia de `partida.json` antes de voltar de versão.

## Como foi publicado

O caminho foi o de sempre, `ferramentas/distribuir.ps1`: o `project.godot` já tinha `1.3.0` e
`config/build` em `2026.12.15`, o script confirmou "ja estava em 1.3.0", exportou com o `exportar.cmd`,
zipou, escreveu o manifesto, subiu os dois arquivos, podou os zips antigos e conferiu o manifesto e o
zip pela URL pública. O aviso do Godot sobre `res://build/base3` continua no log e é inofensivo, como
na 1.2.0.

A primeira execução revelou que a poda não estava apagando nada. O script listava os zips com
`ls -1t '/srv/civproto'/CivProto-*.zip`; como o padrão vai com caminho absoluto, o `ls` devolve
`/srv/civproto/CivProto-1.3.0.zip`, e não só o nome. O filtro comparava a linha inteira com
`^CivProto-\d+\.\d+\.\d+\.zip$`, então a lista ficava vazia em silêncio; a segunda listagem, usada para
conferir a remoção, também ficava vazia e não acusava a falha. O `tools/teste_distribuir.ps1` só
alimentava a função com nomes puros e por isso passava.

A correção foi reduzir o caminho ao nome do arquivo nas duas listagens, antes do filtro. O teste ganhou
um caso com caminho completo, CRLF e conferência pela segunda listagem, e passou de 12 para 15 provas.
Com o commit `419a560`, a segunda execução do mesmo comando refez a build, o zip, o upload, a poda e a
conferência: removeu `CivProto-1.1.0.zip`, deixou `CivProto-1.2.0.zip` e `CivProto-1.3.0.zip` e
respondeu 200 no manifesto e no zip. A 1.3.0 ficou no ar entre as duas execuções; todos os números
deste documento são da segunda.

## Prova da release

- **Portões.** Em 15/12/2026, às 17:26, sobre a árvore de código de `a1c7283`, com APPDATA isolado em
  `build/appdata_portoes`: 8 de 8 verdes, `RESULTADO: ok`. A bateria fechou 52 suítes, 15.872 provas e
  0 falhas; o autoteste de cena, 1.008 provas e 0 falhas; o estado, 200 turnos, 20 de 20 pontos iguais
  e 0 divergências; refs, 132 arquivos e 0 problemas; fontes, 45 de 45 `.glb` com fonte e 0 problemas;
  travessões, 409 arquivos, 0 ocorrências e 1 isento; silhuetas, 14 peças e 0 falhas; validação, 0
  avisos. Logs em `build/portoes_logs/` e espelho em `build/portoes.txt`.
- **Depois dos portões** mudaram apenas `ferramentas/distribuir.ps1` e `tools/teste_distribuir.ps1`
  (commit `419a560`) e a documentação. O teste da poda foi rodado de novo depois dessa mudança e
  fechou 15 provas, 0 falhas. Os 8 portões não foram repetidos para a alteração do script de
  publicação; o código do jogo é o mesmo da árvore dos portões.
- **Manifesto e download.** O manifesto público respondeu 200, `application/json`, com 345 bytes e
  versão `1.3.0`. A cabeça do zip respondeu 200, `application/zip`, com 46.291.019 bytes. O zip foi
  baixado de volta pelo endereço público e bateu com o local: mesmo tamanho e mesmo sha256. O log
  está em `build/prova_release_130.log`.
- **Conteúdo do zip.** Uma única entrada, `CivProto.exe`, com 118.249.080 bytes; o sha256 de dentro do
  zip é o mesmo do executável local. O zip de atualização continua só com o executável, como o da
  1.2.0; o guia e as licenças ficam no pacote de teste montado por `embalar.ps1` e no repositório.
- **Poda.** `CivProto-1.3.0.zip` e `CivProto-1.2.0.zip` responderam 200; `CivProto-1.1.0.zip`
  respondeu 404. A listagem do servidor depois da segunda publicação mostra os dois zips e o
  `versao.json`.
- **Autoteste no executável exportado.** `build/CivProto.exe --autotest --quit-after 2400`, com
  APPDATA isolado em `build/appdata_artefato_130`, fechou 1.008 provas, 0 falhas e `AUTOTEST OK`. O
  log registra duas falhas de gravação de PNG de conferência (`build/grao_com.png` e
  `build/grao_sem.png`), porque o executável exportado não grava em `build/`; nenhuma prova falhou.
  Log em `build/prova_artefato_130.log`.
- **Sonda do cliente.** Com a lógica real de `scripts/atualizacoes.gd`, contra o manifesto público,
  em APPDATA isolado: um cliente 1.1.0 e um cliente 1.2.0 viram estado disponível, leram `1.3.0`,
  mostraram "Baixar a versão 1.3.0" e "versão 1.3.0 disponível", guardaram o endereço do zip do
  manifesto e emitiram o pedido de download no clique, sem baixar nem gravar o zip. Um cliente 1.3.0
  ficou como atualizado, sem pedido de download. Foram 26 provas, 0 falhas. Log em
  `build/prova_cliente_130.log`; a sonda é `build/sonda_cliente_130.gd`.
- **Saves do dono.** Quando esta nota foi escrita, os sete arquivos de
  `%APPDATA%\Godot\app_userdata\Civ Proto` estavam com os mesmos hashes do backup anterior à rodada
  (7 de 7) e nenhum arquivo novo tinha aparecido na pasta. As sondas e o autoteste do artefato usaram
  APPDATA isolado; o agente não abriu o jogo do dono nem tocou nos saves. O que estava errado era a
  suposição de que o atalho abria uma instalação 1.1.0: ele aponta para `build\CivProto.exe`; ver
  [nota 107](107-a-release-da-versao-1-3-1.md).

## Guia, pacote e o que fica pendente

`docs/como-jogar.md` passou a 193 linhas e à versão 1.3.0. A seção "O pacote" agora diz que o zip
baixado pelo botão de atualizações traz só o `CivProto.exe`, enquanto o guia e as licenças ficam no
pacote de teste. A seção "Como atualizar" descreve o fluxo real: buscar atualizações, clicar no
botão, fechar o jogo, extrair o zip e substituir o exe; os saves em
`%APPDATA%\Godot\app_userdata\Civ Proto` não são apagados, e quem salvar na 1.3.0 deve guardar uma
cópia de `partida.json` antes de voltar à 1.2.0.

A `LEIA-ME` do pacote de teste montado por `embalar.ps1` é esse mesmo guia. O zip de atualização do
`distribuir.ps1` não leva guia nem licenças: é só o executável. Nenhum pacote de teste novo foi
montado nesta rodada; o guia novo está no repositório e entra no próximo pacote de teste montado por
`embalar.ps1`.

O que dependia do dono era testar a 1.3.0 pelo atalho do desktop; não havia uma instalação 1.1.0
separada para abrir. O cliente mostra a oferta e abre o download no navegador; ele não se substitui
sozinho, e a troca da pasta é manual. A 1.1.0 não está mais no servidor; quem já a tem pode
atualizar direto para a versão publicada.

**Correção posterior, em 15/12/2026.** Ao testar a 1.3.0, o dono encontrou dois defeitos: o bloco
de dificuldade do cartão de partida nova desenhado por cima das nove linhas de nação, e o mapa
antigo aparecendo por mais de um segundo ao clicar em Começar antes de a tela de carregamento
subir. Os dois foram corrigidos na árvore, com provas novas; o zip da 1.3.0 no servidor continua o
mesmo. O registro da correção está na [nota 106](106-dois-defeitos-da-1-3-0.md). Depois, com
autorização do dono, a 1.3.1 foi gerada e publicada com as duas correções; ver
[nota 107](107-a-release-da-versao-1-3-1.md).
