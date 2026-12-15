# Salvar e carregar

Documento de integração da tarefa E5.2 do backlog. A camada de arquivo mora em `scripts/sim/salvar.gd` e
não conhece `jogo.gd`, nem cena, nem botão: recebe dicionário, devolve dicionário. Quem chama é a cena,
que é do lead.

> **Atualização de 15/12/2026.** Este documento é o retrato da entrega E5.2 e ficou congelado na
> versão 4 de formato. O formato atual é a versão 7: a 5 trouxe as melhorias de terreno, a 6 o
> progresso de pesquisa por nó e a 7 o motivo da cidade travada e o conjunto de recursos da missão
> de cidade-estado. Onde o texto diz "hoje 4", vale a versão atual; o desenho do envelope, as
> funções públicas, a leitura de pasta e os limites continuam os mesmos. As mudanças de 5 a 7 estão
> em [58](58-eureka-e-desconto.md), [62](62-partida-automatica.md) e
> [104](104-o-que-faltava-depois-da-1-2-0.md). As contagens de prova desta página são as da E5.2;
> `tools/teste_salvar.gd` tem 504 provas hoje.

A fase 5 subiu o formato para a **versão 2** (território por cidade) e a leitura passou a aceitar a
versão 1, convertendo o que faltava em vez de recusar. A fase 15 subiu para a **versão 3**, que leva
ao disco a memória da névoa de guerra na chave `explorado`; as versões 1 e 2 continuam aceitas, e o
resto do desenho não mudou. A rodada 20 subiu para a **versão 4**, que leva a **rota** de cada unidade,
as casas que faltam andar da ordem de movimento agendada; as versões 1, 2 e 3 continuam aceitas e a
unidade de arquivo antigo volta parada. Na mesma rodada o módulo ganhou duas funções de leitura de
pasta, `listar` e `apagar`, para a tela de carregar (T13) funcionar sem abrir partida.

Regra de ouro: **o módulo não guarda estado.** As funções públicas são estáticas, não abrem nada
sozinhas e nunca deixam exceção subir. Falha vira `{"ok": false, "motivo": "..."}`, com motivo curto
em português.

## 1. O envelope

O arquivo gravado é um objeto JSON com três chaves, indentado com tabulação e sem BOM:

```
{
	"versao": 4,
	"gravado_em": "2026-12-01T20:49:53Z",
	"estado": {
		"semente": 20261201,
		"turno": 12,
		"unidades": [ ... ],
		"cidades": [ ... ],
		"explorado": [ {"x": 15, "y": 11}, {"x": 16, "y": 11} ]
	}
}
```

| Chave | Tipo | O que é |
|---|---|---|
| `versao` | int | versão do formato, hoje 4, igual ao que `versao()` devolve |
| `gravado_em` | String | hora UTC em ISO 8601, com o `Z` no fim, escrita por `montar` |
| `estado` | Dictionary | cópia profunda do estado da partida no momento de `montar` |

`montar` não altera o dicionário recebido e guarda uma cópia, então mexer no envelope depois não muda o
estado original. Chave extra no envelope é ignorada na leitura, o que permite acrescentar campo novo sem
subir a versão. Campo que muda de significado sobe a versão.

A leitura aceita da versão 1 até a atual, e o que é mais antigo passa por `migrar` antes de chegar ao
chamador. Versão acima da atual continua recusada, com o motivo dizendo o número encontrado e o esperado,
por exemplo `versao 4, esperada entre 1 e 4`. `ler` devolve também `versao_origem`, para a cena
saber se precisou migrar e poder avisar o jogador.

## 2. O estado

O estado é o retrato da partida. Hoje o candidato natural é `retrato()` de `jogo.gd`, que devolve
`semente`, `turno`, `jogadores`, `unidades`, `cidades`, `pesquisa`, `eventos`, `lider`, `relacao` e
`explorado` (não existe `to_dict` no projeto). `conferir` exige só o mínimo para abrir partida:

| Chave | Exigência |
|---|---|
| `turno` | inteiro (aceita float de valor inteiro vindo do JSON) |
| `unidades` | Array; cada item com `id` numérico e `tile` com dois números |
| `cidades` | Array; a partir da v2 cada cidade tem `tiles`, `raio` e `cultura_gasta` conferidos |

