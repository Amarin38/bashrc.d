export UV_LINK_MODE=copy

## serve [puerto] — servidor HTTP estático del directorio actual (8000)
serve() {
  [[ $1 == -h || $1 == --help ]] && { _usage serve; return; }
  local p=${1:-8000} lan
  lan=$(command ip -4 -o route get 1.1.1.1 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "src") print $(i+1) }')
  printf '\n  \e[1;97;42m SERVE \e[0m \e[2m%s\e[0m\n\n' "$PWD"
  printf '  \e[1m➜\e[0m Local:  \e[36mhttp://localhost:%s\e[0m\n' "$p"
  [ -n "$lan" ] && printf '  \e[1m➜\e[0m Red:    \e[36mhttp://%s:%s\e[0m\n' "$lan" "$p"
  printf '\n  \e[2mCtrl+C para cortar\e[0m\n\n'
  python3 -u -m http.server "$p" 2>&1 | sed -u -E \
    -e 's/" (2[0-9]{2}) /" \x1b[32m\1\x1b[0m /' \
    -e 's/" (3[0-9]{2}) /" \x1b[36m\1\x1b[0m /' \
    -e 's/" (4[0-9]{2}) /" \x1b[33m\1\x1b[0m /' \
    -e 's/" (5[0-9]{2}) /" \x1b[31m\1\x1b[0m /'
}

## venv — activa .venv (lo crea con uv si no existe)
venv() {
  if [ ! -d .venv ]; then
    if command -v uv >/dev/null; then _run -q "Creando .venv con uv" uv venv
    else _run -q "Creando .venv" python3 -m venv .venv; fi || return
  fi
  source .venv/bin/activate && _ok "$(python --version) · $VIRTUAL_ENV"
}

## json [archivo] — formatea JSON (archivo o stdin)
json() { if command -v jq >/dev/null; then jq -C . "$@"; else python3 -m json.tool "$@"; fi; }

## api <METHOD> <url> [json] — petición HTTP: código, tiempo y cuerpo formateado
api() {
  _args 2 "$@" || return
  local m=${1^^} u=$2 tmp r code time c
  tmp=$(mktemp)
  r=$(_run "$m $u" curl -s -o "$tmp" -X "$m" -H 'Content-Type: application/json' ${3:+-d "$3"} -w '%{http_code} %{time_total}' "$u") || { rm -f "$tmp"; return 1; }
  read -r code time <<< "$r"
  c=32; ((code >= 300)) && c=36; ((code >= 400)) && c=33; ((code >= 500)) && c=31
  printf '\n  \e[1;97;%sm %s \e[0m \e[1m%s\e[0m %s \e[2m%s ms · %s\e[0m\n\n' \
    "$((c + 10))" "$code" "$m" "$u" "$(awk -v t="$time" 'BEGIN { printf "%d", t * 1000 }')" "$(du -h "$tmp" | cut -f1)"
  if command -v jq >/dev/null && jq -e . "$tmp" >/dev/null 2>&1; then jq -C . "$tmp"
  else command cat "$tmp"; fi
  printf '\n'; rm -f "$tmp"
}

## freeport [desde] — primer puerto TCP libre (8000)
freeport() {
  [[ $1 == -h || $1 == --help ]] && { _usage freeport; return; }
  local p=${1:-8000}
  while ss -ltnH "sport = :$p" | grep -q .; do ((p++)); done
  echo "$p"
}

export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# SDKMAN tiene que ir al final
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
