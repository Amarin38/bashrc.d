## ls / la / lh / lt / lm — listados (eza si está, si no ls)
if command -v eza >/dev/null; then
  alias ls='eza --icons --group-directories-first'
  alias la='eza -lah --icons --git --group-directories-first --time=created --time-style=long-iso'
  alias lh='eza -lah --icons --git --group-directories-first --total-size --sort=size --time=created --time-style=long-iso'
  alias lt='eza -T -L 5 --icons --git-ignore'
  alias lm='eza -l --sort=modified --time=created --time-style=long-iso'
  alias watch_lh='watch eza -l --sort=size -r --total-size'
else
  alias ls='ls --color=auto --group-directories-first'
  alias la='ls -lah --time-style=long-iso'
  alias lh='ls -lahSr --time-style=long-iso'
  alias lt='tree -L 5 2>/dev/null || find . -maxdepth 3'
  alias lm='ls -ltr --time-style=long-iso'
fi
command -v bat >/dev/null && alias cat='bat -pp'
command -v batcat >/dev/null && alias cat='batcat -pp'
command -v batgrep >/dev/null && alias bgrep='batgrep'
alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias watch='watch --color -n 5'

## duh [dir] — tamaño de cada elemento, ordenado
duh() { du -sh -- "${1:-.}"/* "${1:-.}"/.[!.]* 2>/dev/null | sort -h; }
## grandes [dir] [n] — los N archivos más grandes (sin cruzar discos)
grandes() {
  find "${1:-.}" -xdev -type f -printf '%s\t%p\n' 2>/dev/null | sort -nr | head -n "${2:-15}" |
    awk -F'\t' '{ s=$1; u="B"; split("K M G T", U, " "); for (i=1; s>=1024 && i<=4; i++) { s/=1024; u=U[i] } printf "%7.1f%s  %s\n", s, u, $2 }'
}
## recientes [dir] [n] — archivos modificados más recientemente
recientes() { find "${1:-.}" -xdev -type f -printf '%TY-%Tm-%Td %TH:%TM  %p\n' 2>/dev/null | sort -r | head -n "${2:-20}"; }
## ff <patrón> [dir] — busca archivos por nombre (usa fd si está)
ff() {
  if command -v fd >/dev/null; then fd -H "$1" "${2:-.}"
  elif command -v fdfind >/dev/null; then fdfind -H "$1" "${2:-.}"
  else find "${2:-.}" -iname "*$1*" 2>/dev/null; fi
}
## espacio — uso de los discos reales
alias espacio='df -h -x tmpfs -x devtmpfs -x overlay -x efivarfs -x squashfs'
