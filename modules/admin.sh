## logins [n] — últimos inicios de sesión (verde: siguen conectados)
logins() {
  [[ $1 == -h || $1 == --help ]] && { _usage logins; return; }
  last -n "${1:-15}" -a -w 2>/dev/null | awk '
    /^$|^wtmp|^wtmpdb/ { next }
    /^reboot/            { printf "  \033[2m%s\033[0m\n", $0; next }
    /still logged in/    { printf "  \033[1;32m%s\033[0m\n", $0; next }
                         { printf "  %s\n", $0 }'
}

## sshfails [horas] — IPs con intentos fallidos de SSH (24 h)
sshfails() {
  [[ $1 == -h || $1 == --help ]] && { _usage sshfails; return; }
  local h=${1:-24} r
  r=$(_run "Leyendo el journal" _sshfails_raw "$h")
  [ -z "$r" ] && { _ok "Sin intentos fallidos en las últimas $h h"; return; }
  _title "Intentos fallidos de SSH ($h h)"
  awk "$_AWKLIB"'
    NR == 1 { max = $1 }
    { printf "  \033[1;31m%-40s\033[0m %s %d\n", $2, bar($1 * 100 / max, 20, 1), $1; tot += $1 }
    END { printf "\n  \033[1m%d\033[0m intentos desde \033[1m%d\033[0m IPs\n", tot, NR }' <<< "$r"
}
_sshfails_raw() {
  journalctl -u ssh -u sshd -u dropbear --since "$1 hours ago" --no-pager -o cat 2>/dev/null |
    grep -E 'Failed|Invalid|Bad password' |
    awk '{ for (i = 1; i <= NF; i++) if ($i == "from") { ip = $(i+1); sub(/:[0-9]+$/, "", ip); print ip } }' |
    sort | uniq -c | sort -rn | head -20
  return 0
}

## needreboot — si hace falta reiniciar y por qué
needreboot() {
  if [ -f /var/run/reboot-required ]; then
    _warn "Hace falta reiniciar por:"
    sed 's/^/    · /' /var/run/reboot-required.pkgs 2>/dev/null
  elif [ -d /usr/lib/modules ] && [ ! -d "/usr/lib/modules/$(uname -r)" ]; then
    _warn "Hace falta reiniciar: el kernel en uso ($(uname -r)) ya no está instalado"
  else
    _ok "No hace falta reiniciar"
  fi
}

## certcheck <dominio> [puerto] — certificado TLS: emisor, dominios y días hasta que vence
certcheck() {
  _args 1 "$@" || return
  local c end days col
  c=$(_run "Conectando a $1:${2:-443}" _cert_raw "$1" "${2:-443}") || return
  end=$(sed -n 's/^notAfter=//p' <<< "$c")
  days=$(( ($(date -d "$end" +%s) - $(date +%s)) / 86400 ))
  col=32; ((days < 30)) && col=33; ((days < 7)) && col=31
  printf '\n  \e[1m%s\e[0m\n' "$1"
  printf '  \e[2mEmisor:\e[0m   %s\n' "$(sed -n 's/^issuer=.*O *= *\([^,]*\).*/\1/p' <<< "$c")"
  printf '  \e[2mDominios:\e[0m %s\n' "$(grep -o 'DNS:[^,]*' <<< "$c" | sed 's/DNS://' | paste -sd ' ')"
  printf '  \e[2mVence:\e[0m    %s  \e[1;%sm(%s días)\e[0m\n\n' "$end" "$col" "$days"
}
_cert_raw() {
  echo | timeout 8 openssl s_client -servername "$1" -connect "$1:$2" 2>/dev/null |
    openssl x509 -noout -issuer -enddate -ext subjectAltName 2>/dev/null
}

## fw — reglas del firewall (ufw, nftables o iptables)
fw() {
  if command -v ufw >/dev/null; then _root ufw status verbose
  elif command -v nft >/dev/null; then _root nft list ruleset
  else _root iptables -S; fi
}

## crons — crontab de root y timers de systemd
crons() {
  _title "crontab (root)"
  _root crontab -l 2>/dev/null | grep -vE '^\s*(#|$)' | sed 's/^/  /' || _dim "  (vacío)"
  _title "Timers"
  systemctl list-timers --no-pager | sed 's/^/  /'
}

## jsize [tamaño] — cuánto ocupa el journal; jsize 500M lo recorta
jsize() {
  [[ $1 == -h || $1 == --help ]] && { _usage jsize; return; }
  if [ -n "$1" ]; then
    _run -q "Recortando el journal a $1" _root journalctl --vacuum-size="$1"
  fi
  journalctl --disk-usage 2>/dev/null | sed -E 's/.*take up ([^ ]+) .*/  Journal: \x1b[1m\1\x1b[0m/'
}
