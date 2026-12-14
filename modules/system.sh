## dmesg / dmerr / dmw / dmt — kernel: todo, solo problemas, en vivo, últimas líneas
alias dmesg='_root dmesg --color=always'
alias dmerr='dmesg -l err,warn,crit,alert,emerg'
alias dmw='dmesg -w'
alias dmt='dmesg | tail -40'
## dmdisk / dmpower / dmoom / dmnet — kernel filtrado: discos, energía, memoria, red
alias dmdisk="dmesg | grep -iE 'usb|sd[a-z]|nvme|i/o error|ext4|btrfs|fsck|reset'"
alias dmpower="dmesg | grep -iE 'under-voltage|throttl|over-current'"
alias dmoom="dmesg | grep -iE 'out of memory|oom|killed process'"
alias dmnet="dmesg | grep -iE 'eth[0-9]|enp|wlan|wlp|link is|wt0|veth|docker'"

## sst <unidad> — estado de un servicio
alias sst='systemctl status'

# Resumen de una unidad: estado, desde cuándo, RAM y últimas líneas del log
_svc() {
  local st sub since mem c
  st=$(systemctl show "$1" -p ActiveState --value)
  sub=$(systemctl show "$1" -p SubState --value)
  since=$(systemctl show "$1" -p ActiveEnterTimestamp --value)
  mem=$(systemctl show "$1" -p MemoryCurrent --value)
  [[ $mem =~ ^[0-9]+$ && $mem -lt 1000000000000 ]] && mem=$(numfmt --to=iec "$mem") || mem="-"
  case $st in active) c=32 ;; failed) c=31 ;; *) c=33 ;; esac
  printf '  \e[%sm●\e[0m \e[1m%s\e[0m \e[%sm%s (%s)\e[0m  \e[2mdesde %s · RAM %s\e[0m\n' "$c" "$1" "$c" "$st" "$sub" "${since:--}" "$mem"
  journalctl -u "$1" -n 5 -o cat --no-pager 2>/dev/null | awk '{ printf "    \033[33m│\033[0m \033[2m%s\033[0m\n", $0 }'
}

## srestart <unidad> — reinicia un servicio y muestra cómo quedó
srestart() {
  _args 1 "$@" || return
  _run -q "Reiniciando $1" _root systemctl restart "$1"
  sleep 1; _svc "$1"
}

## slog <unidad> [n] — sigue el log de un servicio
slog() { _args 1 "$@" || return; SYSTEMD_COLORS=1 journalctl -fu "$1" -n "${2:-50}" -o short-iso; }

## jerr [horas] — errores del journal de las últimas N horas (24), con resumen por servicio
jerr() {
  [[ $1 == -h || $1 == --help ]] && { _usage jerr; return; }
  local h=${1:-24} raw
  raw=$(_run "Leyendo el journal" _jerr_raw "$h")
  [ -z "$raw" ] && { _ok "Sin errores en las últimas $h h"; return; }
  _title "Últimos errores ($h h)"
  tail -n 25 <<< "$raw" | awk '{ t = substr($1, 12, 8); id = $3; $1 = $2 = $3 = ""; printf "  \033[2m%s\033[0m \033[1;31m%s\033[0m %s\n", t, id, substr($0, 4) }'
  _title "Por servicio"
  awk '{ id = $3; sub(/\[.*/, "", id); sub(/:$/, "", id); c[id]++ } END { for (k in c) print c[k] "\t" k }' <<< "$raw" |
    sort -rn | head -10 | awk -F'\t' "$_AWKLIB"'NR == 1 { max = $1 } { printf "  %-28s %s %d\n", $2, bar($1 * 100 / max, 20, 1), $1 }'
}

_jerr_raw() { journalctl -p err --since "$1 hours ago" --no-pager -o short-iso -q 2>/dev/null; return 0; }

