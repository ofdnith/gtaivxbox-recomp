#!/bin/zsh
# Abre o app do GTA IV compilado pelo build.command e grava tudo em local/logs/:
#   app-<data>.log  saída do terminal
#   rex-<data>.log  log do runtime (no LibertyRecomp o log só existe com --diagnostics)
#   perf-<data>.csv tempo de cada quadro + cache de shaders/texturas (para achar travamentos)
# Argumentos extras vão para o app (ex.: --install para refazer a instalação).
cd "$(dirname "$0")"
APP="local/build/darwin-$(uname -m)/lr-rexglue/LibertyRecomp/Liberty Recompiled.app"
[ -d "$APP" ] || { echo "App não encontrado. Rode o build.command primeiro."; exit 1; }
mkdir -p local/logs
DATA=$(date +%Y%m%d-%H%M%S)
LOG="local/logs/app-$DATA.log"
REXLOG="$PWD/local/logs/rex-$DATA.log"
PERF="$PWD/local/logs/perf-$DATA.csv"
echo "Abrindo o app — saída em $LOG, log do runtime em local/logs/rex-$DATA.log"
"$APP/Contents/MacOS/Liberty Recompiled" --diagnostics --diagnostics_categories=logging,native-profiler \
  --log_file="$REXLOG" --log_level=info --perf_log_csv="$PERF" "$@" > "$LOG" 2>&1
rc=$?
echo "O app terminou com código $rc." | tee -a "$LOG"
tail -n 15 "$LOG"
[ -f "$REXLOG" ] && { echo "--- últimas linhas do runtime:"; tail -n 25 "$REXLOG"; }
exit 0
