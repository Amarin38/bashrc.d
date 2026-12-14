_GLFMT='%C(yellow)%h%C(reset) %C(bold)%s%C(reset) %C(dim)· %an, %ar%C(reset)%C(auto)%d'

## gs — status corto
alias gs='git status -sb'
## gl / gla — log en grafo (rama actual / todas)
alias gl="git log --graph --format='$_GLFMT' -20"
alias gla="git log --graph --format='$_GLFMT' --all -30"
## gd / gds — diff sin stage / en stage
alias gd='git diff'
alias gds='git diff --staged'
## gc "<msg>" / gca — commit / agrega al último commit sin cambiar el mensaje
alias gc='git commit -m'
alias gca='git commit --amend --no-edit'
## gp / gpl — push / pull con rebase
alias gp='git push'
alias gpl='git pull --rebase'
## gundo — deshace el último commit (los cambios quedan en stage)
gundo() {
  local last; last=$(git log -1 --format='%h %s') || return
  git reset --soft HEAD~1 && _ok "Deshecho: $last (los cambios quedan en stage)"
}
## gbr — ramas ordenadas por último commit
alias gbr='git branch --sort=-committerdate --format="%(HEAD) %(color:yellow)%(refname:short)%(color:reset) %(color:dim)· %(committerdate:relative) · %(subject)%(color:reset)"'
## groot — va a la raíz del repo
groot() { cd "$(git rev-parse --show-toplevel)" || return; }
## gprune — borra las ramas locales ya mergeadas en la actual
gprune() {
  local b x
  b=$(git branch --merged | grep -vE '^[*+]|\b(main|master|develop)$' | sed 's/^ *//')
  [ -z "$b" ] && { _ok "No hay ramas para borrar"; return; }
  while read -r x; do git branch -d "$x" >/dev/null && _ok "Borrada $x"; done <<< "$b"
}
