# -*- coding: utf-8 -*-
"""Acha referencia de linha e arquivo inexistente nos comentarios dos .gd.

Um comentario que diz `hud.gd:1960` fica errado na primeira linha que entrar
antes da 1960, e ninguem percebe: em 09/12/2026 trinta e tres dessas
referencias apontavam para outra coisa, ou para lugar nenhum. A regra agora e
nome de simbolo (func, const, var) mais arquivo, sem numero: o compilador
confere funcao que nao existe, e o grep acha o simbolo em qualquer linha.

O que este script reprova:
  1. `<algo>.gd:<numero>` ou `<algo>.py:<numero>` em qualquer .gd de scripts,
     tools e ferramentas.
  2. nome de arquivo citado que nao existe no repositorio (compara so o nome
     base, entao `sim/jogo.gd` e `jogo.gd` valem os dois).

Uso:
    python ferramentas/checar_refs.py            # relatorio
    python ferramentas/checar_refs.py --falhar   # codigo 1 se achar problema
"""
import io
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTAS = ["scripts", "tools", "ferramentas"]
IGNORAR = {".godot", "build", ".git", "docs"}
# So .gd e .py: sao os arquivos que carregam codigo e que a prosa cita por linha.
CODIGO = (".gd", ".py")
COM_LINHA = re.compile(r"([A-Za-z0-9_/\\.-]+(%s)):(\d+)" % "|".join(re.escape(e) for e in CODIGO))
CITADO = re.compile(r"([A-Za-z0-9_/\\.-]+\.(?:gd|py))\b")


def _gd(raiz):
    for pasta in PASTAS:
        base = os.path.join(raiz, pasta)
        if not os.path.isdir(base):
            continue
        for dirpath, dirnames, filenames in os.walk(base):
            dirnames[:] = [d for d in dirnames if d not in IGNORAR]
            for nome in sorted(filenames):
                if nome.endswith(".gd"):
                    yield os.path.join(dirpath, nome)


def _nomes_do_repositorio(raiz):
    nomes = set()
    for dirpath, dirnames, filenames in os.walk(raiz):
        dirnames[:] = [d for d in dirnames if d not in IGNORAR]
        for nome in filenames:
            if nome.endswith(CODIGO):
                nomes.add(nome)
    return nomes


def main():
    falhar = "--falhar" in sys.argv[1:]
    existentes = _nomes_do_repositorio(RAIZ)
    com_linha = []
    sem_arquivo = []
    arquivos = 0
    for caminho in _gd(RAIZ):
        arquivos += 1
        rel = os.path.relpath(caminho, RAIZ).replace("\\", "/")
        texto = io.open(caminho, encoding="utf-8", errors="replace").read()
        for numero, linha in enumerate(texto.splitlines(), 1):
            # `res://scripts/x.gd` e caminho de motor, nao citacao de arquivo: tira o prefixo
            # para o regex nao capturar a barra dupla como se fosse pasta.
            limpa = linha.replace("res://", "")
            for achado in COM_LINHA.finditer(limpa):
                com_linha.append("%s:%d cita %s:%s" % (rel, numero, achado.group(1), achado.group(3)))
            for achado in CITADO.finditer(limpa):
                base = os.path.basename(achado.group(1).replace("\\", "/"))
                if base not in existentes:
                    sem_arquivo.append("%s:%d cita %s, que nao existe" % (rel, numero, achado.group(1)))
    for item in com_linha + sem_arquivo:
        print("  " + item)
    print("REFS: %d arquivo(s) varrido(s), %d referencia(s) com numero de linha, "
          "%d arquivo(s) citado(s) que nao existe(m)" % (arquivos, len(com_linha), len(sem_arquivo)))
    problemas = len(com_linha) + len(sem_arquivo)
    if problemas == 0:
        print("RESULTADO: ok")
        return 0
    print("RESULTADO: falha")
    if falhar:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
