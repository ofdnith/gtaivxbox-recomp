#!/usr/bin/env python3
"""Lê e grava arquivos de texto GXT do GTA IV (versão 4, 8 ou 16 bits por caractere).

Código nosso. Formato:
  u16 versão (4), u16 bits por caractere (8 = Latin-1, 16 = UTF-16LE)
  "TABL" u32 tamanho, N × (char[8] nome, u32 deslocamento)
  para cada tabela no deslocamento: (nome[8] se não for MAIN) "TKEY" u32 tamanho,
  M × (u32 deslocamento no TDAT, u32 hash da chave), "TDAT" u32 tamanho, strings com \\0.
A ordem das tabelas e das chaves (o jogo faz busca binária pelo hash) é preservada.

Uso:
  gxt.py ARQUIVO.gxt --json SAIDA.json      exporta {tabela: {hash_hex: texto}}
  gxt.py ARQUIVO.gxt --aplicar TRAD.json --saida NOVO.gxt
                                             troca os textos presentes em TRAD.json
  gxt.py ARQUIVO.gxt --ida-e-volta          confere que regravar dá o mesmo arquivo
"""
import argparse
import json
import struct
import sys


class Gxt:
    def __init__(self, dados):
        self.versao, self.bits = struct.unpack_from("<HH", dados, 0)
        self.tabelas = []  # [(nome, [(hash, texto)])]
        self.ordem = []
        # Variante de tabela única (textos extras das Title Updates): cabeçalho + TKEY + TDAT.
        self.unica = dados[4:8] == b"TKEY"
        if self.unica:
            indice = [("MAIN", 4)]
        elif dados[4:8] == b"TABL":
            n = struct.unpack_from("<I", dados, 8)[0] // 12
            indice = [(dados[12 + i * 12:20 + i * 12].rstrip(b"\0").decode("ascii"),
                       struct.unpack_from("<I", dados, 20 + i * 12)[0]) for i in range(n)]
        else:
            raise ValueError("não é GXT do GTA IV")
        for nome, off in indice:
            o = off if nome == "MAIN" else off + 8
            if dados[o:o + 4] != b"TKEY":
                raise ValueError(f"tabela {nome}: TKEY ausente")
            ks = struct.unpack_from("<I", dados, o + 4)[0]
            chaves = [struct.unpack_from("<II", dados, o + 8 + j * 8) for j in range(ks // 8)]
            t = o + 8 + ks
            if dados[t:t + 4] != b"TDAT":
                raise ValueError(f"tabela {nome}: TDAT ausente")
            ds = struct.unpack_from("<I", dados, t + 4)[0]
            tdat = dados[t + 8:t + 8 + ds]
            # Guarda a ordem original das strings no TDAT (difere da ordem das chaves).
            ordem = sorted(range(len(chaves)), key=lambda j: chaves[j][0])
            self.ordem.append(ordem)
            self.tabelas.append((nome, [(h, self._ler(tdat, so)) for so, h in chaves]))

    def _ler(self, tdat, so):
        if self.bits == 8:
            return tdat[so:tdat.index(b"\0", so)].decode("latin-1")
        fim = so
        while tdat[fim:fim + 2] != b"\0\0":
            fim += 2
        return tdat[so:fim].decode("utf-16le")

    def _codificar(self, texto):
        if self.bits == 8:
            return texto.encode("latin-1") + b"\0"
        return texto.encode("utf-16le") + b"\0\0"

    def gravar(self):
        cab = struct.pack("<HH", self.versao, self.bits)
        tabl_tam = len(self.tabelas) * 12
        corpo = b""
        indice = b""
        pos = 4 + (0 if self.unica else 8 + tabl_tam)
        for k, (nome, chaves) in enumerate(self.tabelas):
            posicoes = [0] * len(chaves)
            tdat = b""
            for j in self.ordem[k]:
                posicoes[j] = len(tdat)
                tdat += self._codificar(chaves[j][1])
            tkey = b"".join(struct.pack("<II", posicoes[j], h) for j, (h, _) in enumerate(chaves))
            bloco = b"" if nome == "MAIN" else nome.encode("ascii").ljust(8, b"\0")
            bloco += b"TKEY" + struct.pack("<I", len(tkey)) + tkey
            bloco += b"TDAT" + struct.pack("<I", len(tdat)) + tdat
            # Alinhamento de 4 bytes entre tabelas (não depois da última), como no original.
            while len(bloco) % 4 and k + 1 < len(self.tabelas):
                bloco += b"\0"
            indice += nome.encode("ascii").ljust(8, b"\0") + struct.pack("<I", pos)
            corpo += bloco
            pos += len(bloco)
        if self.unica:
            return cab + corpo
        return cab + b"TABL" + struct.pack("<I", tabl_tam) + indice + corpo

    def como_dict(self):
        return {nome: {f"{h:08X}": t for h, t in chaves} for nome, chaves in self.tabelas}

    def aplicar(self, traducoes):
        trocas = 0
        for i, (nome, chaves) in enumerate(self.tabelas):
            tab = traducoes.get(nome, {})
            novas = []
            for h, t in chaves:
                novo = tab.get(f"{h:08X}")
                if novo is not None and novo != t:
                    trocas += 1
                    t = novo
                novas.append((h, t))
            self.tabelas[i] = (nome, novas)
        return trocas


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("gxt")
    ap.add_argument("--json")
    ap.add_argument("--aplicar")
    ap.add_argument("--saida")
    ap.add_argument("--ida-e-volta", action="store_true")
    a = ap.parse_args()
    dados = open(a.gxt, "rb").read()
    g = Gxt(dados)
    if a.ida_e_volta:
        novo = g.gravar()
        print("idêntico" if novo == dados else f"diferente: {len(dados)} → {len(novo)} bytes")
        sys.exit(0 if novo == dados else 1)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(g.como_dict(), f, ensure_ascii=False, indent=0)
    if a.aplicar:
        trad = json.load(open(a.aplicar, encoding="utf-8"))
        n = g.aplicar(trad)
        open(a.saida, "wb").write(g.gravar())
        print(f"{n} textos trocados → {a.saida}")


if __name__ == "__main__":
    main()
