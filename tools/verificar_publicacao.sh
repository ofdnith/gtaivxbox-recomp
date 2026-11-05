#!/usr/bin/env bash
# Confere o que seria publicado: nada do jogo, nada binário, nada grande (regra 1).
# Uso: tools/verificar_publicacao.sh   (opcional: GTA_PRIVADO='palavra1|palavra2' para barrar
# nomes ou e-mails pessoais). Funciona com ou sem git; compatível com o bash 3.2 do macOS.
set -euo pipefail
cd "$(dirname "$0")/.."
erros=0
falha() { echo "  ✗ $1: $2"; erros=$((erros + 1)); }

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  lista() { git ls-files -co --exclude-standard; }
else  # pasta sem git: mesma regra do .gitignore
  lista() { find . -type f ! -path './.git/*' ! -path './jogo/*' ! -path './local/*' \
    ! -path './third_party/*' ! -path './out/*' ! -path '*/__pycache__/*' ! -name .DS_Store | sed 's|^\./||'; }
fi

n=0
while IFS= read -r f; do
  n=$((n + 1))
  case "$f" in
    jogo/*|local/*|third_party/*|out/*|generated/*) falha "pasta proibida" "$f"; continue ;;
  esac
  m=$(printf '%s' "$f" | tr 'A-Z' 'a-z')
  case "$m" in
    *.iso|*.xex|*.xexp|*.rpf|*.img|*.wtd|*.wdr|*.wft|*.wad|*.wbd|*.wbn|*.sco|*.ivaud|tu_*|*/tu_*|\
    *.sav|*.bin|*.cso|*.fxc|*.dxil|*.metallib|*.spv|*.dds|*.xma|\
    *.dylib|*.so|*.o|*.a|*.app/*|*.dmg|*.zip|*.7z|*.rar|\
    *.png|*.jpg|*.jpeg|*.gif|*.bmp|*.mp4|*.mov|*.wav|*.mp3|*.ogg|*.icns)
      falha "tipo proibido" "$f"; continue ;;
  esac
  [ -f "$f" ] || continue
  [ "$(wc -c <"$f")" -le 1048576 ] || falha "maior que 1 MB" "$f"
  # LICENSE e LICENSES/ são texto; o resto também tem de ser texto
  tr -d '\000' <"$f" | cmp -s - "$f" || falha "conteúdo binário" "$f"
  # Chaves do Xbox 360 nunca entram no projeto (regra 1). Documentação (.md) pode citar o nome;
  # tools/rpf.py só cita o caminho do arquivo local de onde lê a chave em tempo de execução.
  case "$f" in *.md|tools/verificar_publicacao.sh|tools/rpf.py) ;; *)
    grep -qiE 'aes_key|xex[_ -]?key|retail[_ -]?key' "$f" 2>/dev/null && falha "menciona chave" "$f" ;;
  esac
  # Chave AES de 128 bits escrita em hexadecimal (32 dígitos seguidos) em arquivo que não é hash
  case "$f" in config/hashes.toml|tools/setup.sh|THIRD_PARTY.md|tests/golden/*) ;; *)
    grep -qE '(^|[^0-9a-fA-F])[0-9a-fA-F]{32}([^0-9a-fA-F]|$)' "$f" 2>/dev/null && falha "parece uma chave" "$f" ;;
  esac
  if [ -n "${GTA_PRIVADO:-}" ] && grep -qiE "$GTA_PRIVADO" "$f"; then falha "dado pessoal" "$f"; fi
done < <(lista)

if [ "$erros" -eq 0 ]; then echo "OK: $n arquivos conferidos, nada proibido."
else echo "BARRADO: $erros problema(s) em $n arquivos. Nada disso pode ser publicado."; exit 1; fi
