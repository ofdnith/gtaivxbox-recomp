#!/usr/bin/env bash
# Depois do setup.sh: confere o seu disco e compila o app do LibertyRecomp (base A) para o Mac.
# Uso: tools/build.sh      (chamado pelo build.command)
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"; export RAIZ
source "$RAIZ/tools/progresso.sh"
[ "$(uname -s)" = Darwin ] || { echo "o app só é montado no macOS"; exit 1; }
for b in /opt/homebrew/bin /usr/local/bin; do [ -d $b ] && PATH="$b:$PATH"; done
# Mesmo ajuste do setup.sh: Xcode via DEVELOPER_DIR quando o xcode-select aponta para as CLT
if xcode-select -p 2>/dev/null | grep -q CommandLineTools && [ -d /Applications/Xcode.app/Contents/Developer ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

BUILD="$RAIZ/local/build/darwin-$(uname -m)/lr-rexglue"
APP="$BUILD/LibertyRecomp/Liberty Recompiled.app"
# O C++ gerado do jogo é enorme: cada arquivo pode passar de 1 GB de RAM no otimizador.
# Com 8 GB ou menos, 2 compilações por vez (recomendação do próprio LibertyRecomp).
MEM_GB=$(( $(sysctl -n hw.memsize) / 1073741824 ))
if [ "$MEM_GB" -le 8 ]; then JOBS=2; elif [ "$MEM_GB" -le 16 ]; then JOBS=4; else JOBS=6; fi
TOTAL=4

# Compilador de shaders HLSL que o LibertyRecomp usa no build (binário pronto do dxc-bin).
DXC_DIR="$RAIZ/third_party/libertyrecomp/tools/XenosRecomp/thirdparty/dxc-bin"
dxc_roda() {  # versão + compilar um shader do próprio LibertyRecomp para SPIR-V, como o build faz
  local saida rc so="$RAIZ/third_party/libertyrecomp/LibertyRecompLib/shader_overrides" tmp
  saida=$(DYLD_LIBRARY_PATH="$DXC_DIR/lib/arm64" "$DXC_DIR/bin/arm64/dxc-macos" --version 2>&1); rc=$?
  echo "dxc-macos --version → código $rc"; [ -n "$saida" ] && echo "$saida" | head -5
  [ $rc -eq 0 ] || return $rc
  tmp=$(mktemp -d)
  saida=$(DYLD_LIBRARY_PATH="$DXC_DIR/lib/arm64" "$DXC_DIR/bin/arm64/dxc-macos" -spirv -fspv-target-env=vulkan1.0 \
    -HV 2021 -T ps_6_0 -E shaderMain -all-resources-bound -fvk-use-dx-layout -O3 -Qstrip_debug -WX \
    -I "$so" -I "$so/bink" -DXENOS_RECOMP_PIXEL_SHADER -DGTA4_RECOMP -Fo "$tmp/t.spv" "$so/bink/ps_bink.hlsl" 2>&1); rc=$?
  echo "dxc -spirv ps_bink.hlsl → código $rc ($( [ $rc -gt 128 ] && kill -l $((rc-128)) ))"
  [ -n "$saida" ] && echo "$saida" | head -20
  # Sem DYLD_LIBRARY_PATH (o script do LibertyRecomp passa a pasta de outro jeito)
  saida=$("$DXC_DIR/bin/arm64/dxc-macos" --version 2>&1); echo "sem DYLD_LIBRARY_PATH → código $? ${saida:0:120}"
  otool -L "$DXC_DIR/bin/arm64/dxc-macos" | head -5
  rm -rf "$tmp"
  return $rc
}
dxc() {
  dxc_roda && return
  echo "dxc não roda; assinando de novo localmente (ad-hoc) o binário e a biblioteca"
  xattr -cr "$DXC_DIR/bin/arm64" "$DXC_DIR/lib/arm64" 2>/dev/null || true
  codesign --force --sign - "$DXC_DIR/lib/arm64/libdxcompiler.dylib" "$DXC_DIR/bin/arm64/dxc-macos"
  dxc_roda || { echo "dxc continua sem rodar"; exit 1; }
}

app() {
  echo "memória: ${MEM_GB} GB → $JOBS compilações por vez"
  [ -f "$BUILD/build.ninja" ] || { echo "rode o tools/setup.sh antes"; exit 1; }
  cmake --build "$BUILD" -j "$JOBS" --target LibertyRecomp
}

conferir_app() {
  [ -d "$APP" ] || { echo "app não encontrado: $APP"; exit 1; }
  local exe="$APP/Contents/MacOS/Liberty Recompiled"
  [ -x "$exe" ] || { echo "executável não encontrado em $APP"; exit 1; }
  echo "arquitetura: $(lipo -archs "$exe")"
  lipo -archs "$exe" | grep -q arm64 || { echo "o app não é arm64"; exit 1; }
  codesign --verify --deep "$APP" && echo "assinatura local ok"
  du -sh "$APP"
}

etapa 1 "Conferir o jogo (SHA-1)"   "$RAIZ/tools/verificar_jogo.sh"
etapa 2 "Compilador de shaders"     dxc
etapa 3 "Compilar o app"            app
etapa 4 "Conferir o app"            conferir_app
echo; echo "App pronto: $APP"
