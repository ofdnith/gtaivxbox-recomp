#!/bin/zsh
# Tradução PT-BR do GTA IV, toda no Mac e offline (depois de baixar o modelo uma vez).
#  1. extrai os textos (american.gxt) da sua ISO e da TU8, com as nossas ferramentas;
#  2. baixa o modelo Argos Translate inglês→português (Brasil), ~100 MB, só na primeira vez;
#  3. traduz (retoma de onde parou se for interrompido) e monta os arquivos traduzidos.
# Tudo fica em local/ (fora do git). O jogo instalado não é alterado: o jogar.command passa
# --gta4_text_override_dir=local/traducao/saida e o LibertyRecomp (patch 0007) usa esses arquivos.
# Uso: duplo clique. Para testar só um pouco: ./traduzir.command 120  (traduz por 120 s)
cd "$(dirname "$0")"
LIMITE="${1:-0}"
ISO="jogo/Grand Theft Auto IV (USA) (En,Fr,De,Es,It).iso"
TU="jogo/Title Update 8 - Media ID 6AC07221/TU_1A581VI_000000K000000.0000000000205"
EXT=local/extraido
TRAD=local/traducao
SAIDA=$TRAD/saida
MODELO=local/modelos/en_pb
VENV=local/venv-traducao
URL_MODELO="https://argos-net.com/v1/translate-en_pb-1_9.argosmodel"
export GTAIV_TRADUCAO="$PWD/$TRAD"
set -e
t0=$SECONDS
etapa() { echo; echo "== $1  ($((SECONDS - t0)) s)"; }

etapa "1/6 Python (ambiente próprio em $VENV)"
PY=python3
for c in /opt/homebrew/bin/python3 /usr/local/bin/python3 /usr/bin/python3; do [ -x "$c" ] && { PY=$c; break; }; done
if [ ! -x "$VENV/bin/python" ]; then
  "$PY" -m venv "$VENV"
fi
"$VENV/bin/python" -m pip install -q --upgrade pip
"$VENV/bin/python" -m pip install -q ctranslate2 sentencepiece cryptography
P="$VENV/bin/python"

etapa "2/6 Extrair textos da ISO e da TU8 (bash tools/verificar_jogo.sh confere os SHA-1)"
bash tools/verificar_jogo.sh
mkdir -p "$EXT"
[ -f "$EXT/common.rpf" ] || "$P" tools/extract_iso.py "$ISO" --extrair "$EXT" --filtro '^common\.rpf$'
[ -f "$EXT/common/text/american.gxt" ] || "$P" tools/rpf.py "$EXT/common.rpf" --extrair "$EXT/common" --filtro '^text/american\.gxt$'
[ -f "$EXT/tu8/text/american.gxt" ] || "$P" tools/stfs.py "$TU" --extrair "$EXT/tu8" --filtro '^text/american\.gxt$'

etapa "3/6 Modelo de tradução"
if [ ! -f "$MODELO/sentencepiece.model" ]; then
  mkdir -p local/modelos
  if [ ! -f local/modelos/en_pb.argosmodel ]; then
    curl -fL --progress-bar -o local/modelos/en_pb.argosmodel.part "$URL_MODELO"
    mv -f local/modelos/en_pb.argosmodel.part local/modelos/en_pb.argosmodel
  fi
  "$P" - <<'EOF'
import os, zipfile, shutil
z = zipfile.ZipFile("local/modelos/en_pb.argosmodel")
destino = "local/modelos/en_pb"
os.makedirs(destino, exist_ok=True)
for nome in z.namelist():
    partes = nome.split("/", 1)
    if len(partes) < 2 or not partes[1] or nome.endswith("/"):
        continue
    alvo = os.path.join(destino, partes[1])
    os.makedirs(os.path.dirname(alvo), exist_ok=True)
    with z.open(nome) as a, open(alvo, "wb") as b:
        shutil.copyfileobj(a, b)
print("modelo pronto em", destino)
EOF
fi

etapa "4/6 Preparar lista de textos"
"$P" tools/traduzir.py preparar --gxt "$EXT/common/text/american.gxt" --gxt "$EXT/tu8/text/american.gxt"

etapa "5/6 Traduzir (pode levar dezenas de minutos; retoma se interrompido)"
set +e
"$P" tools/traduzir.py traduzir --modelo "$MODELO" --limite-s "$LIMITE"
falta=$?
set -e

etapa "6/6 Montar arquivos traduzidos em $SAIDA"
mkdir -p "$SAIDA"
"$P" tools/traduzir.py aplicar --gxt "$EXT/common/text/american.gxt" --saida "$TRAD/american.gxt"
"$P" tools/traduzir.py aplicar --gxt "$EXT/tu8/text/american.gxt" --saida "$SAIDA/update_american.gxt"
"$P" tools/rpf.py "$EXT/common.rpf" --trocar "text/american.gxt=$TRAD/american.gxt" --saida "$SAIDA/common.rpf.tmp"
mv -f "$SAIDA/common.rpf.tmp" "$SAIDA/common.rpf"
ls -la "$SAIDA"
echo
if [ "$falta" != 0 ]; then
  echo "Tradução parcial (o que falta continua em inglês). Rode de novo para continuar."
else
  echo "Tradução completa. Abra o jogo pelo jogar.command (idioma do jogo: English)."
fi
echo "Tempo total: $((SECONDS - t0)) s. Avise o Claude."
