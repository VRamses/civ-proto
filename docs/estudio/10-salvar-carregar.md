# Salvar e carregar

Documento de integração da tarefa E5.2 do backlog. A camada de arquivo mora em `scripts/sim/salvar.gd` e
não conhece `jogo.gd`, nem cena, nem botão: recebe dicionário, devolve dicionário. Quem chama é a cena,
que é do lead.

A fase 5 subiu o formato para a **versão 2** (território por cidade) e a leitura passou a aceitar a
versão 1, convertendo o que faltava em vez de recusar. O resto do desenho não mudou.

Regra de ouro: **o módulo não guarda estado.** As cinco funções são estáticas, não abrem nada sozinhas e
nunca deixam exceção subir. Falha vira `{"ok": false, "motivo": "..."}`, com motivo curto em português.

## 1. O envelope

O arquivo gravado é um objeto JSON com três chaves, indentado com tabulação e sem BOM:

```
{
	"versao": 2,
	"gravado_em": "2026-12-01T20:49:53Z",
	"estado": {
		"semente": 20261201,
		"turno": 12,
		"unidades": [ ... ],
		"cidades": [ ... ]
	}
}
```

| Chave | Tipo | O que é |
|---|---|---|
| `versao` | int | versão do formato, hoje 2, igual ao que `versao()` devolve |
| `gravado_em` | String | hora UTC em ISO 8601, com o `Z` no fim, escrita por `montar` |
| `estado` | Dictionary | cópia profunda do estado da partida no momento de `montar` |

`montar` não altera o dicionário recebido e guarda uma cópia, então mexer no envelope depois não muda o
estado original. Chave extra no envelope é ignorada na leitura, o que permite acrescentar campo novo sem
subir a versão. Campo que muda de significado sobe a versão.

A leitura aceita da versão 1 até a atual, e o que é mais antigo passa por `migrar` antes de chegar ao
chamador. Versão acima da atual continua recusada, com o motivo dizendo o número encontrado e o esperado,
por exemplo `versao 3, esperada entre 1 e 2`. `ler` devolve também `versao_origem`, para a cena saber se
precisou migrar e poder avisar o jogador.

## 2. O estado

O estado é o retrato da partida. Hoje o candidato natural é `retrato()` de `jogo.gd`, que devolve
`semente`, `turno`, `jogadores`, `unidades`, `cidades`, `pesquisa` e `eventos` (não existe `to_dict` no
projeto). `conferir` exige só o mínimo para abrir partida:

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

## 3. A API

Todas as funções são estáticas, em `scripts/sim/salvar.gd`, com `class_name Salvar`.

| Função | Devolve | Comportamento |
|---|---|---|
| `versao() -> int` | 2 | versão do formato |
| `montar(estado: Dictionary) -> Dictionary` | envelope | embrulha o estado com versão e data, sem mutar a entrada |
| `gravar(caminho, envelope) -> Dictionary` | `{ok, motivo}` | grava JSON indentado, UTF-8 sem BOM, cria a pasta que falta |
| `ler(caminho) -> Dictionary` | `{ok, motivo, estado, versao_origem}` | devolve o estado já migrado, a versão que estava no disco, ou o motivo da recusa |
| `migrar(estado, de_versao) -> Dictionary` | estado novo | duplicata profunda com o que a versão antiga não tinha; não muta a entrada |
| `conferir(estado) -> Dictionary` | `{ok, motivo}` | confere o mínimo para abrir partida |

`gravar` recusa caminho vazio, pasta bloqueada por arquivo, envelope que não vira JSON, arquivo que não
abre e erro de escrita. `ler` recusa arquivo ausente, arquivo vazio, texto que não é JSON, JSON que não é
objeto, envelope sem `versao`, envelope sem `estado`, versão acima da atual e `estado` que não é objeto.
Nos casos de `ler`, `estado` volta como dicionário vazio para o chamador não precisar testar tipo.

## 4. O que a suíte prova

