# -*- coding: utf-8 -*-
"""Roda o Godot com uma trava: um processo por vez no mesmo projeto.

Varios agentes trabalham no CivProto ao mesmo tempo. Duas baterias de Godot ao mesmo tempo no
mesmo projeto brigam pelo cache de importacao (`.godot/`) e pelo diretorio de usuario
(`user://`, onde o teste do salvar grava os arquivos), e o resultado e falha que nao existe.

A trava e um diretorio criado de forma atomica (`os.mkdir` falha se ja existe) em
`%LOCALAPPDATA%\\dsh-locks`, o mesmo lugar da trava de escopo das outras instancias do DSH.
Quem nao consegue a trava espera e tenta de novo. Trava com mais de 30 minutos e considerada
abandonada (processo morto no meio) e e removida.

Uso:
    python ferramentas/godot_travado.py --log <arquivo.txt> -- <comando e argumentos>

Exemplo:
    python ferramentas/godot_travado.py --log C:\\temp\\teste_acoes.txt -- ^
      "C:\\...\\Godot_v4.7.2-stable_win64_console.exe" --headless --path . ^
      --script res://tools/teste_acoes.gd --quit-after 900

O log sai em UTF-8 com os caracteres invalidos trocados, e as ultimas 40 linhas vao para a
saida padrao. O codigo de saida do Godot e o codigo de saida deste script.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import time

ESPERA_MAXIMA = 45 * 60
IDADE_DA_TRAVA = 30 * 60
INTERVALO = 5
LINHAS_NO_FIM = 40


def caminho_da_trava() -> str:
    base = os.environ.get("LOCALAPPDATA") or os.environ.get("TEMP") or "."
    return os.path.join(base, "dsh-locks", "civproto-godot")


def pegar(trava: str) -> None:
    inicio = time.time()
    os.makedirs(os.path.dirname(trava), exist_ok=True)
    while True:
        try:
            os.mkdir(trava)
            with open(os.path.join(trava, "dono.txt"), "w", encoding="utf-8") as f:
                f.write("%d %s\n" % (os.getpid(), " ".join(sys.argv[2:])))
            print("trava obtida (%s)" % trava, flush=True)
            return
        except FileExistsError:
            idade = time.time() - os.path.getmtime(trava)
            if idade > IDADE_DA_TRAVA:
                print("trava abandonada ha %.0f min, removendo" % (idade / 60.0), flush=True)
                shutil.rmtree(trava, ignore_errors=True)
                continue
            if time.time() - inicio > ESPERA_MAXIMA:
                raise SystemExit("trava ocupada ha %d min, desisto" % (ESPERA_MAXIMA // 60))
            print("trava ocupada ha %.0f min, esperando" % (idade / 60.0), flush=True)
            time.sleep(INTERVALO)


def soltar(trava: str) -> None:
    shutil.rmtree(trava, ignore_errors=True)


def principal() -> int:
    if "--" not in sys.argv:
        raise SystemExit("uso: godot_travado.py --log <arquivo> -- <comando...>")
    corte = sys.argv.index("--")
    antes = sys.argv[1:corte]
    comando = sys.argv[corte + 1:]
    if not comando:
        raise SystemExit("nenhum comando depois do --")
    log = None
    if "--log" in antes:
        log = antes[antes.index("--log") + 1]
        os.makedirs(os.path.dirname(os.path.abspath(log)), exist_ok=True)

    trava = caminho_da_trava()
    pegar(trava)
    codigo = 1
    try:
        relogio = time.time()
        with open(log, "w", encoding="utf-8", errors="replace") as saida:
            r = subprocess.run(comando, stdout=saida, stderr=subprocess.STDOUT,
                               text=True, errors="replace")
            codigo = r.returncode
        print("godot terminou rc=%s em %.0fs" % (codigo, time.time() - relogio), flush=True)
        if log:
            with open(log, "r", encoding="utf-8", errors="replace") as lido:
                linhas = lido.read().splitlines()
            print("--- ultimas %d linhas de %s" % (LINHAS_NO_FIM, log), flush=True)
            for linha in linhas[-LINHAS_NO_FIM:]:
                print(linha, flush=True)
    finally:
        soltar(trava)
    return codigo


if __name__ == "__main__":
    sys.exit(principal())
