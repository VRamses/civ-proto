# -*- coding: utf-8 -*-
"""Acha travessao (em dash) em arquivo versionado de texto.

A regra e nao usar travessao, em lugar nenhum. Em 09/12/2026 a varredura achou
44 deles em 6 arquivos: 19 em `docs/estudio/51-varredura-do-teto.md`, 15 em
`docs/estudio/50-cobertura-de-prova.md`, 7 nos comentarios de
`tools/varredura_teto.gd` e 1 em cada um de `tools/comparar_guarda.py`,
`tools/teste_config.gd` e `tools/teste_sim.gd`. Todos entraram antes de a regra
existir, e nenhum dos seis portoes olhava para isso: a suite `teste_sim` ja
cobrava eventos sem travessao, mas o texto que a gente escreve ficava de fora.

O que este script reprova:
  1. U+2014 em qualquer arquivo de texto versionado do repositorio.
  2. arquivo de texto versionado que nao abre como UTF-8.

A lista de arquivos vem do `git ls-files`, nao de caminhar o disco: log de
console, build/ e rascunho local nao sao versionados e nao entram na conta.

O que ele nao reprova: travessao curto (U+2013) e sinal de menos (U+2212), que
aparecem em data e conta de terceiro, e o texto de `ferramentas/retratos/
referencias.json`, que e metadado copiado da Wikimedia.

Uso:
    python ferramentas/checar_travessoes.py            # relatorio
    python ferramentas/checar_travessoes.py --falhar   # codigo 1 se achar problema
"""
import io
import os
import subprocess
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# So arquivo de texto: binario nao tem travessao para achar.
TEXTO = (".gd", ".py", ".md", ".json", ".cfg", ".godot", ".forma", ".ps1",
         ".cmd", ".sh", ".txt", ".gdshader", ".tscn", ".tres")
# Metadado de terceiro: o texto ja vem com travessao curto de data e nao e escrito aqui.
ISENTOS = {
    "ferramentas/retratos/referencias.json": "metadado copiado da Wikimedia",
}
TRAVESSAO = "\u2014"


def _versionados():
    resultado = subprocess.run(["git", "ls-files"], cwd=RAIZ, capture_output=True, text=True)
    if resultado.returncode != 0:
        raise SystemExit("git ls-files falhou: %s" % resultado.stderr.strip())
    return resultado.stdout.split()


def main():
    falhar = "--falhar" in sys.argv[1:]
    arquivos = 0
    isentos = 0
    achados = []
    ilegiveis = []
    for rel in _versionados():
        if not rel.endswith(TEXTO):
            continue
        if rel in ISENTOS:
            isentos += 1
            continue
        arquivos += 1
        try:
            texto = io.open(os.path.join(RAIZ, rel), encoding="utf-8").read()
        except UnicodeDecodeError:
            ilegiveis.append(rel)
            continue
        for numero, linha in enumerate(texto.splitlines(), 1):
            if TRAVESSAO in linha:
                achados.append("%s:%d %s" % (rel, numero, linha.replace(TRAVESSAO, "\\u2014")))
    for item in achados + ["%s nao abre como UTF-8" % rel for rel in ilegiveis]:
        print("  " + item)
    com_travessao = len(set(item.split(":")[0] for item in achados))
    print("TRAVESSOES: %d arquivo(s) varrido(s), %d travessao(oes) em %d arquivo(s), "
          "%d isento(s), %d ilegivel(is)"
          % (arquivos, len(achados), com_travessao, isentos, len(ilegiveis)))
    problemas = len(achados) + len(ilegiveis)
    if problemas == 0:
        print("RESULTADO: ok")
        return 0
    print("RESULTADO: falha")
    if falhar:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
