## gs — status corto
alias gs='git status -sb'
## gl / gla — log en grafo (rama actual / todas)
alias gl='git log --graph --oneline --decorate -20'
alias gla='git log --graph --oneline --decorate --all -30'
## gd / gds — diff sin stage / en stage
alias gd='git diff'
alias gds='git diff --staged'
## gc "<msg>" / gca — commit / agrega al último commit sin cambiar mensaje
alias gc='git commit -m'
alias gca='git commit --amend --no-edit'
## gp / gpl — push / pull con rebase
alias gp='git push'
alias gpl='git pull --rebase'
## gundo — deshace el último commit (los cambios quedan en stage)
alias gundo='git reset --soft HEAD~1'
## gramas — ramas ordenadas por último commit
alias gramas='git branch --sort=-committerdate --format="%(committerdate:relative)%09%(refname:short)"'
## groot — va a la raíz del repo
groot() { cd "$(git rev-parse --show-toplevel)" || return; }
## gborrar_mergeadas — borra ramas locales ya mergeadas en la actual
gborrar_mergeadas() { git branch --merged | grep -vE '^\*|main|master|develop' | xargs -r git branch -d; }
