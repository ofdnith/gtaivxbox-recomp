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
TOTAL=5

# Compilador de shaders HLSL que o build usa: o binário dxc-macos do XenosRecomp com a
# libdxcompiler.dylib que o setup.sh compila (a 1.8 embutida trava gerando SPIR-V).
DXC_BIN="$RAIZ/third_party/libertyrecomp/tools/XenosRecomp/thirdparty/dxc-bin/bin/arm64/dxc-macos"
DXC_LIB="$(dirname "$BUILD")/dxc/lib"
dxc() {  # compila um shader real do LibertyRecomp para SPIR-V, como o build faz
  local so="$RAIZ/third_party/libertyrecomp/LibertyRecompLib/shader_overrides" tmp saida rc
  [ -f "$DXC_LIB/libdxcompiler.dylib" ] || { echo "falta $DXC_LIB/libdxcompiler.dylib (rode o setup.sh)"; exit 1; }
  tmp=$(mktemp -d)
  saida=$(DYLD_LIBRARY_PATH="$DXC_LIB" "$DXC_BIN" -spirv -fspv-target-env=vulkan1.0 \
    -HV 2021 -T ps_6_0 -E shaderMain -all-resources-bound -fvk-use-dx-layout -O3 -Qstrip_debug -WX \
    -I "$so" -I "$so/bink" -DXENOS_RECOMP_PIXEL_SHADER -DGTA4_RECOMP -Fo "$tmp/t.spv" "$so/bink/ps_bink.hlsl" 2>&1); rc=$?
  rm -rf "$tmp"
  echo "dxc -spirv ps_bink.hlsl → código $rc"; [ -n "$saida" ] && echo "$saida" | head -20
  return $rc
}

app() {
  echo "memória: ${MEM_GB} GB → $JOBS compilações por vez"
  [ -f "$BUILD/build.ninja" ] || { echo "rode o tools/setup.sh antes"; exit 1; }
  cmake --build "$BUILD" -j "$JOBS" --target LibertyRecomp
}

icd() {  # o carregador Vulkan precisa do manifesto do MoltenVK; o build só o copia de um Vulkan SDK
  local d="$APP/Contents/Resources/vulkan"
  [ -f "$d/lib/libMoltenVK.dylib" ] || { echo "libMoltenVK.dylib não está no app"; exit 1; }
  mkdir -p "$d/share/vulkan/icd.d"
  cat > "$d/share/vulkan/icd.d/MoltenVK_icd.json" <<'JSON'
{
    "file_format_version" : "1.0.0",
    "ICD": {
        "library_path": "../../../lib/libMoltenVK.dylib",
        "api_version" : "1.4.0",
        "is_portability_driver" : true
    }
}
JSON
  # Tradução PT-BR (traduzir.command): embutida no app, que abre em português (patch 0009).
  # Arquivos derivados do jogo: ficam só no app local, nunca no git.
  rm -rf "$APP/Contents/Resources/traducao"
  if [ -f "$RAIZ/local/traducao/saida/common.rpf" ]; then
    mkdir -p "$APP/Contents/Resources/traducao"
    cp "$RAIZ"/local/traducao/saida/common.rpf "$RAIZ"/local/traducao/saida/update_*.gxt \
      "$APP/Contents/Resources/traducao/" 2>/dev/null
    echo "tradução PT-BR embutida: $(ls "$APP/Contents/Resources/traducao" | tr '\n' ' ')"
  else
    echo "sem tradução em local/traducao/saida (rode o traduzir.command); o app abre em inglês"
  fi
  # Arquivo novo no pacote quebra o selo: reassina só o pacote, mantendo entitlements e flags
  codesign --force --sign - --preserve-metadata=entitlements,requirements,flags,runtime "$APP"
  echo "manifesto do MoltenVK gravado e app reassinado"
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
etapa 4 "Manifesto Vulkan + tradução" icd
etapa 5 "Conferir o app"            conferir_app
echo; echo "App pronto: $APP"
