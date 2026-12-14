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

## dus [dir] — tamaño de cada elemento del directorio, con barras
dus() {
  [[ $1 == -h || $1 == --help ]] && { _usage dus; return; }
  local d=${1:-.}
  _run "Midiendo $d" _dus_raw "$d" | sort -n | awk -F'\t' -v pre="${d%/}/" "$_AWKLIB"'
    { s[NR] = $1 * 1024; n[NR] = substr($2, length(pre) + 1); tot += s[NR]; if (s[NR] > max) max = s[NR] }
    END {
      for (i = 1; i <= NR; i++)
        printf "  %8s  %s  %s\n", hsize(s[i]), bar(max ? s[i] * 100 / max : 0, 20, 1), n[i]
      printf "  \033[1m%8s\033[0m  \033[2m%d elementos\033[0m\n", hsize(tot), NR
    }'
}
_dus_raw() { du -sk -- "$1"/* "$1"/.[!.]* 2>/dev/null; return 0; }

## biggest [dir] [n] — los N archivos más grandes (sin cruzar a otros discos)
biggest() {
  [[ $1 == -h || $1 == --help ]] && { _usage biggest; return; }
  _run "Buscando en ${1:-.}" _biggest_raw "${1:-.}" "${2:-15}" | awk -F'\t' "$_AWKLIB"'
    NR == 1 { max = $1 }
    { printf "  %8s  %s  %s\n", hsize($1), bar(max ? $1 * 100 / max : 0, 20, 1), $2 }'
}
_biggest_raw() { find "$1" -xdev -type f -printf '%s\t%p\n' 2>/dev/null | sort -nr | head -n "$2"; return 0; }

## recent [dir] [n] — archivos modificados más recientemente
recent() {
  [[ $1 == -h || $1 == --help ]] && { _usage recent; return; }
  _run "Buscando en ${1:-.}" _recent_raw "${1:-.}" "${2:-20}" | awk -F'\t' -v now="$(date +%s)" '
    {
      a = now - int($1)
      if (a < 60) t = a " s"; else if (a < 3600) t = int(a / 60) " min"
      else if (a < 86400) t = int(a / 3600) " h"; else t = int(a / 86400) " d"
      c = (a < 3600) ? "32" : (a < 86400) ? "33" : "2"
      printf "  \033[%sm%8s\033[0m  %s\n", c, t, $2
    }'
}
_recent_raw() { find "$1" -xdev -type f -printf '%T@\t%p\n' 2>/dev/null | sort -rn | head -n "$2"; return 0; }

## ff <patrón> [dir] — busca archivos por nombre (usa fd si está)
ff() {
  _args 1 "$@" || return
  if command -v fd >/dev/null; then fd -H "$1" "${2:-.}"
  elif command -v fdfind >/dev/null; then fdfind -H "$1" "${2:-.}"
  else find "${2:-.}" -iname "*$1*" 2>/dev/null | grep -i --color=always -- "$1"; fi
}

## disks — uso de los discos reales, con barras
disks() {
  df -P -B1 -x tmpfs -x devtmpfs -x overlay -x efivarfs -x squashfs 2>/dev/null | awk "$_AWKLIB"'
    NR == 1 { printf "  \033[1m%-22s %8s %8s  %-25s %8s\033[0m\n", "MOUNT", "USED", "SIZE", "", "FREE"; next }
    seen[$1]++ { next }
    { p = ($3 + $4) ? $3 * 100 / ($3 + $4) : 0
      printf "  %-22s %8s %8s  %s %3d%%  %8s\n", $6, hsize($3), hsize($2), bar(p, 20), p, hsize($4) }'
}
