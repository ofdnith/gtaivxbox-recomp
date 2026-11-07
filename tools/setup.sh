#!/usr/bin/env bash
# M0: baixa as duas bases fixadas por commit, aplica os patches e compila os dois recompiladores.
#   Base A: LibertyRecomp (SDK rexglue próprio, com backend Metal para o GTA IV)
#   Base B: port GTA IV de luisxl15 sobre o SDK rexglue-skate3 (plano B e oráculo)
# Não usa nada do jogo. Roda no macOS (Apple Silicon) e no Linux. Rodar de novo é seguro.
# Uso: tools/setup.sh [--so-baixar]
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; export RAIZ
source "$RAIZ/tools/progresso.sh"

# ---- Versões fixadas (mudar só de propósito, num marco próprio) ----
LR_URL=https://github.com/OZORDI/LibertyRecomp
LR_COMMIT=1922957d9f5a09acf0af12b918c43a910b3a13a5
PORT_URL=https://github.com/luisxl15/GTA-IV-RECOMP-XBOX-360
PORT_COMMIT=6c9ca0b10299b36cb75f587cdaba3751914ec693
SKATE_URL=https://github.com/mchughalex/rexglue-skate3
SKATE_COMMIT=7eb0faf7787f5e01333c228b8e3f03c32f7295ea   # branch skate3-sdk-clean
# Só no Mac: o DXC 1.8 que vem no XenosRecomp trava (SEGV) ao gerar SPIR-V dos shaders Bink do GTA IV,
# e não existe binário oficial do DXC para macOS. Compilamos a versão oficial da Microsoft.
DXC_URL=https://github.com/microsoft/DirectXShaderCompiler
DXC_COMMIT=21d28f727ad395b59394815ef76012e432f7e4e5   # tag v1.9.2602

TP="$RAIZ/third_party"
SO="$(uname -s | tr A-Z a-z)"; ARQ="$(uname -m)"
BUILD="$RAIZ/local/build/$SO-$ARQ"
JOBS="$( (command -v nproc >/dev/null && nproc) || sysctl -n hw.ncpu 2>/dev/null || echo 4)"
# Pouca memória (Air de 8 GB, VM): no máximo 4 compilações ao mesmo tempo.
[ "$JOBS" -gt 4 ] && JOBS=4
RESULTADO="$RAIZ/local/m0-resultado.txt"
TOTAL=8

case "$ARQ" in
  x86_64) MARCH="-march=x86-64-v3" ;;
  arm64|aarch64) MARCH="-march=armv8-a" ;;
  *) MARCH="" ;;
esac

# Etapas rodam em subprocesso: variáveis não voltam. Cada etapa que compila chama isto.
compilador() {
  if [ "$SO" = darwin ]; then
    for b in /opt/homebrew/bin /usr/local/bin; do [ -d $b ] && PATH="$b:$PATH"; done
    CC="$(brew --prefix llvm 2>/dev/null)/bin/clang"; CXX="${CC}++"
  else CC=clang; CXX=clang++; fi
}

# Metal: o compilador `metal` vem do Xcode completo (no Xcode 26, como componente "Metal Toolchain").
# Se o xcode-select aponta para as Command Line Tools e o Xcode existe, usa o Xcode sem precisar de sudo.
if [ "$SO" = darwin ] && xcode-select -p 2>/dev/null | grep -q CommandLineTools; then
  for x in /Applications/Xcode.app /Applications/Xcode-beta.app; do
    [ -d "$x/Contents/Developer" ] && { export DEVELOPER_DIR="$x/Contents/Developer"; break; }
  done
fi
metal_ok() { xcrun --sdk macosx --find metal >/dev/null 2>&1 && xcrun --sdk macosx metal --version >/dev/null 2>&1; }
metal() {
  echo "Ferramentas da Apple: ${DEVELOPER_DIR:-$(xcode-select -p)}"
  metal_ok && { xcrun --sdk macosx metal --version | head -1; return; }
  case "${DEVELOPER_DIR:-$(xcode-select -p)}" in
    *CommandLineTools*) echo "O compilador Metal precisa do Xcode completo (App Store). Instale o Xcode e rode de novo."; exit 1 ;;
  esac
  echo "Baixando o componente Metal Toolchain do Xcode…"
  xcodebuild -downloadComponent MetalToolchain
  metal_ok || { echo "metal continua indisponível: abra o Xcode → Settings → Components e instale o Metal Toolchain"; exit 1; }
  xcrun --sdk macosx metal --version | head -1
}

versao_ok() {  # versao_ok <tem> <precisa>  (compara x.y.z)
  [ "$(printf '%s\n%s\n' "$2" "$1" | sort -t. -k1,1n -k2,2n -k3,3n | head -1)" = "$2" ]
}

