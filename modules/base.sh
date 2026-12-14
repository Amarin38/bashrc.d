export PATH="$HOME/.local/bin:$PATH"
export EDITOR=nvim VISUAL=nvim
export HISTSIZE=50000 HISTFILESIZE=100000 HISTCONTROL=ignoreboth:erasedups HISTTIMEFORMAT='%F %T  '
shopt -s histappend checkwinsize globstar autocd cdspell dirspell 2>/dev/null

if [ -n "$TMUX" ]; then
  sleep 0.3
  while read -r -s -t 0.05 -n 1000 _; do :; done
fi

# ═══════════════════ UI (lo usan todos los módulos) ═══════════════════
_ok()    { printf '\e[1;32m✔\e[0m %s\n' "$*"; }
_err()   { printf '\e[1;31m✘\e[0m %s\n' "$*" >&2; }
_warn()  { printf '\e[1;33m!\e[0m %s\n' "$*" >&2; }
_title() { printf '\n\e[1;34m==>\e[0m \e[1m%s\e[0m\n' "$*"; }
_dim()   { printf '\e[2m%s\e[0m\n' "$*"; }

# _bar <porcentaje> [ancho] [modo]   modo 0: uso (verde→rojo) · 1: neutro (azul) · 2: inverso (rojo→verde)
_bar() {
  local p=${1%.*} w=${2:-20} mode=${3:-0} n c s
  ((p < 0)) && p=0; ((p > 100)) && p=100
  n=$(( (p * w + 50) / 100 ))
  case $mode in
    1) c=34 ;;
    2) c=32; ((p < 30)) && c=33; ((p < 15)) && c=31 ;;
    *) c=32; ((p >= 70)) && c=33; ((p >= 90)) && c=31 ;;
  esac
  printf -v s '%*s' "$n" ''; printf '\e[%sm%s' "$c" "${s// /█}"
  printf -v s '%*s' $((w - n)) ''; printf '\e[2m%s\e[0m' "${s// /░}"
}

# Funciones awk compartidas: bar(p, ancho, modo) y hsize(bytes)
_AWKLIB='
function bar(p, w, mode,   n, s, c, i) {
  if (p < 0) p = 0; if (p > 100) p = 100
  n = int(p * w / 100 + 0.5)
  if (mode == 1) c = "34"
  else if (mode == 2) c = (p < 15) ? "31" : (p < 30) ? "33" : "32"
  else c = (p >= 90) ? "31" : (p >= 70) ? "33" : "32"
  s = "\033[" c "m"; for (i = 0; i < n; i++) s = s "█"
  s = s "\033[2m";   for (; i < w; i++) s = s "░"
  return s "\033[0m"
}
function hsize(b,   u, i) {
  split("B K M G T", u, " ")
  for (i = 1; b >= 1024 && i < 5; i++) b /= 1024
  return sprintf(i == 1 ? "%d%s" : "%.1f%s", b, u[i])
}
'

_FRAMES=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)

# _run [-q|-s] "mensaje" comando...   spinner mientras corre
#   (sin opción) al terminar imprime la salida del comando
#   -q  imprime "✔ mensaje (Ns)" y oculta la salida
#   -s  no imprime nada (el que llama decide qué mostrar)
#   si falla: "✘ mensaje" + la salida, y devuelve el código del comando
_run() {
  local mode=out msg tmp pid rc i=0 t0=$SECONDS mon=0
  case $1 in -q) mode=quiet; shift ;; -s) mode=silent; shift ;; esac
  msg=$1; shift
  [[ $1 == _root && $EUID -ne 0 ]] && { sudo -v || return 1; }
  tmp=$(mktemp)
  [[ $- == *m* ]] && { mon=1; set +m; }   # sin avisos "[1]+ Done" de bash
  { "$@" >"$tmp" 2>&1 </dev/null & } 2>/dev/null
  pid=$!
  trap 'kill $pid 2>/dev/null' INT
  if [ -t 2 ]; then
    printf '\e[?25l' >&2
    while kill -0 "$pid" 2>/dev/null; do
      printf '\r\e[1;34m%s\e[0m %s \e[2m%ss\e[0m' "${_FRAMES[i++ % 10]}" "$msg" "$((SECONDS - t0))" >&2
      sleep 0.1
    done
    printf '\r\e[K\e[?25h' >&2
  fi
  wait "$pid"; rc=$?
  trap - INT
  ((mon)) && set -m
  if ((rc != 0)) && [ "$mode" != silent ]; then
    _err "$msg"; sed 's/^/  /' "$tmp" | tail -n 20 >&2
  elif [ "$mode" = quiet ]; then
    printf '\e[1;32m✔\e[0m %s \e[2m(%ss)\e[0m\n' "$msg" "$((SECONDS - t0))"
  elif [ "$mode" = out ]; then
    command cat "$tmp"
  fi
  rm -f "$tmp"
  return $rc
}

