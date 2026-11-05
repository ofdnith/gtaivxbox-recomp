#!/usr/bin/env python3
"""Lista e extrai arquivos de pacotes STFS do Xbox 360 (CON/LIVE/PIRS: Title Updates, DLC).

Código nosso, só leitura. Suporta arquivos em blocos consecutivos (o caso das Title Updates);
arquivos fragmentados são recusados com erro. A saída deve ficar em local/.

Uso:
  stfs.py PACOTE --listar
  stfs.py PACOTE --extrair DESTINO [--filtro REGEX]
"""
import argparse
import os
import re
import struct
import sys

BLOCO = 0x1000


class Stfs:
    def __init__(self, caminho):
        self.caminho = caminho
        with open(caminho, "rb") as f:
            cab = f.read(0x400)
        if cab[:4] not in (b"CON ", b"LIVE", b"PIRS"):
            raise SystemExit(f"{caminho}: não é STFS")
        self.cab_tam = struct.unpack_from(">I", cab, 0x340)[0]
        separacao = cab[0x37B]
        tabela_blocos = struct.unpack_from("<H", cab, 0x37C)[0]
        tabela_inicio = int.from_bytes(cab[0x37E:0x381], "little")
        self.base = (self.cab_tam + 0xFFF) & ~0xFFF
        # O espaçamento das tabelas de hash depende do tipo de pacote; as descrições públicas
        # divergem, então testamos os dois e ficamos com o que dá um índice de arquivos válido.
        preferido = 0 if separacao & 1 else 1
        for self.desloc in (preferido, 1 - preferido):
            tabela = b"".join(self._bloco(tabela_inicio + i) for i in range(tabela_blocos))
            n = tabela[0x28] & 0x3F
            if n and all(32 <= c < 127 for c in tabela[:n]):
                break
        else:
            raise SystemExit(f"{caminho}: índice de arquivos do STFS não encontrado")
        self.entradas = []
        for i in range(0, len(tabela), 0x40):
            e = tabela[i:i + 0x40]
            flags = e[0x28]
            nlen = flags & 0x3F
            if nlen == 0:
                break
            self.entradas.append({
                "nome": e[:nlen].decode("latin-1"),
                "dir": bool(flags & 0x80),
                "consecutivo": bool(flags & 0x40),
                "blocos": int.from_bytes(e[0x29:0x2C], "little"),
                "inicio": int.from_bytes(e[0x2F:0x32], "little"),
                "pai": struct.unpack_from(">h", e, 0x32)[0],
                "tamanho": struct.unpack_from(">I", e, 0x34)[0],
            })
        for e in self.entradas:
            partes = [e["nome"]]
            p = e["pai"]
            while p != -1:
                partes.append(self.entradas[p]["nome"])
                p = self.entradas[p]["pai"]
            e["caminho"] = "/".join(reversed(partes))

    def _numero(self, b):
        n = b + (((b + 0xAA) // 0xAA) << self.desloc)
        if b >= 0xAA:
            n += ((b + 0x70E4) // 0x70E4) << self.desloc
            if b >= 0x70E4:
                n += ((b + 0x4AF768) // 0x4AF768) << self.desloc
        return n

    def _bloco(self, b):
        with open(self.caminho, "rb") as f:
            f.seek(self.base + self._numero(b) * BLOCO)
            return f.read(BLOCO)

    def ler(self, e):
        if not e["consecutivo"] and e["blocos"] > 1:
            raise SystemExit(f"{e['caminho']}: arquivo fragmentado, não suportado")
        dados = b"".join(self._bloco(e["inicio"] + i) for i in range(e["blocos"]))
        return dados[:e["tamanho"]]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("pacote")
    ap.add_argument("--listar", action="store_true")
    ap.add_argument("--extrair", metavar="DESTINO")
    ap.add_argument("--filtro", default=".")
    a = ap.parse_args()
    p = Stfs(a.pacote)
    filtro = re.compile(a.filtro, re.I)
    arquivos = [e for e in p.entradas if not e["dir"] and filtro.search(e["caminho"])]
    if a.listar or not a.extrair:
        for e in arquivos:
            print(f"{e['tamanho']:>10}  {e['caminho']}")
        return
    for e in arquivos:
        destino = os.path.join(a.extrair, *e["caminho"].split("/"))
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        with open(destino, "wb") as o:
            o.write(p.ler(e))
        print(e["caminho"])


if __name__ == "__main__":
    main()
