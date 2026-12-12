export PATH="$HOME/.local/bin:$PATH"
export EDITOR=nvim VISUAL=nvim
export HISTSIZE=50000 HISTFILESIZE=100000 HISTCONTROL=ignoreboth:erasedups HISTTIMEFORMAT='%F %T  '
shopt -s histappend checkwinsize globstar autocd cdspell dirspell 2>/dev/null

if [ -n "$TMUX" ]; then
  sleep 0.3
  while read -r -s -t 0.05 -n 1000 _; do :; done
fi

# Ejecuta como root (directo si ya lo sos, si no con sudo)
_root() { if [ "$EUID" -eq 0 ]; then "$@"; else sudo "$@"; fi; }

## ayuda [módulo] — lista los comandos de los módulos cargados
ayuda() {
  local m f
  for m in "${MODULOS[@]}"; do
    [ -n "$1" ] && [ "$1" != "$m" ] && continue
    f="$BASH_CFG/modules/$m.sh"
    grep -q '^## ' "$f" || continue
    printf '\n\e[1;36m%s\e[0m\n' "$m"
    sed -n 's/^## //p' "$f" | awk -F' — ' '{ printf "  \033[1m%-32s\033[0m %s\n", $1, $2 }'
  done
}

## bashrc — abre la config en nvim y recarga al salir
alias bashrc='nvim "$BASH_CFG" && exec bash'
## recargar — recarga la shell
alias recargar='exec bash'
## .. / ... — sube uno o dos directorios
alias ..='cd ..'
alias ...='cd ../..'
## path — muestra el PATH, una entrada por línea
alias path='tr ":" "\n" <<< "$PATH"'
## hist <texto> — busca en el historial
hist() { history | grep -i -- "$*"; }
## mkcd <dir> — crea el directorio y entra
mkcd() { mkdir -p -- "$1" && cd -- "$1"; }
## bak <archivo> — copia con fecha al lado (archivo.AAAA-MM-DD_HHMM.bak)
bak() { cp -a -- "$1" "$1.$(date +%F_%H%M).bak" && echo "→ $1.$(date +%F_%H%M).bak"; }
## extraer <archivo> — descomprime cualquier formato común
extraer() {
  case "$1" in
    *.tar.gz|*.tgz)   tar xzf "$1" ;;
    *.tar.xz|*.txz)   tar xJf "$1" ;;
    *.tar.zst)        tar --zstd -xf "$1" ;;
    *.tar.bz2|*.tbz2) tar xjf "$1" ;;
    *.tar)            tar xf "$1" ;;
    *.zip)            unzip "$1" ;;
    *.7z)             7z x "$1" ;;
    *.rar)            unrar x "$1" ;;
    *.gz)             gunzip -k "$1" ;;
    *.xz)             unxz -k "$1" ;;
    *.zst)            unzstd "$1" ;;
    *) echo "extraer: formato no soportado: $1"; return 1 ;;
  esac
}
## comprimir <salida.tar.zst> <archivos...> — comprime con zstd
comprimir() { local o=$1; shift; tar --zstd -cf "$o" "$@" && ls -lh "$o"; }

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
