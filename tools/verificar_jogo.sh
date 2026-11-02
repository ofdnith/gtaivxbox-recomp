#!/usr/bin/env bash
# Confere o SHA-1 da ISO e da TU8 em jogo/ contra config/hashes.toml (regra 3).
# Recusa qualquer outro dump. Uso: tools/verificar_jogo.sh
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
H="$RAIZ/config/hashes.toml"
valor() {  # valor <seção> <chave>
  awk -v s="[$1]" -v k="$2" '$0==s{d=1;next} /^\[/{d=0} d && $1==k {sub(/^[^=]*= *"?/,""); sub(/"$/,""); print; exit}' "$H"
}
sha1() { ( (command -v sha1sum >/dev/null && sha1sum "$1") || shasum -a 1 "$1") | awk '{print $1}'; }

confere() {  # confere <rótulo> <arquivo> <sha1 esperado>
  [ -f "$2" ] || { echo "falta $1: $2"; exit 1; }
  echo "PROGRESSO calculando SHA-1 de $1…"
  local s; s=$(sha1 "$2")
  [ "$s" = "$3" ] || { echo "$1 ERRADO: $s (esperado $3). Este projeto só aceita o dump verificado."; exit 1; }
  echo "$1 ok: $s"
}

confere "ISO" "$RAIZ/jogo/$(valor iso arquivo)" "$(valor iso sha1)"
confere "TU8" "$RAIZ/jogo/$(valor tu8 pasta)/$(valor tu8 arquivo)" "$(valor tu8 sha1)"
