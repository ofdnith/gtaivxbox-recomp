#!/usr/bin/env python3
"""Traduz os textos do GTA IV (GXT) do inglês para o português do Brasil, offline.

Modelo: Argos Translate en→pt_BR (pacote .argosmodel = modelo CTranslate2 + SentencePiece),
rodado direto com ctranslate2/sentencepiece, sem internet. Mesmo princípio do ndspkblack
(tools/traduzir_auto.py): glossário, proteção dos códigos de controle, cache retomável.

Tudo que sai daqui é derivado do jogo e fica em local/traducao/ (ignorada pelo git).

Etapas (cada uma pode ser rodada de novo; o cache evita retraduzir):
  traduzir.py preparar  --gxt american.gxt [--gxt update_american.gxt]
  traduzir.py traduzir  --modelo local/modelos/en_pb [--limite-s 160]
  traduzir.py aplicar   --gxt american.gxt --saida NOVO.gxt  (idem para cada arquivo)
"""
import argparse
import json
import os
import re
import sys
import time
import unicodedata

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import gxt  # noqa: E402

PASTA = os.environ.get("GTAIV_TRADUCAO", os.path.join(os.path.dirname(AQUI), "local", "traducao"))
CACHE = os.path.join(PASTA, "cache.json")          # {texto_en: texto_pt}
REVISAR = os.path.join(PASTA, "revisar.tsv")       # traduções que perderam códigos
CORRECOES = os.path.join(PASTA, "correcoes.json")  # {texto_en: texto_pt} revisado à mão; vence o cache
GLOSSARIO = os.path.join(AQUI, "..", "config", "glossario-ptbr.tsv")

# Códigos do GTA IV entre tils: ~n~ (quebra), ~s~/~r~/~b~… (cores), ~z~ (legenda),
# ~PAD_A~ / ~INPUT_…~ (botões), ~1~ (número), ~a~ (texto inserido) etc.
CODIGO = re.compile(r"~[^~\s]{0,40}~")
BORDAS = re.compile(r"((?:\s|~[^~\s]{0,40}~)*)(.*?)((?:\s|~[^~\s]{0,40}~)*)", re.S)

# Caracteres que a fonte do jogo desenha (common/data/fonts.dat, seção [MAP]).
# Não tem ã/õ: viram â/ô (v1). Qualquer outro fora da fonte perde o acento.
FONTE = set(chr(c) for c in range(32, 127)) | set(
    "¡°¿ÀÁÂÄÆÇÈÉÊËÌÍÎÏÑÒÓÔÖÙÚÛÜßàáâäæçèéêëìíîïñòóôöùúûü©®™")
SUBSTITUI = {"ã": "â", "õ": "ô", "Ã": "Â", "Õ": "Ô", "“": '"', "”": '"', "‘": "'", "’": "'",
             "–": "-", "—": "-", "…": "..."}


def para_fonte(texto):
    saida = []
    for ch in texto:
        ch = SUBSTITUI.get(ch, ch)
        if ch not in FONTE:
            ch = "".join(c for c in unicodedata.normalize("NFD", ch)
                         if unicodedata.category(c) != "Mn")
            ch = "".join(c for c in ch if c in FONTE)
        saida.append(ch)
    return "".join(saida)


def deve_traduzir(texto):
    if texto.lstrip().lower().startswith("zit!"):  # nomes de músicas e artistas (app ZiT!)
        return False
    sem_codigo = CODIGO.sub(" ", texto)
    if not re.search(r"[a-z]{2}", sem_codigo):   # IDs (EC1_B_WA), números, só códigos
        return False
    if re.fullmatch(r"[A-Za-z0-9_]+", sem_codigo.strip()) and "_" in sem_codigo:
        return False
    return True


def carregar_glossario():
    """TSV: termo_en<TAB>termo_pt (vazio = manter como está). Linhas com # são comentário."""
    termos = []
    if os.path.exists(GLOSSARIO):
        for linha in open(GLOSSARIO, encoding="utf-8"):
            if not linha.strip() or linha.startswith("#"):
                continue
            en, _, pt = linha.rstrip("\n").partition("\t")
            termos.append((en, pt or en))
    termos.sort(key=lambda t: -len(t[0]))
    return termos


