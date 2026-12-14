## printers — impresoras: estado, trabajos en cola y la predeterminada (★)
printers() {
  local def jobs
  def=$(LC_ALL=C lpstat -d 2>/dev/null | sed -n 's/.*: //p')
  jobs=$(LC_ALL=C lpstat -o 2>/dev/null | awk '{ sub(/-[0-9]+$/, "", $1); c[$1]++ } END { for (k in c) print k, c[k] }')
  printf '\n'
  LC_ALL=C lpstat -p 2>/dev/null | awk -v def="$def" -v jobs="${jobs//$'\n'/;}" '
    BEGIN { n = split(jobs, a, ";"); for (i = 1; i <= n; i++) { split(a[i], b, " "); q[b[1]] = b[2] } }
    /^printer/ {
      p = $2
      st = /disabled/ ? "\033[31m● deshabilitada" : /now printing/ ? "\033[33m● imprimiendo" : "\033[32m● lista"
      printf "  %-22s\033[0m \033[1m%s\033[0m%s%s\n", st, p, (p == def ? " \033[1;33m★\033[0m" : ""), (q[p] ? "  \033[2m(" q[p] " en cola)\033[0m" : "")
    }
    /^\t/ { sub(/^\t+/, ""); printf "      \033[2m%s\033[0m\n", $0 }'
  printf '\n'
}

## pqueue [impresora] — trabajos en cola
pqueue() {
  [[ $1 == -h || $1 == --help ]] && { _usage pqueue; return; }
  local o; o=$(LC_ALL=C lpstat -o ${1:+"$1"} 2>/dev/null)
  [ -z "$o" ] && { _ok "Cola vacía"; return; }
  awk '{ printf "  \033[1;36m%-26s\033[0m %-12s %10s  \033[2m%s\033[0m\n", $1, $2, $3, substr($0, index($0, $4)) }' <<< "$o"
}

## pclear [impresora] — cancela todos los trabajos
pclear() {
  [[ $1 == -h || $1 == --help ]] && { _usage pclear; return; }
  cancel -a ${1:+"$1"} && _ok "Cola vaciada${1:+ en $1}"
}

## cupslog — sigue el log de errores de CUPS, con colores
cupslog() {
  _root tail -n 50 -f /var/log/cups/error_log | sed -u -e 's/^E .*/\x1b[31m&\x1b[0m/' -e 's/^W .*/\x1b[33m&\x1b[0m/' -e 's/^D .*/\x1b[2m&\x1b[0m/'
}

## smbls <host> [usuario] — recursos compartidos de un equipo Windows
smbls() {
  _args 1 "$@" || return
  local o
  o=$(_run -s "Consultando //$1" smbclient -L "//$1" -N -g) || o=$(smbclient -L "//$1" -U "${2:-$USER}" -g 2>/dev/null) || {
    _err "No se pudo listar //$1"; return 1; }
  printf '\n'
  awk -F'|' '
    $1 == "Disk"    { printf "  \033[1;34m▣\033[0m \033[1m%-22s\033[0m \033[2m%s\033[0m\n", $2, $3 }
    $1 == "Printer" { printf "  \033[1;33m⎙\033[0m \033[1m%-22s\033[0m \033[2m%s\033[0m\n", $2, $3 }' <<< "$o"
  printf '\n'
}

## neigh — tabla ARP (IP ↔ MAC) con estado
neigh() {
  command ip -4 neigh | awk '
    {
      mac = "-"; for (i = 1; i < NF; i++) if ($i == "lladdr") mac = $(i+1)
      st = $NF; c = (st == "REACHABLE") ? "32" : (st == "STALE") ? "2" : (st ~ /FAILED|INCOMPLETE/) ? "31" : "33"
      printf "%s\t  \033[1m%-16s\033[0m %-10s \033[2m%-18s\033[0m \033[%sm%s\033[0m\n", $1, $1, $3, mac, c, st
    }' | sort -V | cut -f2-
}

## portscan <host> — puertos abiertos comunes de un equipo (nmap)
portscan() {
  _args 1 "$@" || return
  _run "Escaneando $1" nmap -F --open "$1" | awk '
    /^[0-9]+\/(tcp|udp)/ { printf "  \033[1;36m%-10s\033[0m \033[32m%-6s\033[0m %s\n", $1, $2, $3; n++ }
    END { if (!n) printf "  \033[2m(sin puertos abiertos)\033[0m\n" }'
}

## mtu <host> — MTU máxima sin fragmentar hacia un host
mtu() {
  _args 1 "$@" || return
  local r
  r=$(_run "Buscando la MTU hacia $1" _mtu_raw "$1") || return
  if [ -n "$r" ]; then _ok "MTU hacia $1: $r"; else _err "$1 no responde a ping"; return 1; fi
}
_mtu_raw() {
  local lo=1200 hi=1472 mid
  ping -c1 -W1 -M do -s $lo "$1" >/dev/null 2>&1 || return 0
  while ((lo < hi)); do
    mid=$(( (lo + hi + 1) / 2 ))
    if ping -c1 -W1 -M do -s $mid "$1" >/dev/null 2>&1; then lo=$mid; else hi=$((mid - 1)); fi
  done
  echo $((lo + 28))
}
