[[ $- != *i* ]] && return

BASH_CFG="$HOME/.config/bash"

MODULOS=(base archivos)
[ -f "$BASH_CFG/perfil" ] && PERFIL=$(<"$BASH_CFG/perfil")
if [ -n "$PERFIL" ] && [ -f "$BASH_CFG/perfiles/$PERFIL.sh" ]; then
  source "$BASH_CFG/perfiles/$PERFIL.sh"
else
  echo "bashrc: sin perfil válido, cargando lo mínimo (cambialo con: perfil <nombre>)" >&2
fi

# Sin duplicados (los perfiles se heredan) y dev siempre al final (SDKMAN)
declare -A _visto; _orden=()
for m in "${MODULOS[@]}"; do
  [[ $m == dev || -n ${_visto[$m]} ]] && continue
  _visto[$m]=1; _orden+=("$m")
done
[[ " ${MODULOS[*]} " == *" dev "* ]] && _orden+=(dev)
MODULOS=("${_orden[@]}"); unset _visto _orden

for m in "${MODULOS[@]}"; do
  if [ -f "$BASH_CFG/modules/$m.sh" ]; then source "$BASH_CFG/modules/$m.sh"
  else echo "bashrc: no existe el módulo '$m'" >&2; fi
done
unset m

[ -f "$BASH_CFG/local.sh" ] && source "$BASH_CFG/local.sh"

# perfil            → muestra el actual y los disponibles
# perfil <nombre>   → lo cambia y recarga
perfil() {
  local f n
  if [ -z "$1" ]; then
    echo "Perfil actual: ${PERFIL:-ninguno}"
    for f in "$BASH_CFG"/perfiles/*.sh; do
      n=${f##*/}; n=${n%.sh}
      printf '  %s %-11s %s\n' "$([ "$n" = "$PERFIL" ] && echo '●' || echo ' ')" "$n" "$(head -1 "$f" | sed 's/^# *//')"
    done
    return
  fi
  [ -f "$BASH_CFG/perfiles/$1.sh" ] || { echo "No existe el perfil '$1'"; perfil; return 1; }
  echo "$1" > "$BASH_CFG/perfil" && exec bash
}
