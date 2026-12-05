"""Troca a palavra "rival" por "adversario" nos comentarios de hud.gd, jogo.gd e main.gd.

Regras, para o texto nao mentir sobre o codigo:
  - so linha de comentario (a linha comeca com #, depois de espaco);
  - nao mexe em trecho entre crases, que e nome de codigo (`DONO_RIVAL`, `jogar_rival`);
  - nao mexe em trecho entre aspas duplas, que e texto que a tela mostra ("Rival");
  - palavra inteira: `jogar_rival` e `DONO_RIVAL` ficam como estao, porque `_` e letra para o \\b.

Uso: python ferramentas/purgar_rival.py [--aplicar]
Sem --aplicar so relata o que faria.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
ARQUIVOS = ["scripts/hud.gd", "scripts/sim/jogo.gd", "scripts/main.gd"]

TROCAS = {
    "rival": "adversário",
    "rivais": "adversários",
    "Rival": "Adversário",
    "Rivais": "Adversários",
}

# "rival" tambem e adjetivo de dois generos: "cidade rival", "peca rival". O substantivo
# "adversario" e masculino, entao nesses casos a palavra vira "adversaria" para a frase nao
# ficar errada em portugues.
FEMININOS = (
    "cidade", "cidades", "peca", "pecas", "unidade", "unidades", "fracao", "fracao",
    "fronteira", "nacao", "capital", "casa", "producao", "forca", "terra", "cultura",
    "pesquisa", "guarnicao", "artilharia", "colonia", "rota", "linha", "barra",
)

PALAVRA = re.compile(r"\b(rival|rivais|Rival|Rivais)\b")
FEMININO_DEPOIS = re.compile(r"^\s+(\w+)")


def aplicar_na_linha(linha: str) -> tuple[str, int]:
    if not linha.lstrip().startswith("#"):
        return linha, 0
    # Linha de divisor que nomeia uma secao pelo nome das funcoes (`visao_rival`): o rotulo
    # acompanha o codigo, e trocar so aqui faria o comentario mentir sobre o nome da funcao.
    if re.fullmatch(r"#\s*-{3,}\s*\w+\s*", linha.strip()):
        return linha, 0
    saida = []
    dentro_de_crase = False
    dentro_de_aspas = False
    trocas = 0
    i = 0
    while i < len(linha):
        c = linha[i]
        if c == "`":
            dentro_de_crase = not dentro_de_crase
            saida.append(c)
            i += 1
            continue
        if c == '"' and not dentro_de_crase:
            dentro_de_aspas = not dentro_de_aspas
            saida.append(c)
            i += 1
            continue
        m = PALAVRA.match(linha, i) if not (dentro_de_crase or dentro_de_aspas) else None
        if m:
            palavra = TROCAS[m.group(1)]
            # Genero pela palavra que vem antes na mesma linha: "cidade rival" e "peca rivais".
            anterior = re.findall(r"(\w+)\s+$", linha[:i])
            feminino = bool(anterior) and anterior[-1].lower() in FEMININOS
            if feminino:
                palavra = palavra.replace("adversário", "adversária").replace(
                    "adversários", "adversárias")
                palavra = palavra.replace("Adversário", "Adversária").replace(
                    "Adversários", "Adversárias")
            saida.append(palavra)
            trocas += 1
            i = m.end()
            continue
        saida.append(c)
        i += 1
    return "".join(saida), trocas


def main() -> int:
    aplicar = "--aplicar" in sys.argv
    relatorio = None
    for arg in sys.argv[1:]:
        if arg.startswith("--relatorio="):
            relatorio = Path(arg.split("=", 1)[1])
    linhas_relatorio = []

    def anotar(texto: str) -> None:
        print(texto)
        linhas_relatorio.append(texto)

    total = 0
    linhas_mexidas = 0
    for rel in ARQUIVOS:
        caminho = RAIZ / rel
        texto = caminho.read_text(encoding="utf-8")
        novas = []
        mexeu = False
        for numero, linha in enumerate(texto.splitlines(keepends=True), start=1):
            trocada, quantas = aplicar_na_linha(linha)
            if quantas:
                total += quantas
                linhas_mexidas += 1
                mexeu = True
                antes = linha.rstrip("\r\n").strip()
                depois = trocada.rstrip("\r\n").strip()
                anotar(f"{rel}:{numero} ({quantas})")
                anotar(f"  antes:  {antes}")
                anotar(f"  depois: {depois}")
            novas.append(trocada)
        if aplicar and mexeu:
            caminho.write_text("".join(novas), encoding="utf-8", newline="")
    verbo = "trocadas" if aplicar else "a trocar"
    anotar(f"\n{total} ocorrencias {verbo} em {linhas_mexidas} linhas de comentario")
    if not aplicar:
        anotar("nada gravado: rode com --aplicar")
    if relatorio:
        relatorio.write_text("\n".join(linhas_relatorio) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