## boottime — cuánto tardó el arranque y qué unidades lo demoraron
boottime() {
  printf '\n  \e[1m%s\e[0m\n\n' "$(systemd-analyze 2>/dev/null | head -1)"
  systemd-analyze blame --no-pager 2>/dev/null | head -12 | awk "$_AWKLIB"'
    {
      s = 0
      for (i = 1; i < NF; i++) {
        t = $i
        if (t ~ /ms$/) s += t / 1000; else if (t ~ /us$/) s += t / 1000000
        else if (t ~ /min$/) s += t * 60; else if (t ~ /h$/) s += t * 3600
        else if (t ~ /s$/) s += t + 0
      }
      if (NR == 1) max = s
      printf "  %-40s %s %7.2fs\n", $NF, bar(max ? s * 100 / max : 0, 20, 1), s
    }'
  printf '\n'
}

## topmem [n] — procesos que más RAM usan
topmem() {
  [[ $1 == -h || $1 == --help ]] && { _usage topmem; return; }
  ps -eo pid,user,%mem,rss,comm --sort=-%mem --no-headers | head -n "${1:-12}" | awk "$_AWKLIB"'
    BEGIN { printf "  \033[1m%7s %-10s %-22s %8s  %s\033[0m\n", "PID", "USER", "%MEM", "RSS", "COMMAND" }
    { printf "  %7s %-10s %s %5.1f%% %8s  \033[1m%s\033[0m\n", $1, substr($2, 1, 10), bar($3, 15), $3, hsize($4 * 1024), $5 }'
}

## topcpu [n] — procesos que más CPU usan ahora mismo
topcpu() {
  [[ $1 == -h || $1 == --help ]] && { _usage topcpu; return; }
  _run "Midiendo CPU" top -bn2 -d0.5 -o %CPU -w 200 | awk -v N="${1:-12}" -v cores="$(nproc)" "$_AWKLIB"'
    /^ *PID/ { blk++; next }
    blk == 2 && NF >= 12 && n < N {
      if (!n) printf "  \033[1m%7s %-10s %-22s %s\033[0m\n", "PID", "USER", "%CPU", "COMMAND"
      n++; printf "  %7s %-10s %s %5.1f%%  \033[1m%s\033[0m\n", $1, substr($2, 1, 10), bar($9 / cores, 15), $9, $12 }'
}

