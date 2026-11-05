#!/bin/zsh
# Mede uma sessão de jogo: perfil de CPU (Instruments) + métricas do Mac e do jogo a cada 2 s.
# Abre o jogo já gravando por TEMPO segundos (padrão 300 = 5 min); jogue normalmente.
# Tudo vai para local/logs/perfil-<data>/:
#   hardware.txt        ficha do Mac (modelo, chip, memória, macOS, telas)
#   metricas.csv        a cada 2 s: CPU e memória do jogo, pressão de memória, swap, GPU, calor
#   rex.log             log do runtime (nível info)
#   jogo.trace          gravação do Instruments; toc.xml + tabelas exportadas em XML
#   instrumentos.txt    instrumentos disponíveis neste Xcode
# Uso: duplo clique (ou ./perfil.command 120 para gravar 120 s)
cd "$(dirname "$0")"
export LC_ALL=C   # ps/sysctl com ponto decimal (o macOS em pt-BR usa vírgula e quebra o CSV)
TEMPO="${1:-300}"
APP="local/build/darwin-$(uname -m)/lr-rexglue/LibertyRecomp/Liberty Recompiled.app"
EXE="$APP/Contents/MacOS/Liberty Recompiled"
[ -d "$APP" ] || { echo "App não encontrado. Rode o build.command primeiro."; exit 1; }
if xcode-select -p 2>/dev/null | grep -q CommandLineTools && [ -d /Applications/Xcode.app/Contents/Developer ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
DIR="$PWD/local/logs/perfil-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$DIR"

# --- Ficha do hardware (não inclui número de série) ---
{
  sw_vers
  echo "--- chip/memória"
  sysctl -n machdep.cpu.brand_string hw.memsize hw.ncpu hw.perflevel0.physicalcpu hw.perflevel1.physicalcpu 2>/dev/null
  system_profiler SPHardwareDataType 2>/dev/null | grep -vE "Serial|UUID|Provisioning"
  system_profiler SPDisplaysDataType 2>/dev/null
  echo "--- energia"; pmset -g batt
  echo "--- disco"; df -h "$HOME"
} > "$DIR/hardware.txt" 2>&1
xcrun xctrace list instruments > "$DIR/instrumentos.txt" 2>&1

# Instrumentos extras, só os que existirem neste Xcode. "Metal Application" e "GPU" ficaram de
# fora: com eles o Instruments levou tanto tempo para salvar 5 min que a gravação se perdeu.
EXTRA=()
for i in "Thermal State" "Hitches" "Activity Monitor"; do
  grep -qx "$i" "$DIR/instrumentos.txt" && EXTRA+=(--instrument "$i")
done
echo "Instrumentos extras: ${EXTRA[*]:-nenhum}" > "$DIR/record.log"

# --- Amostrador de métricas a cada 2 s, enquanto o jogo estiver aberto ---
amostrar() {
  local pid=""
  for _ in {1..60}; do pid=$(ps -axo pid=,comm= | awk '/MacOS\/Liberty Recompiled$/ {p=$1} END {print p}'); [ -n "$pid" ] && break; sleep 1; done
  [ -z "$pid" ] && return
  echo "t_s,jogo_cpu_pct,jogo_mem_mb,jogo_threads,mem_livre_pct,swap_usado_mb,gpu_uso_pct,gpu_mem_mb,limite_cpu_pct,estado_termico" > "$DIR/metricas.csv"
  local t0=$SECONDS
  while kill -0 "$pid" 2>/dev/null; do
    local ps_out cpu mem thr livre swap gpu gmem lim term
    ps_out=$(ps -o %cpu=,rss= -p "$pid"); cpu=${${=ps_out}[1]}; mem=$(( ${${=ps_out}[2]:-0} / 1024 ))
    thr=$(ps -M -p "$pid" 2>/dev/null | tail -n +2 | wc -l | tr -d ' ')
    livre=$(memory_pressure -Q 2>/dev/null | grep -oE '[0-9]+%' | tr -d '%')
    swap=$(sysctl -n vm.swapusage | grep -oE 'used = [0-9.]+M' | grep -oE '[0-9.]+')
    gpu=$(ioreg -r -d 1 -c IOAccelerator 2>/dev/null | grep -oE '"Device Utilization %"=[0-9]+' | head -1 | grep -oE '[0-9]+$')
    gmem=$(ioreg -r -d 1 -c IOAccelerator 2>/dev/null | grep -oE '"In use system memory"=[0-9]+' | head -1 | grep -oE '[0-9]+$')
    gmem=$(( ${gmem:-0} / 1048576 ))
    lim=$(pmset -g therm 2>/dev/null | grep -oE 'CPU_Speed_Limit[^0-9]*[0-9]+' | grep -oE '[0-9]+$')
    term=$(pmset -g therm 2>/dev/null | grep -iE 'thermal warning level|performance warning level' | grep -oE '[0-9]+|No [a-z ]+' | head -1)
    echo "$((SECONDS - t0)),$cpu,$mem,$thr,${livre},${swap},${gpu},${gmem},${lim:-100},${term// /_}" >> "$DIR/metricas.csv"
    sleep 2
  done
}
amostrar &
AMOSTRADOR=$!

TRADUCAO=()
[ -f local/traducao/saida/common.rpf ] && TRADUCAO+=(--gta4_text_override_dir="$PWD/local/traducao/saida")
echo "Gravando ${TEMPO}s. O jogo vai abrir: jogue normalmente (dirigir, andar, trocar de área)."
xcrun xctrace record --template 'Time Profiler' "${EXTRA[@]}" --time-limit "${TEMPO}s" \
  --output "$DIR/jogo.trace" --launch -- "$EXE" \
  --diagnostics --diagnostics_categories=logging --log_file="$DIR/rex.log" --log_level=info \
  --gta4_multiplayer_backend=offline "${TRADUCAO[@]}" >> "$DIR/record.log" 2>&1
echo "Gravação terminada (código $?). Exportando…"
wait $AMOSTRADOR 2>/dev/null

xcrun xctrace export --input "$DIR/jogo.trace" --toc > "$DIR/toc.xml" 2>> "$DIR/record.log"
for schema in $(grep -oE 'schema="[^"]+"' "$DIR/toc.xml" | sort -u | cut -d'"' -f2); do
  xcrun xctrace export --input "$DIR/jogo.trace" \
    --xpath "/trace-toc/run[@number=\"1\"]/data/table[@schema=\"$schema\"]" \
    > "$DIR/tabela-$schema.xml" 2>> "$DIR/record.log"
done
ls -la "$DIR"
echo "Pronto. Avise o Claude."
exit 0
