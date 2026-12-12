## impresoras — impresoras instaladas y la predeterminada
alias impresoras='lpstat -p -d'
## cola [impresora] — trabajos en cola
cola() { lpstat -o ${1:+"$1"}; }
## cancelar_cola [impresora] — cancela todos los trabajos
cancelar_cola() { cancel -a ${1:+"$1"} && echo "Cola vaciada"; }
## cups_log — sigue el log de errores de CUPS
cups_log() { _root tail -f /var/log/cups/error_log; }
## smb <host> [usuario] — recursos compartidos de un equipo Windows
smb() { smbclient -L "//$1" -N 2>/dev/null || smbclient -L "//$1" -U "${2:-$USER}"; }
## vecinos — tabla ARP (IP ↔ MAC) de la red local
alias vecinos='ip -br neigh'
## escanear_puertos <host> — puertos abiertos comunes de un equipo
escanear_puertos() { nmap -F --open "$1"; }
## mtu <host> — MTU máxima sin fragmentar hacia un host
mtu() {
  local s
  for s in 1472 1464 1452 1440 1420 1400 1372 1300; do
    ping -c1 -W1 -M do -s "$s" "$1" >/dev/null 2>&1 && { echo "MTU: $((s + 28))"; return; }
  done
  echo "No responde ni con 1328"
}