As três chaves de território, quando presentes, são conferidas: `tiles` é lista de casas (aceita
`Vector2i`, `[x, y]` e `{"x", "y"}`), `raio` é inteiro maior ou igual a 1 e `cultura_gasta` é inteiro
maior ou igual a 0. Cidade da versão 1, sem as três chaves, continua aceita: a migração completa o que
falta e `tiles` é reconstruído por quem carrega, a partir do centro, com `tiles_validos(mapa, centro, 1)`,
porque a v1 não guardava fronteira e inventar território grande demais destravaria renda que o jogador não
conquistou.

`tile` aceita `{"x": 8, "y": 5}`, `Vector2i` e `[8, 5]`. Como o JSON não carrega `Vector2i`, o estado que
vai para o disco precisa de `tile` como `{"x", "y"}`: `gravar` devolve `ok=false` quando o envelope tem
tipo que não vira JSON, em vez de gravar arquivo torto. Antes de gravar, quem chama converte o retrato.

Detalhe do JSON: número inteiro volta como float na leitura, `12` vira `12.0`. Por isso `conferir` aceita
float com parte fracionária zero. Sem essa tolerância, todo estado lido do disco seria recusado.

### A memória do mapa: a chave `explorado`

A versão 3 acrescenta ao estado a chave `explorado`, a memória da névoa: a lista das casas que o
jogador já viu. O formato é

- tipo: `Array`, ausente em arquivo v1 e v2;
- item: objeto `{"x": int, "y": int}`, do mesmo jeito que `tile` de unidade e de cidade, porque o
  JSON não carrega `Vector2i`;
- ordem: `y` crescente e, dentro da linha, `x` crescente, igual a `tiles_explorados()` em `jogo.gd`,
  para o arquivo não depender da ordem em que o dicionário foi montado.

Só o explorado vai para o disco. O visível de agora não vai, porque é consequência da posição das
peças e sai de graça quando o retrato volta pelo `_recalcular_visao()`. `retrato_para_arquivo()`
converte cada casa para `{"x", "y"}`, e quem lê desfaz com `_dict_para_tile` antes de recalcular.

`conferir` trata a ausência da chave como formato antigo, não como erro. Quando ela existe, precisa
ser `Array` e cada item precisa ter dois números; os motivos são `explorado nao e lista` e
`casa 3 do explorado nao tem dois numeros`, no mesmo estilo das outras mensagens.

Migração e leitura andam juntas:

- **v3 para v3**: `migrar` devolve cópia profunda e não muda nada.
- **v2 para v3**: a v2 já tem território, então `migrar` também só copia; `explorado` não é
  inventado e o arquivo carrega com a névoa que a visão do momento cobre.
- **v1 para v3**: a migração completa `raio` e `cultura_gasta` como desde a fase 5 e também não
  inventa memória; o `explorado` nasce do que a visão do momento cobre.

Em todos os casos, `carregar_retrato` começa com o explorado vazio, lê a chave quando ela existe e
chama `_recalcular_visao()` no fim, então o explorado final é a união da memória do arquivo com o
que está visível agora.

### A regra da vitória por obras: `vitoria_construcao` e `obras_da_vitoria`

A vitória por ciência pode ser fechada por obras em vez de tecnologias, e isso é decisão da partida,
não do jogo (documento 52). As duas chaves vão no estado, sem subir a versão, porque são aditivas:

- `vitoria_construcao`: `bool`, ausente em arquivo gravado antes do modo existir. Ausente vale
  `false`, que é o modo antigo, de contagem de tecnologias;
- `obras_da_vitoria`: `Array` de ids de edificação, só quando a partida pediu uma corrida diferente
  da padrão. Vazio ou ausente cai na corrida padrão de `vitoria.gd`.

`carregar_retrato` lê as duas com `get(..., padrão)` e descarta id que não exista em
`catalogo_edificios`, para a partida carregada não exigir obra que o motor não tem. Não há entrada em
`migrar`: a ausência das chaves é formato antigo, e não erro.

