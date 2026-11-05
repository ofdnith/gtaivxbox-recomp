#!/usr/bin/env python3
"""Lista e extrai arquivos de uma ISO de Xbox 360 (sistema de arquivos XDVDFS).

Código nosso (sem ferramentas de terceiros). Só lê a ISO; nunca altera.
A saída deve ficar em local/ (ignorada pelo git).

Uso:
  extract_iso.py ISO --listar [--filtro REGEX]
  extract_iso.py ISO --extrair DESTINO [--filtro REGEX]
"""
import argparse
import os
import re
import struct
import sys

SETOR = 2048
MAGIA = b"MICROSOFT*XBOX*MEDIA"
# Deslocamentos conhecidos da partição de jogo: XGD3, XGD2, XGD1, ISO "limpa".
PARTICOES = (0x2080000, 0xFD90000, 0x18300000, 0)


def achar_particao(f):
    for base in PARTICOES:
        f.seek(base + 32 * SETOR)
        if f.read(20) == MAGIA:
            return base
    raise SystemExit("XDVDFS não encontrado (ISO desconhecida)")


def ler_diretorio(f, base, setor, tamanho, caminho, saida):
    if tamanho == 0:
        return
    f.seek(base + setor * SETOR)
    dados = f.read(tamanho)
    pendentes = [0]
    vistos = set()
    while pendentes:
        pos = pendentes.pop() * 4
        if pos in vistos or pos + 14 > len(dados):
            continue
        vistos.add(pos)
        esq, dir_, sec, tam, attr, nlen = struct.unpack_from("<HHIIBB", dados, pos)
        if esq == 0xFFFF and dir_ == 0xFFFF:
            continue
        nome = dados[pos + 14:pos + 14 + nlen].decode("latin-1")
        if esq:
            pendentes.append(esq)
        if dir_:
            pendentes.append(dir_)
        cheio = f"{caminho}/{nome}" if caminho else nome
        if attr & 0x10:
            ler_diretorio(f, base, sec, tam, cheio, saida)
        else:
            saida.append((cheio, base + sec * SETOR, tam))


def listar(iso):
    with open(iso, "rb") as f:
        base = achar_particao(f)
        f.seek(base + 32 * SETOR + 20)
        raiz_setor, raiz_tam = struct.unpack("<II", f.read(8))
        arquivos = []
        ler_diretorio(f, base, raiz_setor, raiz_tam, "", arquivos)
    return sorted(arquivos)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("iso")
    ap.add_argument("--listar", action="store_true")
    ap.add_argument("--extrair", metavar="DESTINO")
    ap.add_argument("--filtro", default=".")
    a = ap.parse_args()
    filtro = re.compile(a.filtro, re.I)
    arquivos = [x for x in listar(a.iso) if filtro.search(x[0])]
    if a.listar or not a.extrair:
        for nome, _, tam in arquivos:
            print(f"{tam:>12}  {nome}")
        print(f"{len(arquivos)} arquivos, {sum(t for _, _, t in arquivos)} bytes", file=sys.stderr)
        return
    with open(a.iso, "rb") as f:
        for nome, pos, tam in arquivos:
            destino = os.path.join(a.extrair, *nome.split("/"))
            os.makedirs(os.path.dirname(destino), exist_ok=True)
            f.seek(pos)
            with open(destino, "wb") as o:
                restante = tam
                while restante:
                    bloco = f.read(min(restante, 1 << 20))
                    if not bloco:
                        raise SystemExit(f"ISO truncada em {nome}")
                    o.write(bloco)
                    restante -= len(bloco)
            print(f"{tam:>12}  {nome}")


if __name__ == "__main__":
    main()
