[[ $- != *i* ]] && return

BASH_CFG="$HOME/.config/bash"

MODULES=(base files)
[ -f "$BASH_CFG/profile" ] && PROFILE=$(<"$BASH_CFG/profile")
if [ -n "$PROFILE" ] && [ -f "$BASH_CFG/profiles/$PROFILE.sh" ]; then
  source "$BASH_CFG/profiles/$PROFILE.sh"
else
  printf '\e[1;33m!\e[0m bashrc: sin perfil válido, cargando lo mínimo (elegí uno con: profile <nombre>)\n' >&2
fi

# Sin duplicados (los perfiles se heredan) y dev siempre al final (SDKMAN)
declare -A _seen; _order=()
for m in "${MODULES[@]}"; do
  [[ $m == dev || -n ${_seen[$m]} ]] && continue
  _seen[$m]=1; _order+=("$m")
done
[[ " ${MODULES[*]} " == *" dev "* ]] && _order+=(dev)
MODULES=("${_order[@]}"); unset _seen _order

for m in "${MODULES[@]}"; do
  if [ -f "$BASH_CFG/modules/$m.sh" ]; then source "$BASH_CFG/modules/$m.sh"
  else printf '\e[1;31m✘\e[0m bashrc: no existe el módulo "%s"\n' "$m" >&2; fi
done
unset m

[ -f "$BASH_CFG/local.sh" ] && source "$BASH_CFG/local.sh"

# profile            → muestra el actual y los disponibles
# profile <nombre>   → lo cambia y recarga
profile() {
  local f n desc mods
  if [ -z "$1" ]; then
    printf '\n  \e[1;97;44m PROFILE \e[0m \e[1m%s\e[0m\n\n' "${PROFILE:-ninguno}"
    for f in "$BASH_CFG"/profiles/*.sh; do
      n=${f##*/}; n=${n%.sh}
      desc=$(head -1 "$f" | sed 's/^# *//')
      if [ "$n" = "$PROFILE" ]; then
        printf '  \e[1;32m●\e[0m \e[1;32m%-11s\e[0m %s\n' "$n" "$desc"
      else
        printf '  \e[2m○\e[0m \e[1m%-11s\e[0m \e[2m%s\e[0m\n' "$n" "$desc"
      fi
    done
    printf '\n  \e[2mmódulos: %s\e[0m\n\n' "${MODULES[*]}"
    return
  fi
  [ -f "$BASH_CFG/profiles/$1.sh" ] || { printf '\e[1;31m✘\e[0m No existe el perfil "%s"\n' "$1"; profile; return 1; }
  echo "$1" > "$BASH_CFG/profile"
  printf '\e[1;32m✔\e[0m Perfil: %s\n' "$1"
  exec bash
}