`assinatura()` não cobre nenhuma das duas, e o teste do salvar diz isso em prova própria: a mesma
semente abre no modo de obras e no modo de tecnologias com a mesma assinatura. Quem confere a regra no
arquivo são as provas de ida e volta, não a assinatura.

## 3. A API

Todas as funções são estáticas, em `scripts/sim/salvar.gd`, com `class_name Salvar`.

| Função | Devolve | Comportamento |
|---|---|---|
| `versao() -> int` | 4 | versão do formato |
| `montar(estado: Dictionary) -> Dictionary` | envelope | embrulha o estado com versão e data, sem mutar a entrada |
| `gravar(caminho, envelope) -> Dictionary` | `{ok, motivo}` | grava JSON indentado, UTF-8 sem BOM, cria a pasta que falta, em duas etapas com cópia do anterior |
| `ler(caminho) -> Dictionary` | `{ok, motivo, estado, versao_origem}` | devolve o estado já migrado, a versão que estava no disco, ou o motivo da recusa |
| `migrar(estado, de_versao) -> Dictionary` | estado novo | duplicata profunda com o que a versão antiga não tinha; não muta a entrada |
| `conferir(estado) -> Dictionary` | `{ok, motivo}` | confere o mínimo para abrir partida |
| `listar(pasta) -> Array` | lista de itens | lê a pasta sem abrir partida, do mais novo para o mais antigo |
| `apagar(caminho) -> Dictionary` | `{ok, motivo}` | apaga um arquivo de salvamento, nunca uma pasta |

`gravar` recusa caminho vazio, pasta bloqueada por arquivo, envelope que não vira JSON, arquivo que não
abre e erro de escrita. `ler` recusa arquivo ausente, arquivo vazio, texto que não é JSON, JSON que não é
objeto, envelope sem `versao`, envelope sem `estado`, versão acima da atual e `estado` que não é objeto.
Nos casos de `ler`, `estado` volta como dicionário vazio para o chamador não precisar testar tipo.

### A gravação atômica

`gravar` escreve em `<caminho>.tmp`, fecha o arquivo e só então troca o arquivo do save; o save
anterior vira `<caminho>.bak`. A ordem importa porque abrir o destino em `FileAccess.WRITE` trunca o
arquivo no instante da abertura: se a escrita falhasse no meio (disco cheio, antivírus segurando o
arquivo, queda de energia, processo morto), a única partida do jogador já teria sido destruída e
`ler` passaria a recusá-la para sempre. O caminho do save é um só, `user://partida.json`, e antes
disto não havia cópia nenhuma.

A troca é feita em duas renomeações, porque renomear sobre arquivo que existe falha no Windows: a
cópia anterior é apagada, o save atual vai para `.bak` e o temporário entra no lugar. Se a segunda
renomeação falhar, a cópia volta ao lugar do save, então o pior caso é perder a gravação nova, nunca
a partida que já estava gravada. `gravar` devolve `ok` falso quando nem a provisória abre, e nesse
caso o arquivo do jogador não é tocado.

Nem `.tmp` nem `.bak` atrapalham a lista: `listar` só olha arquivo terminado em `.json`, então a
cópia do penúltimo save não aparece como opção de carregamento. `caminho_anterior(caminho)` devolve
esse caminho de cópia para quem quiser abrir o penúltimo save na mão.

A cena grava também ao sair: o X da janela (`NOTIFICATION_WM_CLOSE_REQUEST`, com
`auto_accept_quit` desligado) e o Sair do menu chamam `_salvar_ao_sair`, que grava a partida viva e
não encerrada antes de fechar. Sem isto, fechar a janela custava ao jogador tudo desde o último F5,
sem aviso. Execução de prova, medição e captura não grava ao sair: `em_prova` marca essas execuções
e a partida delas é sintética.

`listar` devolve um item por arquivo `.json` da pasta, com nove chaves: `caminho`, `nome` (o arquivo sem
extensão), `gravado_em`, `versao`, `turno`, `civilizacao`, `tamanho`, `valido` e `motivo`. O item é
classificado com a mesma leitura do carregamento, então a tela nunca oferece um arquivo que o jogo
recusaria: arquivo corrompido, de versão futura ou com estado incompleto entra com `valido` falso e o
`motivo` escrito. `civilizacao` é o **povo** da partida, resolvido pelo `lider` do estado no catálogo
`data/sim/lideres.json` (por exemplo `rainha_do_rio` vira `Egito`); arquivo antigo ou sem líder cai no
nome do jogador e arquivo ilegível devolve vazio. `listar` não cria pasta, não abre partida e devolve
lista vazia para pasta ausente, pasta vazia e caminho em branco. `apagar` recusa caminho vazio, arquivo
que não existe e pasta com nome de arquivo, e nunca deixa erro subir.