prerequisitos() {
  if [ "$SO" = darwin ]; then
    for b in /opt/homebrew/bin /usr/local/bin; do [ -d $b ] && PATH="$b:$PATH"; done
    local mac; mac=$(sw_vers -productVersion); echo "macOS $mac"
    xcode-select -p >/dev/null 2>&1 || { echo "falta o Xcode (ou as Command Line Tools)"; exit 1; }
    echo "SDK do macOS: $(xcrun --sdk macosx --show-sdk-version)"
    metal
    versao_ok "$mac" 26.0 || echo "AVISO: o app do LibertyRecomp exige macOS 26; aqui só os recompiladores serão testados"
    command -v brew >/dev/null || { echo "falta o Homebrew (https://brew.sh)"; exit 1; }
    local faltam=""
    # Lista do docs/BUILDING.md do LibertyRecomp + spirv-cross/glslang (passes Metal do SDK)
    for p in cmake ninja pkg-config llvm openssl@3 vulkan-loader spirv-cross glslang spirv-tools; do brew list "$p" >/dev/null 2>&1 || faltam="$faltam $p"; done
    [ -z "$faltam" ] || brew install $faltam
  fi
  compilador
  for c in git cmake ninja python3 "$CC" "$CXX"; do command -v "$c" >/dev/null || { echo "falta: $c"; exit 1; }; done
  local vc vk; vc=$(cmake --version | head -1 | awk '{print $3}'); vk=$("$CC" -dumpversion)
  echo "cmake $vc · clang $vk · $JOBS núcleos"
  versao_ok "$vc" 3.25.0 || { echo "cmake 3.25 ou mais novo é necessário"; exit 1; }
  versao_ok "$vk" 18.0.0 || { echo "clang 18 ou mais novo é necessário"; exit 1; }
}

baixar() {  # baixar <pasta> <url> <commit>  (só o commit, sem histórico)
  local dir="$TP/$1"
  if [ -d "$dir/.git" ] && [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null)" = "$3" ]; then
    echo "$1 já no commit $3"; return; fi
  rm -rf "$dir"; mkdir -p "$TP"; git init -q "$dir"; git -C "$dir" remote add origin "$2"
  git -C "$dir" fetch -q --depth 1 origin "$3"; git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
  echo "ok $1 @ $3"
}

submodulos() {  # submodulos <pasta> <padrão-de-caminho...>  (só os necessários, rasos, um a um)
  local repo="$1" dir="$TP/$1"; shift
  local caminhos="" p c fixo sub n=0
  for p in "$@"; do
    caminhos="$caminhos $(git -C "$dir" config -f .gitmodules --get-regexp '\.path$' | awk '{print $2}' | grep -E "$p" || true)"
  done
  git -C "$dir" submodule init $caminhos >/dev/null
  for c in $caminhos; do
    fixo=$(git -C "$dir" ls-tree HEAD "$c" | awk '{print $3}')
    [ "$(git -C "$dir/$c" rev-parse HEAD 2>/dev/null)" = "$fixo" ] && { n=$((n + 1)); continue; }
    # Commit registrado que sumiu do repositório de origem: troca documentada em config/
    sub=$(awk -v r="$repo" -v c="$c" -v f="$fixo" '$1==r && $2==c && $3==f {print $4}' "$RAIZ/config/submodulos-substitutos.txt")
    if [ -n "$sub" ]; then
      echo "substituto: $c $fixo → $sub (config/submodulos-substitutos.txt)"
      git -C "$dir" config "submodule.$c.update" none
      if [ ! -e "$dir/$c/.git" ]; then rm -rf "$dir/$c"; git clone -q --no-checkout "$(git -C "$dir" config "submodule.$c.url")" "$dir/$c"; fi
      git -C "$dir/$c" fetch -q --depth 1 origin "$sub" && git -C "$dir/$c" -c advice.detachedHead=false checkout -q "$sub"
    else
      git -C "$dir" submodule update --depth 1 -- "$c" 2>&1 | grep -E "error|fatal" || true
    fi
    [ "$(git -C "$dir/$c" rev-parse HEAD 2>/dev/null)" = "${sub:-$fixo}" ] || { echo "ERRO: $c não ficou no commit ${sub:-$fixo}"; exit 1; }
    n=$((n + 1))
  done
  echo "submódulos de $repo no commit certo: $n"
}