## health — resumen: carga, temperatura, RAM, discos, contenedores y servicios fallados
health() {
  local cores l1 l5 l15 t thr mt ma st sf failed
  cores=$(nproc); read -r l1 l5 l15 _ < /proc/loadavg
  printf '\n  \e[1;97;44m %s \e[0m \e[2m%s · %s\e[0m\n\n' "$(hostname)" "$(uptime -p | sed 's/^up //')" "$(uname -r)"

  printf '  \e[1m%-6s\e[0m %s  \e[2m%s %s %s (%s núcleos)\e[0m\n' CPU \
    "$(_bar "$(awk -v l="$l1" -v c="$cores" 'BEGIN { printf "%d", l * 100 / c }')" 25)" "$l1" "$l5" "$l15" "$cores"

  t=$(awk '{ printf "%d", $1 / 1000 }' /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
  if [ -n "$t" ]; then
    if command -v vcgencmd >/dev/null; then
      thr=$(vcgencmd get_throttled 2>/dev/null | cut -d= -f2)
      [[ -n $thr && $thr != 0x0 ]] && thr=$'  \e[1;31m⚡ throttled '"$thr"$' (dmpower)\e[0m' || thr=""
    fi
    printf '  \e[1m%-6s\e[0m %s  %s°C%s\n' Temp "$(_bar $((t * 100 / 85)) 25)" "$t" "$thr"
  fi

  read -r mt ma st sf < <(awk '/^MemTotal/ {t=$2} /^MemAvailable/ {a=$2} /^SwapTotal/ {st=$2} /^SwapFree/ {sf=$2} END {print t, a, st, sf}' /proc/meminfo)
  printf '  \e[1m%-6s\e[0m %s  %s / %s\n' RAM "$(_bar $(((mt - ma) * 100 / mt)) 25)" \
    "$(numfmt --to=iec $(((mt - ma) * 1024)))" "$(numfmt --to=iec $((mt * 1024)))"
  ((st > 0)) && printf '  \e[1m%-6s\e[0m %s  %s / %s\n' Swap "$(_bar $(((st - sf) * 100 / st)) 25)" \
    "$(numfmt --to=iec $(((st - sf) * 1024)))" "$(numfmt --to=iec $((st * 1024)))"

  printf '\n'; disks

  if command -v docker >/dev/null && docker info &>/dev/null; then
    local run all bad
    run=$(docker ps -q | wc -l); all=$(docker ps -aq | wc -l)
    bad=$(docker ps -a --format '{{.Names}}\t{{.Status}}' | grep -E 'Exited|Dead|unhealthy|Restarting')
    printf '\n  \e[1mDocker\e[0m  \e[32m%s corriendo\e[0m \e[2m/ %s\e[0m\n' "$run" "$all"
    [ -n "$bad" ] && awk -F'\t' '{ printf "    \033[31m✘ %-28s\033[0m \033[2m%s\033[0m\n", $1, $2 }' <<< "$bad"
  fi

  failed=$(systemctl list-units --state=failed --no-legend --plain 2>/dev/null | awk '{print $1}')
  if [ -z "$failed" ]; then printf '\n  \e[1mSystemd\e[0m \e[32m✔ sin servicios fallados\e[0m\n'
  else
    printf '\n  \e[1mSystemd\e[0m \e[31m%s fallados\e[0m \e[2m(sfailed para el detalle)\e[0m\n' "$(wc -l <<< "$failed")"
    printf '    \e[31m✘ %s\e[0m\n' $failed
  fi
  type health_extra &>/dev/null && health_extra
  printf '\n'
}

## sfailed [-u] [líneas] — servicios fallados con motivo y log
sfailed() {
  [[ $1 == -h || $1 == --help ]] && { _usage sfailed; return; }
  local scope=() n=5 u units
  [[ $1 == -u || $1 == --user ]] && { scope=(--user); shift; }
  [[ $1 =~ ^[0-9]+$ ]] && n=$1

  units=$(systemctl "${scope[@]}" list-units --state=failed --no-legend --plain | awk '{print $1}')
  [[ -z $units ]] && { _ok "No hay servicios fallados"; return 0; }

  for u in $units; do
    systemctl "${scope[@]}" show "$u" \
      -p Id -p Description -p Result -p ExecMainStatus -p ExecMainCode -p StateChangeTimestamp |
    awk '
      { k = substr($0, 1, index($0, "=") - 1); v[k] = substr($0, index($0, "=") + 1) }
      END {
        m["exit-code"]       = "el proceso terminó con código distinto de 0"
        m["signal"]          = "el proceso fue matado por una señal"
        m["core-dump"]       = "el proceso crasheó (core dump)"
        m["timeout"]         = "se pasó del timeout (arranque/parada)"
        m["start-limit-hit"] = "se reinició demasiadas veces seguidas"
        m["resources"]       = "faltan recursos (binario, archivo, permisos, puerto...)"
        m["oom-kill"]        = "matado por falta de memoria (OOM)"
        m["watchdog"]        = "no respondió al watchdog"
        m["exec-condition"]  = "falló ExecCondition"
        m["protocol"]        = "error de protocolo con systemd (sd_notify/PIDFile)"
        c[1] = "exited"; c[2] = "killed"; c[3] = "dumped"

        r = v["Result"]
        printf "\n\033[1;31m✘ %s\033[0m  \033[2m%s\033[0m\n", v["Id"], v["Description"]
        printf "  \033[1m%-8s\033[0m %s → %s\n", "Motivo:", r, (r in m ? m[r] : "?")
        printf "  \033[1m%-8s\033[0m %s=%s\n",  "Salida:", (v["ExecMainCode"] in c ? c[v["ExecMainCode"]] : "code"), v["ExecMainStatus"]
        printf "  \033[1m%-8s\033[0m %s\n",     "Cuándo:", v["StateChangeTimestamp"]
      }'
    journalctl "${scope[@]}" -u "$u" -b -n "$n" -o cat --no-pager 2>/dev/null |
      awk '{ printf "  \033[33m│\033[0m %s\n", $0 }'
  done
  printf '\n'
}
