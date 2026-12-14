## clipcopy / clippaste — portapapeles (Wayland o X11): echo hola | clipcopy
if command -v wl-copy >/dev/null; then
  alias clipcopy='wl-copy' clippaste='wl-paste'
elif command -v xclip >/dev/null; then
  alias clipcopy='xclip -selection clipboard' clippaste='xclip -selection clipboard -o'
fi

## open <archivo|url> — abre con la app predeterminada
open() { _args 1 "$@" || return; (xdg-open "$@" >/dev/null 2>&1 &); }

## battery — batería: carga, estado y tiempo restante
battery() {
  local b; b=$(upower -e 2>/dev/null | grep -m1 BAT) || { _warn "No hay batería"; return 1; }
  upower -i "$b" | awk -F': *' "$_AWKLIB"'
    /percentage/  { p = $2 + 0 }
    /state/       { s = $2 }
    /time to/     { t = $2; tl = ($1 ~ /empty/) ? "restante" : "para cargar" }
    /capacity/    { c = $2 + 0 }
    END {
      ic = (s == "charging") ? "⚡" : (s == "fully-charged") ? "✔" : "🔋"
      printf "\n  %s %s \033[1m%d%%\033[0m  \033[2m%s%s · salud %d%%\033[0m\n\n", ic, bar(p, 25, 2), p, s, (t ? " · " t " " tl : ""), c
    }'
}

## temps — temperaturas con barras (lm-sensors)
temps() {
  command -v sensors >/dev/null || { _err "Falta lm-sensors"; return 1; }
  sensors 2>/dev/null | awk "$_AWKLIB"'
    /^[A-Za-z0-9_-]+$/ { chip = $0; next }
    /°C/ {
      split($0, a, ":"); v = a[2]; gsub(/[^0-9.+-]/, " ", v); split(v, b, " "); t = b[1] + 0
      if (chip != last) { printf "\n  \033[1;36m%s\033[0m\n", chip; last = chip }
      printf "    %-18s %s %5.1f°C\n", substr(a[1], 1, 18), bar(t * 100 / 90, 20), t
    }
    END { print "" }'
}

## wifi — redes Wi-Fi con intensidad de señal
wifi() {
  nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list 2>/dev/null | awk -F: "$_AWKLIB"'
    BEGIN { print "" }
    $2 != "" && !seen[$2]++ {
      printf "  %s %-30s %s %3d%%  \033[2m%s\033[0m\n", ($1 == "*" ? "\033[1;32m●\033[0m" : " "), substr($2, 1, 30), bar($3, 15, 2), $3, ($4 ? $4 : "abierta")
    }
    END { print "" }'
}