baixar_tudo() {
  echo "PROGRESSO 0/4"; baixar libertyrecomp "$LR_URL" "$LR_COMMIT"
  echo "PROGRESSO 1/4"
  # Só o SDK rexglue embutido (recompilador + runtime). No Mac, também o MoltenVK que o app empacota.
  # O resto (LLVM, PS4, Switch, DLSS, FidelityFX, ghidra...) não é usado.
  # No Mac, também XenosRecomp (com os submódulos dele: dxc-bin etc.), exigido pelo SDK ao montar os passes Metal.
  if [ "$SO" = darwin ]; then
    submodulos libertyrecomp '^glue/rexglue-sdk-main/thirdparty/' '^thirdparty/MoltenVK/' '^tools/XenosRecomp$' '^thirdparty/plume$'
    submodulos libertyrecomp/tools/XenosRecomp '.'
    # O MoltenVK do app usa os cabeçalhos Vulkan que vêm dentro do plume
    submodulos libertyrecomp/thirdparty/plume '^contrib/Vulkan-Headers$'
    baixar dxc "$DXC_URL" "$DXC_COMMIT"
    submodulos dxc '^external/(SPIRV-Headers|SPIRV-Tools|DirectX-Headers)$'
  else submodulos libertyrecomp '^glue/rexglue-sdk-main/thirdparty/'; fi
  echo "PROGRESSO 2/4"; baixar gta4-rexglue "$PORT_URL" "$PORT_COMMIT"
  echo "PROGRESSO 3/4"; baixar rexglue-skate3 "$SKATE_URL" "$SKATE_COMMIT"; submodulos rexglue-skate3 '.'
  echo "PROGRESSO 4/4"
}

aplicar() {  # aplicar <repo> <patch>  (idempotente)
  # Registro em <repo>/.patches-aplicados (SHA-1 de cada patch): patches empilhados no mesmo trecho
  # (ex.: 0011 dentro do bloco do 0010) fazem a checagem reversa do anterior falhar depois.
  local reg="$1/.patches-aplicados" sha; sha=$(git hash-object "$2")
  if [ -f "$reg" ] && grep -qx "$sha $(basename "$2")" "$reg"; then echo "já aplicado: $(basename "$2")"
  elif git -C "$1" apply --reverse --check "$2" 2>/dev/null; then echo "já aplicado: $(basename "$2")"; echo "$sha $(basename "$2")" >> "$reg"
  else git -C "$1" apply "$2" && echo "aplicado: $(basename "$2")" && echo "$sha $(basename "$2")" >> "$reg"; fi
}

