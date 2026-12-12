#!/usr/bin/env bash
# Uso: ~/.config/bash/install.sh [perfil]
set -e
CFG="$HOME/.config/bash"
nombres=(); etiquetas=()
for f in "$CFG"/perfiles/*.sh; do
  n=${f##*/}; n=${n%.sh}
  nombres+=("$n"); etiquetas+=("$(printf '%-11s %s' "$n" "$(head -1 "$f" | sed 's/^# *//')")")
done

if [ -n "$1" ]; then
  elegido=$1
else
  echo "Elegí un perfil:"
  PS3="> "
  select e in "${etiquetas[@]}"; do [ -n "$e" ] && { elegido=${nombres[REPLY-1]}; break; }; done
fi

[ -f "$CFG/perfiles/$elegido.sh" ] || { echo "No existe el perfil '$elegido'"; exit 1; }
echo "$elegido" > "$CFG/perfil"

if [ -f ~/.bashrc ] && [ ! -L ~/.bashrc ]; then
  mv ~/.bashrc ~/.bashrc.bak && echo "Backup del anterior: ~/.bashrc.bak"
fi
ln -sfn "$CFG/bashrc" ~/.bashrc
echo "Listo: perfil '$elegido'. Abrí una terminal nueva o corré: exec bash"
