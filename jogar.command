#!/bin/zsh
# Abre o app do GTA IV compilado pelo build.command e grava a saída em local/logs/app-<data>.log.
# Argumentos extras vão para o app (ex.: --install para refazer a instalação).
cd "$(dirname "$0")"
APP="local/build/darwin-$(uname -m)/lr-rexglue/LibertyRecomp/Liberty Recompiled.app"
[ -d "$APP" ] || { echo "App não encontrado. Rode o build.command primeiro."; exit 1; }
mkdir -p local/logs
LOG="local/logs/app-$(date +%Y%m%d-%H%M%S).log"
echo "Abrindo $APP — saída em $LOG"
touch "$LOG.inicio"
"$APP/Contents/MacOS/Liberty Recompiled" "$@" > "$LOG" 2>&1
rc=$?
echo "O app terminou com código $rc." | tee -a "$LOG"
# O runtime grava o log de verdade em ~/Library/Application Support/<app>/logs: traz uma cópia
for f in $(find "$HOME/Library/Application Support" -maxdepth 3 -path '*/logs/*.log' -newer "$LOG.inicio" 2>/dev/null); do
  echo "--- $f" >> "$LOG"; cat "$f" >> "$LOG"
done
rm -f "$LOG.inicio"
tail -n 30 "$LOG"
exit 0
