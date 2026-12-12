## copiar / pegar — portapapeles (Wayland o X11): echo hola | copiar
if command -v wl-copy >/dev/null; then
  alias copiar='wl-copy' pegar='wl-paste'
elif command -v xclip >/dev/null; then
  alias copiar='xclip -selection clipboard' pegar='xclip -selection clipboard -o'
fi
## abrir <archivo|url> — abre con la app predeterminada
abrir() { xdg-open "$@" >/dev/null 2>&1 & disown; }
## bateria — estado de la batería
bateria() { upower -i "$(upower -e | grep -m1 BAT)" | grep -E 'state|percentage|time to|capacity'; }
## temps — temperaturas de CPU, GPU y discos
alias temps='sensors'
## wifi — redes Wi-Fi disponibles
alias wifi='nmcli -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list'
## sesion_user — servicios de usuario fallados
alias sesion_user='sfailed -u'