## 4. O que a suíte prova

`tools/teste_salvar.gd` usa `SceneTree`, como as outras suítes, conta provas e sai com código 1 quando
alguma falha. Roda sem tela:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/teste_salvar.gd
```

Saída final esperada:

```
provas: 415 | falhas: 0
TESTE DO SALVAR OK
```

As 415 provas cobrem, em treze trechos:

1. **Contrato do módulo.** `class_name` Salvar registrado, `versao()` devolve 4 e é int,
   `VERSAO_MINIMA` vale 1, todas as funções são estáticas.
2. **Envelope.** Três chaves exatas, versão 4, estado presente e igual ao recebido, `gravado_em`
   em ISO 8601 UTC, `montar` não altera o dicionário recebido (hash igual antes e depois) e
   guarda cópia profunda.
3. **Migração.** `migrar(estado, 1)` devolve duplicata, não muta a entrada, acrescenta `raio` 1 e
   `cultura_gasta` 0 só quando faltam, preserva turno, unidades e pesquisa, e não toca em `tiles`;
   `migrar(estado, 2)` devolve cópia igual em outro objeto e não inventa `explorado`; `migrar`
   com versão 0 e com versão 9 também devolve cópia, porque só a v1 tem campo a completar.
4. **Versão desconhecida.** Envelope com a versão atual mais cinco é gravado e recusado na leitura,
   com motivo que cita o número encontrado e a faixa esperada, sem devolver estado.
5. **Ida e volta.** Estado de exemplo com 3 unidades e 1 cidade: `gravar` devolve `ok=true`, o
   arquivo existe, não tem BOM, é JSON válido indentado com tabulação e guarda o envelope; `ler`
   devolve `ok=true`, exatamente as chaves esperadas e o estado igual ao original, com acentuação
   preservada, versão de origem 3 e sem BOM no disco.
6. **Pasta.** `gravar` cria a pasta que falta, o caminho intermediário existe e o arquivo da pasta
   nova é lido de volta. Arquivo onde deveria existir pasta devolve `ok=false` com motivo e não
   cria nada.
7. **Lixo e ausência.** Arquivo ausente, texto que não é JSON, JSON que não é objeto e arquivo
   vazio devolvem `ok=false` com motivo que aponta o problema; envelope sem `estado` idem.
8. **Conferir.** Aceita estado bom e com motivo vazio; recusa sem `turno`, com `turno` que não é
   número, sem `unidades`, com `unidades` que não é lista, sem `cidades`, unidade sem `id`,
   unidade sem `tile`, `tile` com um número só; e aceita o estado lido do disco, com float no
   lugar de int.
9. **Território da v2.** `conferir` recusa `tiles` que não é lista, casa sem coordenada, `raio`
   zero ou negativo, `cultura_gasta` negativo, e aceita as três formas de casa; ida e volta
   preserva `tiles`, `raio` e `cultura_gasta` e a assinatura da partida é igual antes e depois de
   recarregar.
10. **Partida real.** Ciclo completo com uma partida de verdade: funda cidade, compra casa, o
    estado lido reconstrói a mesma fronteira e a mesma assinatura; a v1 sem as três chaves carrega
    e ganha as 7 casas do raio 1. A pasta temporária em `user://teste_salvar` foi apagada no fim.
11. **Memória da névoa.** O retrato leva `explorado` como lista de objetos, do tamanho de
    `casas_exploradas()` e nunca menor que `casas_visiveis()`; depois de carregar, explorado e
    visível têm os mesmos tamanhos de antes. Arquivo v2 simulado sem a chave carrega, a chave não
    é inventada e o explorado fica igual ao visível do momento; `conferir` recusa `explorado` que
    não é lista e casa sem dois números.
