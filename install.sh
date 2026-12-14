#!/usr/bin/env bash
# Uso: ~/.config/bash/install.sh [perfil]
set -e
CFG="$HOME/.config/bash"
names=(); labels=()
for f in "$CFG"/profiles/*.sh; do
  n=${f##*/}; n=${n%.sh}
  names+=("$n"); labels+=("$(printf '%-11s %s' "$n" "$(head -1 "$f" | sed 's/^# *//')")")
done

if [ -n "$1" ]; then
  chosen=$1
else
  printf '\n  \e[1;97;44m BASH \e[0m Elegí un perfil:\n\n'
  PS3=$'\n> '
  select e in "${labels[@]}"; do [ -n "$e" ] && { chosen=${names[REPLY-1]}; break; }; done
fi

[ -f "$CFG/profiles/$chosen.sh" ] || { printf '\e[1;31m✘\e[0m No existe el perfil "%s"\n' "$chosen"; exit 1; }
echo "$chosen" > "$CFG/profile"

if [ -f ~/.bashrc ] && [ ! -L ~/.bashrc ]; then
  mv ~/.bashrc ~/.bashrc.bak
  printf '\e[1;32m✔\e[0m Backup del anterior: ~/.bashrc.bak\n'
fi
ln -sfn "$CFG/bashrc" ~/.bashrc
printf '\e[1;32m✔\e[0m Perfil "%s" instalado. Abrí una terminal nueva o corré: exec bash\n' "$chosen"
