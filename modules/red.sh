alias ip='ip -c'
## ipa / ip4 / ipl — interfaces (todas, solo IPv4, capa de enlace)
alias ipa='ip -br a'
alias ip4='ip -4 -br a'
alias ipl='ip -br link'
## puertos — puertos en escucha con su proceso
puertos() {
  printf '\e[1m%-5s %-6s %-22s %s\e[0m\n' PROTO PUERTO DIRECCIÓN PROCESO
  _root ss -tulpnH | awk '{
    n = split($5, a, ":"); port = a[n]; addr = substr($5, 1, length($5) - length(port) - 1)
    proc = $7; sub(/^users:\(\("/, "", proc); sub(/".*/, "", proc)
    printf "%-5s %-6s %-22s %s\n", $1, port, addr, proc
  }' | sort -k2,2n -u
}
## puerto <n> — quién usa ese puerto
puerto() { _root ss -tulpn "sport = :$1"; }
## puerto_abierto <host> <puerto> — prueba si un puerto remoto responde
puerto_abierto() {
  if timeout 3 bash -c "</dev/tcp/$1/$2" 2>/dev/null; then printf '\e[32m✔ %s:%s abierto\e[0m\n' "$1" "$2"
  else printf '\e[31m✖ %s:%s cerrado o filtrado\e[0m\n' "$1" "$2"; return 1; fi
}
## miip — IP pública
miip() { curl -s https://ifconfig.me; echo; }
## lan [red] — dispositivos vivos en la red (nmap -sn)
lan() {
  local red=${1:-$(command ip -4 -o route show scope link | awk 'NR==1 {print $1}')}
  echo "Escaneando $red..."
  _root nmap -sn "$red" -oG - | awk '/Up$/ { print $2, $3 }' | column -t
}
## dns <dominio> — resuelve con el DNS local y con 1.1.1.1
dns() {
  local s
  for s in "" 1.1.1.1; do
    printf '%-8s %s\n' "${s:-local}" "$(dig +short ${s:+@$s} "$1" | paste -sd ' ')"
  done
}
## web <url> — código HTTP y tiempos de respuesta
web() {
  curl -so /dev/null -w 'HTTP %{http_code}   dns %{time_namelookup}s   conexión %{time_connect}s   tls %{time_appconnect}s   total %{time_total}s\n' "$1"
}
## nb — estado de NetBird
command -v netbird >/dev/null && alias nb='netbird status'