patches() {
  python3 "$RAIZ/tools/patches_upstream.py" "$TP/libertyrecomp"
  local p
  for p in "$RAIZ"/patches/libertyrecomp/*.patch; do [ -e "$p" ] && aplicar "$TP/libertyrecomp" "$p"; done
  # O port B exige este patch no SDK skate3 (duas cvars: mount_cache_device, invalid_call_nonfatal)
  aplicar "$TP/rexglue-skate3" "$TP/gta4-rexglue/docs/rexglue-sdk-gta4.patch"
  for p in "$RAIZ"/patches/rexglue-gta4/*.patch; do [ -e "$p" ] && aplicar "$TP/rexglue-skate3" "$p"; done
  true
}

fonte_certa() {  # fonte_certa <build> <fonte>: pasta de build feita de outra fonte é refeita (só em local/)
  local c="$1/CMakeCache.txt"
  if [ -f "$c" ] && ! grep -qxF "CMAKE_HOME_DIRECTORY:INTERNAL=$2" "$c"; then echo "build de outra fonte: refazendo $1"; rm -rf "$1"; fi
}

compilar() {  # compilar <fonte> <build> <alvos...>
  local src="$1" out="$2"; shift 2
  compilador; build_no_lugar "$out"; fonte_certa "$out" "$src"
  cmake -G Ninja -S "$src" -B "$out" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" -DCMAKE_CXX_STANDARD=23 \
    -DCMAKE_C_FLAGS="$MARCH" -DCMAKE_CXX_FLAGS="$MARCH" \
    -DREXGLUE_BUILD_TESTS=ON -DREXGLUE_ENABLE_TRACY=OFF -DCMAKE_POLICY_VERSION_MINIMUM=3.5
  cmake --build "$out" -j "$JOBS" --target "$@"
}
compilar_dxc() {  # libdxcompiler.dylib com SPIR-V, compilado com o clang da Apple
  [ "$SO" = darwin ] || { echo "só no Mac"; return; }
  local out="$BUILD/dxc"; build_no_lugar "$out"; fonte_certa "$out" "$TP/dxc"
  cmake -G Ninja -S "$TP/dxc" -B "$out" -C "$TP/dxc/cmake/caches/PredefinedParams.cmake" \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER="$(xcrun --find clang)" -DCMAKE_CXX_COMPILER="$(xcrun --find clang++)" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 -DENABLE_SPIRV_CODEGEN=ON \
    -DCMAKE_CXX_FLAGS="-Wno-invalid-specialization" \
    -DHLSL_INCLUDE_TESTS=OFF -DSPIRV_BUILD_TESTS=OFF -DLLVM_INCLUDE_TESTS=OFF -DCLANG_INCLUDE_TESTS=OFF \
    -DLLVM_ENABLE_ASSERTIONS=OFF -DCMAKE_POLICY_VERSION_MINIMUM=3.5
  cmake --build "$out" -j "$JOBS" --target dxcompiler dxc
  ls -la "$out/lib/libdxcompiler.dylib"
}

compilar_lr() {
  if [ "$SO" = darwin ]; then
    # No Mac o SDK só configura dentro do projeto do LibertyRecomp (usa LIBERTY_RECOMP_WORKSPACE_ROOT):
    # preset oficial macos-release (Homebrew LLVM, alvo macOS 26), pasta de build nossa.
    compilador; build_no_lugar "$BUILD/lr-rexglue"; fonte_certa "$BUILD/lr-rexglue" "$TP/libertyrecomp"
    # O clang do Homebrew usa os cabeçalhos da libc++ dele; a libc++ do sistema (macOS 26.5) não tem
    # __from_chars_floating_point. Linkar contra a libc++ do próprio Homebrew LLVM resolve.
    local L; L="$(brew --prefix llvm)/lib"
    local LF="-L$L/c++ -L$L/unwind -lunwind -Wl,-rpath,$L/c++ -Wl,-rpath,$L/unwind"
    (cd "$TP/libertyrecomp" && cmake --preset macos-release -B "$BUILD/lr-rexglue" \
      -DCMAKE_EXE_LINKER_FLAGS="$LF" -DCMAKE_SHARED_LINKER_FLAGS="$LF" -DCMAKE_MODULE_LINKER_FLAGS="$LF" \
      -DGTA4_NATIVE_DXC_LIBRARY_PATH="$BUILD/dxc/lib")
    cmake --build "$BUILD/lr-rexglue" -j "$JOBS" --target rexglue
  else
    compilar "$TP/libertyrecomp/glue/rexglue-sdk-main" "$BUILD/lr-rexglue" rexglue unit_tests
  fi
}
compilar_skate() { compilar "$TP/rexglue-skate3" "$BUILD/skate3-rexglue" rexglue; }

achar() {  # achar <nome> <pastas...>: o SDK grava os binários em <fonte>/out/<preset>/, não na pasta de build
  local n="$1"; shift
  find "$@" -type f -name "$n" -perm -u+x 2>/dev/null | head -1
}

fumaca() {
  local lr sk ut
  lr=$(achar rexglue "$BUILD/lr-rexglue" "$TP/libertyrecomp/glue/rexglue-sdk-main/out")
  sk=$(achar rexglue "$BUILD/skate3-rexglue" "$TP/rexglue-skate3/out")
  ut=$(achar unit_tests "$BUILD/lr-rexglue" "$TP/libertyrecomp/glue/rexglue-sdk-main/out")
  [ -n "$lr" ] && [ -n "$sk" ] || { echo "binário rexglue não encontrado"; exit 1; }
  "$lr" --help | grep -q codegen || { echo "rexglue (A) não lista o comando codegen"; exit 1; }
  "$sk" --help | grep -q codegen || { echo "rexglue (B) não lista o comando codegen"; exit 1; }
  echo "rexglue A e B respondem e listam 'codegen'"
  if [ -n "$ut" ]; then "$ut"; echo "unit_tests (A) passaram"; fi
  {
    echo "M0 · $(date '+%Y-%m-%d %H:%M') · $SO-$ARQ"
    echo "A LibertyRecomp $LR_COMMIT → $lr"
    echo "B rexglue-skate3 $SKATE_COMMIT + port $PORT_COMMIT → $sk"
    echo "unit_tests A: ${ut:+passaram}${ut:-não compilado}"
  } > "$RESULTADO"
  cat "$RESULTADO"
}

etapa 1 "Pré-requisitos"          prerequisitos
etapa 2 "Baixar as bases"         baixar_tudo
etapa 3 "Aplicar patches"         patches
[ "${1:-}" = "--so-baixar" ] && { echo "Só baixar: pronto."; exit 0; }
etapa 4 "Compilar DXC (Mac)"      compilar_dxc
etapa 5 "Compilar recompilador A" compilar_lr
etapa 6 "Compilar recompilador B" compilar_skate
etapa 7 "Teste de fumaça"         fumaca
etapa 8 "Conferir publicação"     "$RAIZ/tools/verificar_publicacao.sh"
echo; echo "M0 (ferramentas) ok. Resultado em local/m0-resultado.txt"
