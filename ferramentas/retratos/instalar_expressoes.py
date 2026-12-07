# -*- coding: utf-8 -*-
"""Instala as expressoes aprovadas em assets/retratos, sem tocar no que nao foi gerado.

A saida do lote_expressoes.py fica em `saidas/expressoes/duas_tintas/`, com duas tintas e 512 px,
que e o formato que o jogo desenha. Este script so copia:

  <id>__base.png      -> assets/retratos/<id>.png        (as cinco bases refeitas)
  <id>__<humor>.png   -> assets/retratos/<id>_<humor>.png

Antes de copiar, confere lado, modo e que o arquivo abre. Sem `--parcial`, recusa instalar
quando falta qualquer um dos dezesseis nos tres humores, porque meio jogo com expressao e pior
que nenhum: a placa trocaria de rosto so em alguns lideres.

Uso:
    python ferramentas/retratos/instalar_expressoes.py             # confere e instala
    python ferramentas/retratos/instalar_expressoes.py --parcial   # instala o que existe
    python ferramentas/retratos/instalar_expressoes.py --conferir  # so mede, nao copia
"""
from __future__ import annotations

import hashlib
import json
import os
import shutil
import sys
from pathlib import Path

from PIL import Image

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
ORIGEM = AQUI / "saidas" / "expressoes" / "duas_tintas"
DESTINO = RAIZ / "assets" / "retratos"
LADO = 512
HUMORES = ["raiva", "desconfiado", "amigo"]
# As unicas bases geradas neste lote; das outras onze vale a placa ja aprovada.
BASES_A_REFAZER = ["imperador_do_estandarte", "presidente_da_lua", "reformador_do_reino",
                   "peregrino_do_sal", "voz_das_aldeias"]


def lideres() -> list[str]:
    with open(RAIZ / "data" / "sim" / "lideres.json", encoding="utf-8") as arquivo:
        return [lider["id"] for lider in json.load(arquivo)]


def conferir(caminho: Path) -> str:
    """Devolve vazio quando o arquivo serve, ou o motivo da recusa."""
    try:
        with Image.open(caminho) as imagem:
            if imagem.size != (LADO, LADO):
                return "lado %s" % (imagem.size,)
            if imagem.mode != "RGB":
                return "modo %s" % imagem.mode
    except OSError as erro:
        return "nao abre: %s" % erro
    return ""


def main() -> None:
    so_conferir = "--conferir" in sys.argv
    parcial = "--parcial" in sys.argv or so_conferir
    ids = lideres()
    esperados: list[tuple[Path, Path]] = []
    for ident in ids:
        base = ORIGEM / ("%s__base.png" % ident)
        if base.exists():
            esperados.append((base, DESTINO / ("%s.png" % ident)))
        for humor in HUMORES:
            chave = ORIGEM / ("%s__%s.png" % (ident, humor))
            if chave.exists():
                esperados.append((chave, DESTINO / ("%s_%s.png" % (ident, humor))))
    faltam = []
    for ident in ids:
        for humor in HUMORES:
            if not (ORIGEM / ("%s__%s.png" % (ident, humor))).exists():
                faltam.append("%s:%s" % (ident, humor))
    for ident in BASES_A_REFAZER:
        if not (ORIGEM / ("%s__base.png" % ident)).exists():
            faltam.append("%s:base" % ident)
    problemas = []
    for origem, _ in esperados:
        motivo = conferir(origem)
        if motivo:
            problemas.append("%s -> %s" % (origem.name, motivo))
    print("origem %s" % ORIGEM)
    total = len(ids) * len(HUMORES) + len(BASES_A_REFAZER)
    print("prontos %d de %d" % (len(esperados), total))
    if faltam:
        print("faltam %d: %s" % (len(faltam), ", ".join(faltam[:12])))
    if problemas:
        print("recusados %d: %s" % (len(problemas), ", ".join(problemas[:12])))
    if not parcial and (faltam or problemas):
        print("nada copiado: rode de novo quando o lote terminar, ou use --parcial")
        return
    if so_conferir or problemas:
        print("conferencia apenas, nada copiado")
        return
    DESTINO.mkdir(parents=True, exist_ok=True)
    novos = 0
    for origem, destino in esperados:
        if not destino.exists() or hashlib.sha256(origem.read_bytes()).hexdigest() \
                != hashlib.sha256(destino.read_bytes()).hexdigest():
            shutil.copyfile(origem, destino)
            novos += 1
    print("copiados %d, iguais %d em %s" % (novos, len(esperados) - novos, DESTINO))
    print("voltar atras: git checkout -- assets/retratos")


if __name__ == "__main__":
    main()