_root() { if [ "$EUID" -eq 0 ]; then "$@"; else sudo "$@"; fi; }

# Uso de un comando, sacado de su línea "## " en los módulos
_usage() {
  local m
  for m in "${MODULES[@]}"; do
    awk -v n="$1" -F' — ' '
      /^## / {
        c = substr($1, 4); k = split(c, a, " / ")
        for (i = 1; i <= k; i++) { split(a[i], w, " "); if (w[1] == n) { found = 1; break } }
        if (found) { printf "\033[1;34musage:\033[0m \033[1m%s\033[0m\n       \033[2m%s\033[0m\n", c, $2; exit 0 }
      }
      END { exit !found }' "$BASH_CFG/modules/$m.sh" && return
  done
}

# _args <mínimo> "$@"  → muestra el uso y corta si piden -h/--help o faltan argumentos
_args() {
  local min=$1; shift
  if [[ $1 == -h || $1 == --help ]] || (($# < min)); then _usage "${FUNCNAME[1]}"; return 1; fi
}

# ═══════════════════ COMANDOS ═══════════════════
## cmds [módulo|texto] — lista los comandos (cmds -l: módulos · <cmd> -h: uso)
cmds() {
  local m q="" mod=""
  if [[ $1 == -l ]]; then
    printf '\n'
    for m in "${MODULES[@]}"; do
      printf '  \e[1;36m%-10s\e[0m %3s comandos\n' "$m" "$(grep -c '^## ' "$BASH_CFG/modules/$m.sh")"
    done
    printf '\n'; return
  fi
  for m in "${MODULES[@]}"; do [[ $m == "$1" ]] && mod=$1; done
  [[ -z $mod ]] && q=$1
  {
    printf '\n  \e[1;97;44m CMDS \e[0m \e[1m%s\e[0m \e[2m· %s módulos%s\e[0m\n' \
      "${PROFILE:-sin perfil}" "${#MODULES[@]}" "${q:+ · buscando \"$q\"}"
    for m in "${MODULES[@]}"; do
      [[ -n $mod && $m != "$mod" ]] && continue
      awk -v mod="$m" -v q="$q" -F' — ' '
        /^## / {
          c = substr($1, 4); d = $2
          if (q != "" && index(tolower(c " " d), tolower(q)) == 0) next
          row[++n] = c; desc[n] = d
        }
        END {
          if (!n) exit
          printf "\n  \033[1;36m%s\033[0m \033[2m", toupper(mod)
          for (i = length(mod); i < 62; i++) printf "─"
          printf "\033[0m\n"
          for (i = 1; i <= n; i++) {
            k = split(row[i], t, " "); out = ""; name = 1
            for (j = 1; j <= k; j++) {
              if (t[j] == "/") { out = out " \033[2m/\033[0m"; name = 1; continue }
              sep = (j > 1) ? " " : ""
              if (name) { out = out sep "\033[1;32m" t[j] "\033[0m"; name = 0 }
              else        out = out sep "\033[33m" t[j] "\033[0m"
            }
            if (length(row[i]) > 30) printf "    %s\n    %32s\033[2m%s\033[0m\n", out, "", desc[i]
            else printf "    %s%*s%s\n", out, 32 - length(row[i]), "", desc[i]
          }
        }' "$BASH_CFG/modules/$m.sh"
    done
    printf '\n  \e[2mcmds <módulo|texto> filtra · <comando> -h muestra el uso · profile cambia el perfil\e[0m\n\n'
  } | less -RFX
}

## bashrc — abre la config en nvim y recarga al salir
alias bashrc='nvim "$BASH_CFG" && exec bash'
## reload — recarga la shell
alias reload='exec bash'
## .. / ... — sube uno o dos directorios
alias ..='cd ..'
alias ...='cd ../..'

## path — PATH numerado (en rojo los directorios que no existen)
path() {
  local i=0 d IFS=:
  for d in $PATH; do
    ((i++))
    if [ -d "$d" ]; then printf '  \e[2m%2d\e[0m %s\n' "$i" "$d"
    else printf '  \e[2m%2d\e[0m \e[31m%s ✘\e[0m\n' "$i" "$d"; fi
  done
}

## hgrep <texto> — busca en el historial (últimas 30 coincidencias)
hgrep() {
  _args 1 "$@" || return
  history | grep -i --color=always -- "$*" | tail -n 30
}

## mkcd <dir> — crea el directorio y entra
mkcd() {
  _args 1 "$@" || return
  mkdir -p -- "$1" && cd -- "$1" && _ok "$PWD"
}

## bak <archivo> — copia con fecha al lado (archivo.AAAA-MM-DD_HHMM.bak)
bak() {
  _args 1 "$@" || return
  local d; d="$1.$(date +%F_%H%M).bak"
  cp -a -- "$1" "$d" && _ok "$1 → $d"
}

## extract <archivo> — descomprime cualquier formato común
extract() {
  _args 1 "$@" || return
  [ -f "$1" ] || { _err "No existe: $1"; return 1; }
  local cmd
  case "$1" in
    *.tar.gz|*.tgz)   cmd=(tar xzf) ;;
    *.tar.xz|*.txz)   cmd=(tar xJf) ;;
    *.tar.zst)        cmd=(tar --zstd -xf) ;;
    *.tar.bz2|*.tbz2) cmd=(tar xjf) ;;
    *.tar)            cmd=(tar xf) ;;
    *.zip)            cmd=(unzip -o) ;;
    *.7z)             cmd=(7z x) ;;
    *.rar)            cmd=(unrar x) ;;
    *.gz)             cmd=(gunzip -k) ;;
    *.xz)             cmd=(unxz -k) ;;
    *.zst)            cmd=(unzstd) ;;
    *) _err "Formato no soportado: $1"; return 1 ;;
  esac
  _run -q "Extrayendo $1" "${cmd[@]}" "$1"
}

## pack <salida.tar.zst> <archivos...> — comprime con zstd usando todos los núcleos
pack() {
  _args 2 "$@" || return
  local o=$1; shift
  _run -q "Comprimiendo en $o" tar -I 'zstd -T0' -cf "$o" "$@" &&
    _dim "  $(du -h "$o" | cut -f1)  $o"
}

if command -v bat >/dev/null || command -v batcat >/dev/null; then
  command -v bat >/dev/null || alias bat=batcat
  export MANPAGER="sh -c 'col -bx | $(command -v bat || command -v batcat) -l man -p'"
  export MANROFFOPT="-c"
  ## help <comando> — --help con colores
  help() { "$@" --help 2>&1 | bat --plain --language=help; }
fi
command -v batpipe >/dev/null && eval "$(batpipe)"

## newtmux [nombre] [dir cmd] — crea o se engancha a una sesión tmux
newtmux() {
  local name="${1:-main}"; shift
  if [ $# -gt 0 ]; then tmux new -A -D -s "$name" -c "$@"
  else tmux new -A -D -s "$name"; fi
}
## terminal — sesión tmux "terminal" en ~
alias terminal='newtmux terminal ~'
