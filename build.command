#!/bin/zsh
# Ponto de entrada no Mac: duplo clique no Finder. Mostra cada etapa com barra de progresso e tempo.
# 1) tools/setup.sh: instala o que faltar, baixa as bases fixadas, aplica patches, compila os
#    recompiladores e roda o teste de fumaça (M0)
# 2) tools/build.sh: confere o SHA-1 do seu disco e compila o app do LibertyRecomp
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
inicio=$SECONDS
bash tools/setup.sh "$@" || { echo; echo "O build falhou. Deixe esta janela aberta e avise o Claude."; exit 1; }
echo
bash tools/build.sh || { echo; echo "O build falhou. Deixe esta janela aberta e avise o Claude."; exit 1; }
echo; echo "Terminado em $(( (SECONDS - inicio) / 60 )) min."; exit 0
