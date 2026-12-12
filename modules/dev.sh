export UV_LINK_MODE=copy

## serve [puerto] — servidor HTTP estático en el directorio actual (8000)
serve() { python3 -m http.server "${1:-8000}"; }
## venv — activa .venv (lo crea con uv si no existe)
venv() {
  if [ ! -d .venv ]; then
    if command -v uv >/dev/null; then uv venv; else python3 -m venv .venv; fi
  fi
  source .venv/bin/activate
}
## json [archivo] — formatea JSON (archivo o stdin)
json() { if command -v jq >/dev/null; then jq . "$@"; else python3 -m json.tool "$@"; fi; }
## api <MÉTODO> <url> [json] — petición HTTP rápida con salida formateada
api() {
  local m=$1 u=$2; shift 2
  curl -s -X "$m" -H 'Content-Type: application/json' ${1:+-d "$1"} -w '\n' "$u" | json
}
## puerto_libre [desde] — primer puerto TCP libre (8000)
puerto_libre() { local p=${1:-8000}; while ss -ltnH "sport = :$p" | grep -q .; do ((p++)); done; echo "$p"; }

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# SDKMAN tiene que ir al final
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