`tools/teste_salvar.gd` usa `SceneTree`, como as outras suítes, conta provas e sai com código 1 quando
alguma falha. Roda sem tela:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script tools/teste_salvar.gd
```

Saída final esperada:

```
provas: 183 | falhas: 0
TESTE DO SALVAR OK
```

As 183 provas cobrem, em dez trechos:

1. **Contrato do módulo.** `class_name` Salvar registrado, `versao()` devolve 2 e é int, `VERSAO_MINIMA`
   vale 1, todas as funções são estáticas.
2. **Envelope.** Três chaves exatas, versão 2, estado presente e igual ao recebido, `gravado_em` em
   ISO 8601 UTC, `montar` não altera o dicionário recebido (hash igual antes e depois) e guarda cópia
   profunda.
3. **Migração.** `migrar(estado, 1)` devolve duplicata, não muta a entrada, acrescenta `raio` 1 e
   `cultura_gasta` 0 só quando faltam, preserva turno, unidades e o que a cidade já tinha, e não toca em
   `tiles`; `migrar` de 2 não muda nada.
4. **Versão desconhecida.** Envelope com `versao` 3 é gravado e recusado na leitura, com motivo que cita
   o número encontrado e a faixa esperada, sem devolver estado.
5. **Ida e volta.** Estado de exemplo com 3 unidades e 1 cidade: `gravar` devolve `ok=true`, o arquivo
   existe, não tem BOM, é JSON válido indentado com tabulação e guarda o envelope; `ler` devolve
   `ok=true`, exatamente as chaves esperadas e o estado igual ao original, com acentuação preservada.
6. **Pasta.** `gravar` cria a pasta que falta, o caminho intermediário existe e o arquivo da pasta nova é
   lido de volta. Arquivo onde deveria existir pasta devolve `ok=false` com motivo e não cria nada.
7. **Lixo e ausência.** Arquivo ausente, texto que não é JSON, JSON que não é objeto e arquivo vazio
   devolvem `ok=false` com motivo que aponta o problema; envelope sem `estado` idem.
8. **Conferir.** Aceita estado bom e com motivo vazio; recusa sem `turno`, com `turno` que não é número,
   sem `unidades`, com `unidades` que não é lista, sem `cidades`, unidade sem `id`, unidade sem `tile`,
   `tile` com um número só; e aceita o estado lido do disco, com float no lugar de int.
9. **Território da v2.** `conferir` recusa `tiles` que não é lista, casa sem coordenada, `raio` zero ou
   negativo, `cultura_gasta` negativo, e aceita as três formas de casa; ida e volta preserva `tiles`,
   `raio` e `cultura_gasta` e a assinatura da partida é igual antes e depois de recarregar.
10. **Partida real e limpeza.** Ciclo completo com uma partida de verdade: funda cidade, compra casa, o
    estado lido reconstrói a mesma fronteira e a mesma assinatura; a v1 sem as três chaves carrega e
    ganha as 7 casas do raio 1. A pasta temporária em `user://teste_salvar` foi apagada no fim.

A suíte escreve só dentro de `user://teste_salvar/` e apaga a própria pasta no começo e no fim. Também
apaga a pasta antiga `res://build/teste_salvar/` para não sobrar lixo de execução anterior em `build/`, que
é pasta ignorada pelo git.

## 5. O que ainda falta

A integração com a cena é do lead e não está neste módulo. Desde a fase 5 a cena já salva em F5 e carrega
em F9, com `retrato_para_arquivo` e `carregar_retrato` no `jogo.gd` reconstruindo `tiles`, `raio` e
`cultura_gasta`; o que continua aberto é o seguinte.

- **Botão e tela.** A tela T13 de salvar e carregar, com escolha de arquivo, confirmação de substituição
  e aviso de sucesso ou falha, usando o `motivo` que o módulo devolve. Hoje o atalho grava e carrega sem
  perguntar nada.
- **Metadados de slot.** O envelope só tem data e estado inteiro. Menu de carregar precisa de nome do
  slot, turno e talvez líder, que hoje só saem lendo o estado todo.
- **Autosave e continuar.** Gravar ao encerrar turno, carregar ao abrir o jogo e decidir o que acontece
  quando o arquivo está corrompido.
- **Caminho de gravação do build.** A cena já grava em `user://`, mas o nome do arquivo é fixo e não há
  escolha de perfil nem de partida.
- **Robustez.** Não há checksum, teste de arquivo truncado no meio, disco cheio nem permissão negada. A
  migração da versão 1 já existe e é provada.
