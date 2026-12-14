## pkgu — actualiza todo el sistema
## pkgi <paquete...> / pkgr <paquete...> — instala / desinstala (con dependencias)
## pkgs <texto> — busca en los repos
## pkgo — lista y elimina dependencias huérfanas
## pkgc — limpia la caché de paquetes
## pkgw <comando|archivo> — a qué paquete pertenece

_pkg_reboot() { type needreboot &>/dev/null && needreboot; }

if command -v pacman >/dev/null; then
  _AUR=$(command -v paru || command -v yay)
  pkgu() {
    _title "Actualizando el sistema"
    if [ -n "$_AUR" ]; then "$_AUR" -Syu; else _root pacman -Syu; fi && _ok "Sistema actualizado" && _pkg_reboot
  }
  pkgi() { _args 1 "$@" || return; if [ -n "$_AUR" ]; then "$_AUR" -S "$@"; else _root pacman -S "$@"; fi; }
  pkgr() { _args 1 "$@" || return; _root pacman -Rns "$@"; }
  pkgs() { _args 1 "$@" || return; "${_AUR:-pacman}" -Ss "$@"; }
  pkgo() {
    local p; p=$(pacman -Qdtq) || { _ok "No hay huérfanos"; return; }
    _title "$(wc -l <<< "$p") huérfanos"; printf '  \e[33m%s\e[0m\n' $p
    _root pacman -Rns $p
  }
  pkgc() {
    command -v paccache >/dev/null || { _err "Falta paccache (pacman-contrib)"; return 1; }
    _run -q "Dejando las 2 últimas versiones de cada paquete" _root paccache -rk2 &&
      _run -q "Borrando la caché de paquetes desinstalados" _root paccache -ruk0
  }
  pkgw() { _args 1 "$@" || return; pacman -Qo "$(command -v "$1" || echo "$1")"; }

elif command -v apt-get >/dev/null; then
  pkgu() {
    _run -q "Actualizando índices" _root apt-get update || return
    local list n
    list=$(apt list --upgradable 2>/dev/null | tail -n +2)
    n=$(grep -c . <<< "$list")
    if ((n == 0)); then _ok "Ya está todo actualizado"; _pkg_reboot; return; fi
    _title "$n paquetes para actualizar"
    awk -F'[ /]' '{ old = $NF; sub(/\]$/, "", old); printf "  \033[1;36m%-34s\033[0m \033[2m%s\033[0m → \033[32m%s\033[0m\n", $1, old, $3 }' <<< "$list"
    printf '\n'
    _root apt-get full-upgrade && _ok "Sistema actualizado" && _pkg_reboot
  }
  pkgi() { _args 1 "$@" || return; _root apt-get install "$@"; }
  pkgr() { _args 1 "$@" || return; _root apt-get purge "$@" && _run -q "Quitando dependencias sin uso" _root apt-get autoremove --purge -y; }
  pkgs() { _args 1 "$@" || return; apt search "$@" 2>/dev/null; }
  pkgo() {
    local p; p=$(apt-get -s autoremove 2>/dev/null | awk '/^Remv/ {print $2}')
    [ -z "$p" ] && { _ok "No hay huérfanos"; return; }
    _title "$(wc -l <<< "$p") huérfanos"; printf '  \e[33m%s\e[0m\n' $p
    _root apt-get autoremove --purge
  }
  pkgc() { _run -q "Limpiando la caché de apt" _root apt-get clean; }
  pkgw() { _args 1 "$@" || return; dpkg -S "$(readlink -f "$(command -v "$1" || echo "$1")")"; }

elif command -v dnf >/dev/null; then
  pkgu() { _title "Actualizando el sistema"; _root dnf upgrade --refresh && _ok "Sistema actualizado"; }
  pkgi() { _args 1 "$@" || return; _root dnf install "$@"; }
  pkgr() { _args 1 "$@" || return; _root dnf remove "$@"; }
  pkgs() { _args 1 "$@" || return; dnf search "$@"; }
  pkgo() { _root dnf autoremove; }
  pkgc() { _run -q "Limpiando la caché de dnf" _root dnf clean all; }
  pkgw() { _args 1 "$@" || return; rpm -qf "$(command -v "$1" || echo "$1")"; }
fi