def proteger(texto, glossario):
    """Troca códigos e termos do glossário por marcadores que o modelo preserva."""
    guardados = []

    def marca(valor):
        guardados.append(valor)
        return f"X{len(guardados)}X"

    texto = CODIGO.sub(lambda m: marca(m.group(0)), texto)
    for en, pt in glossario:
        texto = re.sub(rf"\b{re.escape(en)}\b", lambda m, pt=pt: marca(pt), texto)
    return texto, guardados


def restaurar(texto, guardados):
    for i in range(len(guardados), 0, -1):
        texto = re.sub(rf"X ?{i} ?X", lambda m, v=guardados[i - 1]: v, texto, count=1)
    return re.sub(r"  +", " ", texto).strip()


def ok(texto, guardados):
    return not re.search(r"X\s?\d+\s?X", texto) and all(
        texto.count(g) >= 1 for g in guardados if g.startswith("~"))


# ---------------------------------------------------------------- etapas

def preparar(arquivos):
    os.makedirs(PASTA, exist_ok=True)
    cache = json.load(open(CACHE, encoding="utf-8")) if os.path.exists(CACHE) else {}
    novos = 0
    for arq in arquivos:
        g = gxt.Gxt(open(arq, "rb").read())
        for _, chaves in g.tabelas:
            for _, texto in chaves:
                if deve_traduzir(texto) and texto not in cache:
                    cache[texto] = None
                    novos += 1
    salvar(cache)
    total = len(cache)
    feitos = sum(1 for v in cache.values() if v is not None)
    print(f"{total} textos únicos ({novos} novos), {feitos} já traduzidos")


def salvar(cache):
    tmp = CACHE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(cache, f, ensure_ascii=False, indent=0)
    os.replace(tmp, CACHE)


def frases(texto):
    """Divide por ~n~ e por frase: com várias frases juntas o modelo costuma pular algumas."""
    saida = []
    for p in re.split(r"(~n~|<br\s*/?>)", texto):
        if re.fullmatch(r"~n~|<br\s*/?>", p):
            saida.append(p)
        else:
            saida.extend(re.split(r"(?<=[.!?])(\s+)(?=[\"'(\[A-Z0-9~¡¿])", p))
    return [x for x in saida if x]


def traduzir(modelo, limite_s, lote):
    import ctranslate2
    import sentencepiece
    sp = sentencepiece.SentencePieceProcessor(model_file=os.path.join(modelo, "sentencepiece.model"))
    tr = ctranslate2.Translator(os.path.join(modelo, "model"), device="cpu", compute_type="int8",
                                intra_threads=os.cpu_count() or 4)
    glossario = carregar_glossario()
    cache = json.load(open(CACHE, encoding="utf-8"))
    pendentes = [t for t, v in cache.items() if v is None]
    print(f"{len(pendentes)} textos pendentes", flush=True)
    inicio = time.time()
    revisar = []
    feitos = 0
    for i in range(0, len(pendentes), lote):
        if limite_s and time.time() - inicio > limite_s:
            break
        grupo = pendentes[i:i + lote]
        # Cada texto vira pedaços; traduz todos os pedaços do lote de uma vez.
        pecas, mapa = [], []
        for t in grupo:
            itens = []
            for p in frases(t):
                if re.fullmatch(r"~n~|<br\s*/?>", p) or not re.search(r"[A-Za-z]", CODIGO.sub("", p)):
                    itens.append(("fixo", p))
                    continue
                # Códigos e espaços no começo/fim (~z~, ~s~ …) ficam de fora da tradução.
                m = BORDAS.fullmatch(p)
                antes, miolo, depois = m.group(1), m.group(2), m.group(3)
                prot, guard = proteger(miolo, glossario)
                itens.append(("trad", len(pecas), guard, antes, depois))
                pecas.append(prot)
            mapa.append(itens)
        res = tr.translate_batch([sp.encode(p, out_type=str) for p in pecas], beam_size=2,
                                 max_decoding_length=384, max_batch_size=64)
        # O vocabulário de saída do modelo não é o do SentencePiece de entrada: sp.decode deixa
        # "▁" no texto (e o filtro da fonte apagava, colando as palavras). Junta à mão.
        saidas = ["".join(r.hypotheses[0]).replace("\u2581", " ").strip() for r in res]
        for t, itens in zip(grupo, mapa):
            montado, problema = [], False
            for item in itens:
                if item[0] == "fixo":
                    montado.append(item[1])
                    continue
                _, k, guard, ie, fe = item
                txt = restaurar(saidas[k], guard)
                # O modelo põe ponto final em rótulos curtos ("Shotgun" → "Espingarda.").
                orig = pecas[k].rstrip()
                if txt.endswith(".") and not txt.endswith("..") and not orig.endswith((".", "!", "?", ":")):
                    txt = txt[:-1]
                if not ok(txt, guard):
                    problema = True
                montado.append(ie + txt + fe)
            final = para_fonte("".join(montado))
            if problema:
                revisar.append((t, final))
            cache[t] = final
            feitos += 1
        salvar(cache)
        taxa = feitos / max(time.time() - inicio, 1e-6)
        faltam = len(pendentes) - feitos
        print(f"{feitos}/{len(pendentes)}  {taxa:.1f} textos/s  faltam ~{faltam / max(taxa, 1e-6) / 60:.0f} min",
              flush=True)
    if revisar:
        with open(REVISAR, "a", encoding="utf-8") as f:
            for en, pt in revisar:
                f.write(f"{en}\t{pt}\n")
    restante = sum(1 for v in cache.values() if v is None)
    print(f"pronto nesta rodada: {feitos}; faltam {restante}; para revisar: {len(revisar)}")
    return restante


