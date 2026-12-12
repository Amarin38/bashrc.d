## actualizar — actualiza todo el sistema
## instalar <paq...> / quitar <paq...> — instala / desinstala (con dependencias)
## buscar <texto> — busca en los repos
## huerfanos — elimina dependencias que ya no usa nada
## limpiar_paquetes — limpia la caché de paquetes
## que_paquete <comando|archivo> — a qué paquete pertenece
if command -v pacman >/dev/null; then
  _AUR=$(command -v paru || command -v yay)
  actualizar() { if [ -n "$_AUR" ]; then "$_AUR" -Syu; else _root pacman -Syu; fi; }
  instalar()   { if [ -n "$_AUR" ]; then "$_AUR" -S "$@"; else _root pacman -S "$@"; fi; }
  quitar()     { _root pacman -Rns "$@"; }
  buscar()     { "${_AUR:-pacman}" -Ss "$@"; }
  huerfanos()  { local p; p=$(pacman -Qdtq) || { echo "No hay huérfanos"; return; }; _root pacman -Rns $p; }
  limpiar_paquetes() { _root paccache -rk2 && _root paccache -ruk0; }
  que_paquete() { pacman -Qo "$(command -v "$1" || echo "$1")"; }
elif command -v apt >/dev/null; then
  actualizar() { _root apt update && _root apt full-upgrade; }
  instalar()   { _root apt install "$@"; }
  quitar()     { _root apt purge "$@" && _root apt autoremove --purge; }
  buscar()     { apt search "$@" 2>/dev/null; }
  huerfanos()  { _root apt autoremove --purge; }
  limpiar_paquetes() { _root apt clean; }
  que_paquete() { dpkg -S "$(readlink -f "$(command -v "$1" || echo "$1")")"; }
elif command -v dnf >/dev/null; then
  actualizar() { _root dnf upgrade --refresh; }
  instalar()   { _root dnf install "$@"; }
  quitar()     { _root dnf remove "$@"; }
  buscar()     { dnf search "$@"; }
  huerfanos()  { _root dnf autoremove; }
  limpiar_paquetes() { _root dnf clean all; }
  que_paquete() { rpm -qf "$(command -v "$1" || echo "$1")"; }
fi
