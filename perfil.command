#!/bin/zsh
# Grava o desempenho do jogo com o Instruments (Time Profiler) para achar engasgos.
# Abre o jogo já gravando, por TEMPO segundos (padrão 90); jogue no trecho que engasga.
# No fim o jogo fecha sozinho e a gravação é exportada para local/logs/perfil-<data>/.
# Uso: duplo clique (ou ./perfil.command 120 para gravar 120 s)
cd "$(dirname "$0")"
TEMPO="${1:-90}"
APP="local/build/darwin-$(uname -m)/lr-rexglue/LibertyRecomp/Liberty Recompiled.app"
[ -d "$APP" ] || { echo "App não encontrado. Rode o build.command primeiro."; exit 1; }
if xcode-select -p 2>/dev/null | grep -q CommandLineTools && [ -d /Applications/Xcode.app/Contents/Developer ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
DIR="local/logs/perfil-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$DIR"
echo "Gravando ${TEMPO}s. O jogo vai abrir: vá até o trecho que engasga e jogue normalmente."
xcrun xctrace record --template 'Time Profiler' --time-limit "${TEMPO}s" \
  --output "$DIR/jogo.trace" --launch -- "$APP/Contents/MacOS/Liberty Recompiled" \
  > "$DIR/record.log" 2>&1
echo "Gravação terminada (código $?). Exportando…"
xcrun xctrace export --input "$DIR/jogo.trace" --toc > "$DIR/toc.xml" 2>> "$DIR/record.log"
xcrun xctrace export --input "$DIR/jogo.trace" \
  --xpath '/trace-toc/run[@number="1"]/data/table[@schema="time-profile"]' \
  > "$DIR/time-profile.xml" 2>> "$DIR/record.log"
ls -la "$DIR"
echo "Pronto. Avise o Claude."
exit 0