def aplicar(arq, saida, base=None):
    """Grava `saida` com os textos de `arq` em português.

    Com `base` (o american.gxt), `arq` é o GXT de outro idioma (o italiano, cujo lugar a
    tradução ocupa): cada chave recebe o português do texto inglês da mesma chave; texto que
    não se traduz (IDs, músicas) fica como no inglês; chave que só existe em `arq` fica como está.
    """
    cache = json.load(open(CACHE, encoding="utf-8"))
    if os.path.exists(CORRECOES):
        correcoes = json.load(open(CORRECOES, encoding="utf-8"))
        cache.update({en: para_fonte(pt) for en, pt in correcoes.items()})
    g = gxt.Gxt(open(arq, "rb").read())
    ingles = {}
    if base:
        b = gxt.Gxt(open(base, "rb").read())
        ingles = {nome: dict(chaves) for nome, chaves in b.tabelas}
    trocas = {}
    sem = 0
    for nome, chaves in g.tabelas:
        tab = {}
        for h, texto in chaves:
            origem = ingles.get(nome, {}).get(h, texto) if base else texto
            pt = cache.get(origem) if deve_traduzir(origem) else None
            if pt:
                tab[f"{h:08X}"] = pt
            else:
                if deve_traduzir(origem):
                    sem += 1
                if base and origem is not texto:
                    tab[f"{h:08X}"] = origem
        trocas[nome] = tab
    n = g.aplicar(trocas)
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    open(saida, "wb").write(g.gravar())
    print(f"{arq}: {n} textos trocados, {sem} sem tradução → {saida}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("etapa", choices=["preparar", "traduzir", "aplicar"])
    ap.add_argument("--gxt", action="append", default=[])
    ap.add_argument("--saida")
    ap.add_argument("--base", help="american.gxt de referência ao gravar o GXT de outro idioma")
    ap.add_argument("--modelo")
    ap.add_argument("--limite-s", type=float, default=0, help="para depois de N s (0 = sem limite)")
    ap.add_argument("--lote", type=int, default=48)
    a = ap.parse_args()
    if a.etapa == "preparar":
        preparar(a.gxt)
    elif a.etapa == "traduzir":
        sys.exit(1 if traduzir(a.modelo, a.limite_s, a.lote) else 0)
    else:
        aplicar(a.gxt[0], a.saida, a.base)


if __name__ == "__main__":
    main()
