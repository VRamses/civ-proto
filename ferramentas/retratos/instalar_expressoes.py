# -*- coding: utf-8 -*-
"""Instala as chapas de humor aprovadas em assets/retratos.

A saida do lote_expressoes.py fica em `saidas/expressoes/duas_tintas/`, com duas tintas e 512 px,
que e o formato que o jogo desenha. Este script so copia os humores:

  <id>__<humor>.png   -> assets/retratos/<id>_<humor>.png

As dezesseis placas paradas NAO saem daqui: quem escreve `assets/retratos/<id>.png` e o
`enquadrar.py --instalar`, que enquadra o busto e deixa a medida em `enquadramento.json`. As
quatro tintas do `__base.png` que o lote grava sao so a foto de trabalho do img2img, e copiar
elas por cima da placa instalada desfaria o enquadramento.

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
import shutil
import sys
from pathlib import Path

from PIL import Image

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
ORIGEM = AQUI / "saidas" / "expressoes" / "duas_tintas"
DESTINO = RAIZ / "assets" / "retratos"
MEDIDAS = AQUI / "enquadramento.json"
LADO = 512
HUMORES = ["raiva", "desconfiado", "amigo"]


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


def carimbar() -> None:
    """Anota o md5 de cada chapa instalada no enquadramento.json.

    A suite do retrato confere esses carimbos: uma chapa gerada sobre a placa antiga, ou trocada a
    mao, deixa de bater com o enquadramento aprovado. Só os arquivos de humor sao carimbados aqui;
    a placa parada e carimbo do enquadrar.py.
    """
    if not MEDIDAS.exists():
        print("sem %s: nada carimbado" % MEDIDAS.name)
        return
    with open(MEDIDAS, encoding="utf-8") as arquivo:
        medidas = json.load(arquivo)
    for ident in lideres():
        dados = medidas.setdefault(ident, {})
        arquivos = dados.setdefault("arquivos", {})
        for humor in HUMORES:
            caminho = DESTINO / ("%s_%s.png" % (ident, humor))
            if caminho.exists():
                arquivos[caminho.name] = hashlib.md5(caminho.read_bytes()).hexdigest()
        dados["arquivos"] = arquivos
    with open(MEDIDAS, "w", encoding="utf-8", newline="\n") as arquivo:
        json.dump(medidas, arquivo, ensure_ascii=False, indent=1)
    print("carimbadas %d chapas em %s" % (len(lideres()) * len(HUMORES), MEDIDAS.name))


def main() -> None:
    so_conferir = "--conferir" in sys.argv
    parcial = "--parcial" in sys.argv or so_conferir
    ids = lideres()
    esperados: list[tuple[Path, Path]] = []
    for ident in ids:
        for humor in HUMORES:
            chave = ORIGEM / ("%s__%s.png" % (ident, humor))
            if chave.exists():
                esperados.append((chave, DESTINO / ("%s_%s.png" % (ident, humor))))
    faltam = ["%s:%s" % (ident, humor) for ident in ids for humor in HUMORES
              if not (ORIGEM / ("%s__%s.png" % (ident, humor))).exists()]
    # O enquadramento das chapas tem de bater com o da placa parada, senao o rosto pula de
    # lugar quando a opiniao muda de faixa. A suite de retrato cobra a medida da tinta; aqui a
    # conferencia e mais crua, so avisa quando a placa parada nem existe no destino.
    fora = ["%s:%s" % (ident, humor) for ident in ids for humor in HUMORES
            if (ORIGEM / ("%s__%s.png" % (ident, humor))).exists()
            and not (DESTINO / ("%s.png" % ident)).exists()]
    problemas = []
    for origem, _ in esperados:
        motivo = conferir(origem)
        if motivo:
            problemas.append("%s -> %s" % (origem.name, motivo))
    print("origem %s" % ORIGEM)
    print("prontos %d de %d" % (len(esperados), len(ids) * len(HUMORES)))
    if faltam:
        print("faltam %d: %s" % (len(faltam), ", ".join(faltam[:12])))
    if problemas:
        print("recusados %d: %s" % (len(problemas), ", ".join(problemas[:12])))
    if fora:
        print("sem placa parada %d: %s" % (len(fora), ", ".join(sorted(set(fora))[:6])))
    if not parcial and (faltam or problemas or fora):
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
    carimbar()
    print("voltar atras: git checkout -- assets/retratos")


if __name__ == "__main__":
    main()
