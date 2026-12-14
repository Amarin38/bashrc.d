alias ip='ip -c'
## ipa / ip4 / ipl — interfaces (todas, solo IPv4, capa de enlace)
alias ipa='ip -br a'
alias ip4='ip -4 -br a'
alias ipl='ip -br link'

## ports [puerto] — puertos en escucha con su proceso (gris: solo local · amarillo: todas las interfaces)
ports() {
  [[ $1 == -h || $1 == --help ]] && { _usage ports; return; }
  _root ss -tulpnH | awk -v want="$1" '
    {
      n = split($5, a, ":"); port = a[n]; addr = substr($5, 1, length($5) - length(port) - 1)
      if (want != "" && port != want) next
      proc = $7; sub(/^users:\(\("/, "", proc); sub(/".*/, "", proc)
      pid = $7; if (!sub(/.*pid=/, "", pid)) pid = ""; sub(/,.*/, "", pid)
      if (seen[$1 port addr]++) next
      print port "\t" $1 "\t" addr "\t" proc "\t" pid
    }' | sort -t$'\t' -k1,1n | awk -F'\t' '
    BEGIN { printf "  \033[1m%-6s %-5s %-26s %s\033[0m\n", "PORT", "PROTO", "ADDRESS", "PROCESS" }
    {
      c = ($3 ~ /^(127\.|\[::1\]|::1)/) ? "\033[2m" : ($3 ~ /^(0\.0\.0\.0|\*|\[::\])$/) ? "\033[33m" : ""
      printf "  \033[1;36m%-6s\033[0m %-5s %s%-26s\033[0m %s \033[2m%s\033[0m\n", $1, $2, c, $3, ($4 ? $4 : "-"), ($5 ? "pid " $5 : "")
      n++
    }
    END { if (!n) printf "  \033[2m(nada escuchando)\033[0m\n" }'
}

## portcheck <host> <puerto> — prueba si un puerto remoto responde
portcheck() {
  _args 2 "$@" || return
  if _run -s "Probando $1:$2" timeout 3 bash -c "</dev/tcp/$1/$2"; then _ok "$1:$2 abierto"
  else _err "$1:$2 cerrado o filtrado"; return 1; fi
}

## myip — IP pública, ubicación y proveedor
myip() {
  local j
  j=$(_run "Consultando IP pública" curl -fsS --max-time 6 https://ipinfo.io/json) || return
  _jget() { sed -n "s/.*\"$1\": *\"\([^\"]*\)\".*/\1/p" <<< "$j"; }
  printf '\n  \e[1;36m%s\e[0m\n  \e[2m%s, %s, %s · %s\e[0m\n\n' \
    "$(_jget ip)" "$(_jget city)" "$(_jget region)" "$(_jget country)" "$(_jget org)"
}

## lanscan [red] — dispositivos de la red: IP, nombre, MAC y fabricante (nmap)
lanscan() {
  [[ $1 == -h || $1 == --help ]] && { _usage lanscan; return; }
  command -v nmap >/dev/null || { _err "Falta nmap"; return 1; }
  local dev net=$1
  if [ -z "$net" ]; then
    dev=$(command ip route show default | awk '{print $5; exit}')
    net=$(command ip -4 -o route show scope link dev "$dev" | awk '{print $1; exit}')
  fi
  _run "Escaneando $net" _root nmap -sn "$net" | awk '
    function out() { printf "  \033[1;36m%-16s\033[0m %-30s \033[2m%-18s %s\033[0m\n", ip, name, mac, vend; c++ }
    /^Nmap scan report/ {
      if (!hdr++) printf "  \033[1m%-16s %-30s %-18s %s\033[0m\n", "IP", "HOST", "MAC", "VENDOR"
      if (ip) out()
      ip = $NF; gsub(/[()]/, "", ip); name = (NF == 6) ? $5 : "-"; mac = "-"; vend = ""
    }
    /^MAC Address/ { mac = $3; vend = $0; sub(/^[^(]*\(/, "", vend); sub(/\)$/, "", vend) }
    END { if (ip) out(); printf "\n  \033[1m%d\033[0m dispositivos\n", c }'
}

## dnscheck <dominio> — compara la resolución del DNS local, 1.1.1.1 y 8.8.8.8
dnscheck() {
  _args 1 "$@" || return
  local s r first="" differ=0
  printf '\n'
  for s in local 1.1.1.1 8.8.8.8; do
    if [ "$s" = local ]; then r=$(_run "Resolviendo con el DNS local" dig +short +time=2 +tries=1 "$1")
    else r=$(_run "Resolviendo con $s" dig +short +time=2 +tries=1 "@$s" "$1"); fi
    r=$(sort <<< "$r" | paste -sd ' ')
    [ -z "$first" ] && first=$r
    [ "$r" != "$first" ] && differ=1
    if [ -n "$r" ]; then printf '  \e[1m%-8s\e[0m \e[36m%s\e[0m\n' "$s" "$r"
    else printf '  \e[1m%-8s\e[0m \e[31msin respuesta\e[0m\n' "$s"; fi
  done
  printf '\n'
  if ((differ)); then _warn "Las respuestas difieren (¿DNS local, caché o propagación?)"
  else _ok "Todos coinciden"; fi
}

## httpcheck <url> — código HTTP y tiempo de cada fase de la petición
httpcheck() {
  _args 1 "$@" || return
  local r
  r=$(_run "Consultando $1" curl -so /dev/null -L --max-time 15 -w \
    '%{http_code} %{time_namelookup} %{time_connect} %{time_appconnect} %{time_starttransfer} %{time_total} %{remote_ip} %{num_redirects}' "$1") || return
  awk "$_AWKLIB"'
    {
      code = $1; dns = $2; con = $3; tls = $4; ttfb = $5; tot = $6
      c = (code < 300) ? "32" : (code < 400) ? "36" : (code < 500) ? "33" : "31"
      printf "\n  \033[1;%sm HTTP %s \033[0m  \033[2m%s · %d redirecciones · %d ms total\033[0m\n\n", c, code, $7, $8, tot * 1000
      ph[1] = "DNS";      v[1] = dns
      ph[2] = "Connect";  v[2] = con - dns
      ph[3] = "TLS";      v[3] = (tls > 0) ? tls - con : 0
      ph[4] = "Server";   v[4] = ttfb - ((tls > 0) ? tls : con)
      ph[5] = "Download"; v[5] = tot - ttfb
      for (i = 1; i <= 5; i++)
        printf "  %-9s %s %6d ms\n", ph[i], bar(tot ? v[i] * 100 / tot : 0, 30, 1), v[i] * 1000
      print ""
    }' <<< "$r"
}

## nb — estado de NetBird
command -v netbird >/dev/null && alias nb='netbird status'
