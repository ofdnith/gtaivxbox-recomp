#!/usr/bin/env python3
"""Lista e extrai arquivos de pacotes RPF2 do GTA IV (Xbox 360).

Código nosso. O índice (TOC) do RPF2 é cifrado com AES-256-ECB (16 passadas). A chave
NÃO vem neste repositório: é lida em tempo de execução de um arquivo local
(--chave, padrão third_party/libertyrecomp/LibertyRecompLib/aes_key.bin) e nunca copiada.
A saída deve ficar em local/ (ignorada pelo git).

Uso:
  rpf.py PACOTE.rpf --listar [--filtro REGEX]
  rpf.py PACOTE.rpf --extrair DESTINO [--filtro REGEX]
  rpf.py PACOTE.rpf --trocar text/american.gxt=NOVO.gxt --saida NOVO.rpf
"""
import argparse
import os
import re
import struct
import sys
import zlib

RAIZ = os.environ.get("GTAIV_RAIZ", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CHAVE_PADRAO = os.path.join(RAIZ, "third_party/libertyrecomp/LibertyRecompLib/aes_key.bin")


def _aes(dados, chave, cifrar):
    from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
    n = len(dados) // 16 * 16
    corpo = dados[:n]
    for _ in range(16):
        c = Cipher(algorithms.AES(chave), modes.ECB())
        op = c.encryptor() if cifrar else c.decryptor()
        corpo = op.update(corpo) + op.finalize()
    return corpo + dados[n:]


def decifrar(dados, chave):
    return _aes(dados, chave, False)


def cifrar(dados, chave):
    return _aes(dados, chave, True)


class Rpf2:
    def __init__(self, caminho, chave_arq=CHAVE_PADRAO):
        self.caminho = caminho
        with open(caminho, "rb") as f:
            magia, toc_tam, n, _, cifrado = struct.unpack("<4sIIII", f.read(20))
            if magia != b"RPF2":
                raise SystemExit(f"{caminho}: não é RPF2 ({magia!r})")
            f.seek(0x800)
            toc = f.read(toc_tam)
        self.cifrado = cifrado
        self.chave = None
        if cifrado:
            with open(chave_arq, "rb") as k:
                self.chave = k.read(32)
            toc = decifrar(toc, self.chave)
        self.toc = toc
        self.entradas = [struct.unpack_from("<IIII", toc, i * 16) for i in range(n)]
        self.nomes = toc[n * 16:]
        self.arquivos = []
        self._andar(0, "")

    def _nome(self, deslocamento):
        fim = self.nomes.index(b"\0", deslocamento)
        return self.nomes[deslocamento:fim].decode("latin-1")

    def _andar(self, indice, caminho):
        nome_off, w1, w2, w3 = self.entradas[indice]
        if w2 & 0x80000000:  # diretório: w2 = 0x80000000 | primeiro filho, w3 = quantidade
            base = caminho if indice == 0 else f"{caminho}/{self._nome(nome_off)}".lstrip("/")
            primeiro = w2 & 0x7FFFFFFF
            for filho in range(primeiro, primeiro + w3):
                self._andar(filho, base)
        else:
            nome = f"{caminho}/{self._nome(nome_off)}".lstrip("/")
            recurso = (w2 & 0xFF) != 0
            self.arquivos.append({
                "indice": indice,
                "nome": nome,
                "tamanho": w1,                     # tamanho descomprimido
                "offset": w2 & 0x7FFFFF00,
                "no_pacote": w3 & 0x3FFFFFFF,
                "comprimido": bool(w3 & 0x40000000),
                "recurso": recurso,
            })

    def ler(self, entrada):
        with open(self.caminho, "rb") as f:
            f.seek(entrada["offset"])
            bruto = f.read(entrada["no_pacote"])
        if entrada["comprimido"] and not entrada["recurso"]:
            try:
                return zlib.decompress(bruto)
            except zlib.error:
                return zlib.decompress(bruto, -15)
        return bruto


def trocar(origem, trocas, saida, chave_arq=CHAVE_PADRAO):
    """Grava em `saida` uma cópia de `origem` com os arquivos de `trocas` ({nome: bytes})
    substituídos. Os dados novos vão para o fim (alinhados a 2048 bytes, sem compressão);
    só as entradas trocadas do índice mudam, e o índice é cifrado de novo."""
    import shutil
    pacote = Rpf2(origem, chave_arq)
    por_nome = {e["nome"]: e for e in pacote.arquivos}
    toc = bytearray(pacote.toc)
    shutil.copyfile(origem, saida)
    with open(saida, "r+b") as f:
        for nome, dados in trocas.items():
            e = por_nome[nome]
            if e["recurso"]:
                raise SystemExit(f"{nome}: troca de recurso não suportada")
            f.seek(0, 2)
            fim = (f.tell() + 2047) // 2048 * 2048
            f.write(b"\0" * (fim - f.tell()))
            f.write(dados)
            nome_off, _, w2, _ = pacote.entradas[e["indice"]]
            struct.pack_into("<IIII", toc, e["indice"] * 16,
                             nome_off, len(dados), fim | (w2 & 0xFF), len(dados))
        f.seek(0, 2)
        resto = f.tell() % 2048
        if resto:
            f.write(b"\0" * (2048 - resto))
        f.seek(0x800)
        f.write(cifrar(bytes(toc), pacote.chave) if pacote.cifrado else bytes(toc))
    # Confere lendo de volta.
    novo = Rpf2(saida, chave_arq)
    lidos = {e["nome"]: e for e in novo.arquivos}
    for nome, dados in trocas.items():
        if novo.ler(lidos[nome]) != dados:
            raise SystemExit(f"{nome}: conferência falhou")
    for e in pacote.arquivos:
        if e["nome"] not in trocas and lidos[e["nome"]]["offset"] != e["offset"]:
            raise SystemExit(f"{e['nome']}: entrada alterada sem querer")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("pacote")
    ap.add_argument("--chave", default=CHAVE_PADRAO)
    ap.add_argument("--listar", action="store_true")
    ap.add_argument("--extrair", metavar="DESTINO")
    ap.add_argument("--filtro", default=".")
    ap.add_argument("--trocar", action="append", default=[], metavar="NOME=ARQUIVO")
    ap.add_argument("--saida")
    a = ap.parse_args()
    if a.trocar:
        trocas = {}
        for t in a.trocar:
            nome, arq = t.split("=", 1)
            trocas[nome] = open(arq, "rb").read()
        trocar(a.pacote, trocas, a.saida, a.chave)
        print(f"{len(trocas)} arquivo(s) trocado(s) → {a.saida}")
        return
    pacote = Rpf2(a.pacote, a.chave)
    filtro = re.compile(a.filtro, re.I)
    escolhidos = [e for e in pacote.arquivos if filtro.search(e["nome"])]
    if a.listar or not a.extrair:
        for e in escolhidos:
            marca = ("Z" if e["comprimido"] else "-") + ("R" if e["recurso"] else "-")
            print(f"{e['tamanho']:>10} {e['no_pacote']:>10} {marca}  {e['nome']}")
        print(f"{len(escolhidos)} arquivos", file=sys.stderr)
        return
    for e in escolhidos:
        destino = os.path.join(a.extrair, *e["nome"].split("/"))
        os.makedirs(os.path.dirname(destino), exist_ok=True)
        with open(destino, "wb") as o:
            o.write(pacote.ler(e))
        print(e["nome"])


if __name__ == "__main__":
    main()
