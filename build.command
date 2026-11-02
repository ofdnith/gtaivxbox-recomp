#!/bin/zsh
# Ponto de entrada no Mac: duplo clique no Finder. Mostra cada etapa com barra de progresso e tempo.
# Hoje (M0): instala o que faltar pelo Homebrew, baixa as duas bases fixadas, aplica os patches,
# compila os dois recompiladores e roda o teste de fumaça. Os marcos seguintes entram aqui.
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
inicio=$SECONDS
bash tools/setup.sh "$@" || { echo; echo "O build falhou. Deixe esta janela aberta e avise o Claude."; exit 1; }
echo; echo "Terminado em $(( (SECONDS - inicio) / 60 )) min."; exit 0
