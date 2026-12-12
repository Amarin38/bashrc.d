## quien — usuarios conectados ahora
alias quien='w'
## accesos — últimos inicios de sesión
alias accesos='last -n 20 -a'
## ssh_fallidos [horas] — IPs con intentos de SSH fallidos (24 h)
ssh_fallidos() {
  journalctl -u ssh -u sshd -u dropbear --since "${1:-24} hours ago" --no-pager -o cat 2>/dev/null |
    grep -E 'Failed|Invalid|Bad password' |
    awk '{ for (i=1; i<=NF; i++) if ($i == "from") { ip = $(i+1); sub(/:[0-9]+$/, "", ip); print ip } }' |
    sort | uniq -c | sort -rn | head -20
}
## reinicio_pendiente — si hace falta reiniciar tras actualizar
reinicio_pendiente() {
  if [ -f /var/run/reboot-required ]; then
    printf '\e[33mSí, por:\e[0m\n'; command cat /var/run/reboot-required.pkgs 2>/dev/null
  else
    printf '\e[32mNo\e[0m\n'
  fi
}
## cert <dominio> [puerto] — emisor y vencimiento del certificado TLS
cert() {
  echo | openssl s_client -servername "$1" -connect "$1:${2:-443}" 2>/dev/null |
    openssl x509 -noout -subject -issuer -enddate
}
## firewall — reglas activas (ufw, nftables o iptables)
firewall() {
  if command -v ufw >/dev/null; then _root ufw status verbose
  elif command -v nft >/dev/null; then _root nft list ruleset
  else _root iptables -S; fi
}
## tareas — crontab de root y timers de systemd
tareas() {
  printf '\e[1;36m── crontab ──\e[0m\n'; _root crontab -l 2>/dev/null | grep -v '^#' || echo "(vacío)"
  printf '\n\e[1;36m── timers ──\e[0m\n'; systemctl list-timers --no-pager
}
## logsize — cuánto ocupa el journal; logsize 500M lo recorta
logsize() {
  if [ -n "$1" ]; then _root journalctl --vacuum-size="$1"; else journalctl --disk-usage; fi
}
