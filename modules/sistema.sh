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
## sre <unidad> — reinicia un servicio y muestra su estado
sre() { _root systemctl restart "$1" && systemctl status "$1" --no-pager -n 10; }
## slog <unidad> [n] — sigue el log de un servicio
slog() { journalctl -fu "$1" -n "${2:-50}"; }
## errores [horas] — errores del journal de las últimas N horas (24)
errores() { journalctl -p err --since "${1:-24} hours ago" --no-pager -o short-iso | tail -n 60; }
## arranque — qué tardó más en arrancar
alias arranque='systemd-analyze && systemd-analyze blame | head -15'
## topmem / topcpu — procesos que más consumen
alias topmem='ps -eo pid,user,%mem,rss,comm --sort=-%mem | head -15'
alias topcpu='ps -eo pid,user,%cpu,comm --sort=-%cpu | head -15'

## estado — resumen: temperatura, RAM, discos, contenedores, servicios fallados
estado() {
  local t thr
  t=$(awk '{printf "%.1f°C", $1/1000}' /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
  if command -v vcgencmd >/dev/null; then
    thr=$(vcgencmd get_throttled 2>/dev/null | cut -d= -f2)
    [[ -n $thr && $thr != 0x0 ]] && thr=$'\e[1;31m'"$thr (ver dmpower)"$'\e[0m'
  fi
  printf '\e[1;36m── Sistema ──\e[0m\n'
  echo "$(uptime -p)   Temp: ${t:-?}${thr:+   Throttled: $thr}"
  free -h | awk 'NR==2 {r=$3" / "$2} NR==3 {s=$3" / "$2} END {print "RAM: " r "   Swap: " s}'
  df -h --output=target,used,size,pcent -x tmpfs -x devtmpfs -x overlay -x efivarfs -x squashfs 2>/dev/null
  if type dps &>/dev/null && command -v docker >/dev/null; then
    printf '\n\e[1;36m── Contenedores ──\e[0m\n'; dps -a
  fi
  printf '\n\e[1;36m── Servicios fallados ──\e[0m\n'; sfailed 3
  type estado_extra &>/dev/null && estado_extra
}

## sfailed [-u] [líneas] — servicios fallados con motivo y log
sfailed() {
  local scope=() n=5 u units
  [[ $1 == -u || $1 == --user ]] && { scope=(--user); shift; }
  [[ $1 =~ ^[0-9]+$ ]] && n=$1

  units=$(systemctl "${scope[@]}" list-units --state=failed --no-legend --plain | awk '{print $1}')
  [[ -z $units ]] && { printf '\e[32m✔ No hay servicios fallados\e[0m\n'; return 0; }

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
        printf "\033[1;31m✖ %s\033[0m  \033[2m%s\033[0m\n", v["Id"], v["Description"]
        printf "  \033[1m%-8s\033[0m %s → %s\n", "Motivo:", r, (r in m ? m[r] : "?")
        printf "  \033[1m%-8s\033[0m %s=%s\n",  "Salida:", (v["ExecMainCode"] in c ? c[v["ExecMainCode"]] : "code"), v["ExecMainStatus"]
        printf "  \033[1m%-8s\033[0m %s\n",     "Cuándo:", v["StateChangeTimestamp"]
      }'
    journalctl "${scope[@]}" -u "$u" -b -n "$n" -o cat --no-pager 2>/dev/null |
      awk '{ printf "  \033[33m│\033[0m %s\n", $0 }'
    echo
  done
}