12. **Lista e apagar (T13).** Numa pasta de prova com os envelopes v1 a v4, um de versão futura, um
    corrompido, um com estado incompleto, um `.txt` que não é salvamento e uma subpasta com nome de
    arquivo: `listar` traz os sete arquivos válidos na ordem do mais novo para o mais antigo, sem o
    `.txt` e sem a subpasta; todo item tem as nove chaves do contrato; o v4 entra válido com versão,
    turno, data e tamanho certos; o de versão futura e o corrompido entram inválidos com o motivo da
    leitura; o incompleto entra inválido com o motivo da conferência, que é `falta turno`. A prova
    grava dois arquivos com o mesmo estado, um com `lider` e outro sem: o item com líder mostra o
    povo do catálogo (`rainha_do_rio` vira `Egito`) e o sem líder cai no nome do jogador. Pasta
    vazia, pasta que não existe e caminho em branco devolvem lista vazia, e `listar` não cria pasta.
    `apagar` some com o arquivo existente, a lista encolhe, apagar de novo responde `ok` falso com
    motivo, apagar sem caminho e apagar pasta com nome de arquivo são recusados sem erro.
13. **Gravação atômica (rodada 73).** A cópia do anterior mora ao lado do arquivo com `.bak`; a
    primeira gravação não inventa cópia; a segunda deixa a cópia com o turno anterior inteiro, que
    também é um save legível; a terceira troca a cópia, então existe uma só e sempre a penúltima;
    a provisória `.tmp` não fica para trás em nenhuma das gravações bem-sucedidas. Com a provisória
    bloqueada por uma pasta de mesmo nome, `gravar` responde `ok` falso e o save do jogador continua
    no disco com o turno certo; liberada a provisória, gravar volta a passar. `listar` mostra o save
    novo e não mostra nem `.bak` nem `.tmp`.

A suíte escreve só dentro de `user://teste_salvar/` e apaga a própria pasta no começo e no fim. Também
apaga a pasta antiga `res://build/teste_salvar/` para não sobrar lixo de execução anterior em `build/`, que
é pasta ignorada pelo git.

## 5. O que ainda falta

A integração com a cena é do lead e não está neste módulo. Desde a fase 5 a cena já salva em F5 e
carrega em F9, com `retrato_para_arquivo` e `carregar_retrato` no `jogo.gd` reconstruindo `tiles`,
`raio`, `cultura_gasta` e, desde a fase 15, o `explorado`. A rodada 20 entregou a tela T13 em
`scripts/ui/salvamentos.gd`: lista lida de `user://`, oito linhas visíveis com rolagem, linha
escolhida com espinha âmbar, `Carregar` no botão primário, `Apagar` com confirmação em dois toques e
`Fechar`, além do estado vazio que explica onde os arquivos ficam. O F9 deixou de carregar direto o
`user://partida.json` e passou a abrir essa lista, com Enter carregando o arquivo escolhido. O que
continua aberto é o seguinte.

- **Gravar escolhendo o arquivo.** O F5 grava sempre em `user://partida.json` e sobrescreve sem
  perguntar, então a lista mostra um arquivo só, do último F5, mais o que o jogador tiver na pasta.
  A tela já sabe carregar qualquer arquivo; falta a gravação com nome novo e a confirmação de
  substituição.
- **Nome de slot.** O nome que a lista mostra é o do arquivo, sem digitação nem renomeação.
- **Autosave e continuar.** Gravar ao encerrar turno, carregar ao abrir o jogo e decidir o que acontece
  quando o arquivo está corrompido. A rodada 73 fechou a metade da saída: o X da janela e o Sair do
  menu gravam a partida viva antes de fechar. Gravar a cada turno continua aberto, de propósito: o
  caminho do save é um só e sobrescrever sem o jogador pedir trocaria o save dele pelo automático.
- **Robustez.** Não há checksum, teste de arquivo truncado no meio, disco cheio nem permissão negada, e
  a tela não tem refazer o apagar: o arquivo apagado não volta pela interface. A gravação atômica com
  `.tmp` e `.bak` (rodada 73) cobre o caso de a escrita não terminar, que era o único que dispensava
  arquivo torto. A migração da versão 1 à versão 4 já existe e é provada.
