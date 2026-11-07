#!/usr/bin/env python3
"""Resume as linhas `gta4-metal-tempo` (patch 0012) de um log do LibertyRecomp.

Uso: python3 tools/tempo_do_log.py local/logs/rex-AAAAMMDD-HHMMSS.log [--min-draws N]

Cada linha cobre 60 quadros. Janelas com poucos draws (menus, telas de carregamento) ficam de
fora por padrão (--min-draws 500), para o resumo falar só do jogo andando.
"""
import argparse
import re
import statistics
import sys

CAMPOS = ("fps", "quadro-ms", "pior-ms", "draws", "passes", "submit-ms", "draw-ms", "encode-ms",
          "us-por-draw")


def ler(caminho):
    linhas = []
    with open(caminho, encoding="utf-8", errors="replace") as f:
        for linha in f:
            if "gta4-metal-tempo:" not in linha:
                continue
            valores = {}
            for campo in CAMPOS:
                m = re.search(r"(?:^|\s)" + re.escape(campo) + r"=([0-9.]+)", linha)
                if m:
                    valores[campo] = float(m.group(1))
            if len(valores) == len(CAMPOS):
                linhas.append(valores)
    return linhas


def pct(valores, p):
    ordenados = sorted(valores)
    return ordenados[min(len(ordenados) - 1, int(round(p / 100 * (len(ordenados) - 1))))]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("log")
    ap.add_argument("--min-draws", type=float, default=500)
    a = ap.parse_args()
    todas = ler(a.log)
    jogo = [l for l in todas if l["draws"] >= a.min_draws]
    print(f"janelas de 60 quadros: {len(todas)} no log, {len(jogo)} com >= {a.min_draws:.0f} draws")
    if not jogo:
        sys.exit("sem janelas de jogo (o log é anterior ao patch 0012?)")
    fps = [l["fps"] for l in jogo]
    print(f"FPS: mediana {statistics.median(fps):.1f} | pior janela {min(fps):.1f} | "
          f"melhor {max(fps):.1f}")
    print(f"pior quadro (ms): mediana {statistics.median(l['pior-ms'] for l in jogo):.1f} | "
          f"p95 {pct([l['pior-ms'] for l in jogo], 95):.1f}")
    for campo in ("draws", "passes", "us-por-draw"):
        print(f"{campo}: mediana {statistics.median(l[campo] for l in jogo):.2f}")
    quadro = statistics.median(l["quadro-ms"] for l in jogo)
    submit = statistics.median(l["submit-ms"] for l in jogo)
    draw = statistics.median(l["draw-ms"] for l in jogo)
    encode = statistics.median(l["encode-ms"] for l in jogo)
    print(f"por quadro (ms, medianas): quadro {quadro:.2f} | submit {submit:.2f} | "
          f"draw {draw:.2f} | encode {encode:.2f}")
    print(f"fração do quadro na tradução para Metal (submit): {submit / quadro * 100:.0f}%")
    print(f"fração do quadro que só fala com o Metal (encode, candidata à Fase 3): "
          f"{encode / quadro * 100:.0f}%")


if __name__ == "__main__":
    main()
