## dps [-a] — contenedores con estado coloreado y puertos limpios
dps() {
  docker ps "$@" --format '{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' | awk -F'\t' '
  BEGIN { split("NAME IMAGE STATUS", h, " "); for (j=1;j<=3;j++) w[j]=length(h[j]) }
  {
    n = split($4, p, ", "); ports = ""; delete seen
    for (i=1; i<=n; i++) {
      s = p[i]
      if (s ~ /^\[::\]/ || s !~ /->/) continue
      sub(/^0\.0\.0\.0:/, "", s); sub(/\/tcp$/, "", s); sub(/->/, "→", s)
      if (!(s in seen)) { seen[s]=1; ports = ports (ports ? ", " : "") s }
    }
    img = $2; sub(/:latest$/, "", img)
    r[NR,1]=$1; r[NR,2]=img; r[NR,3]=$3; r[NR,4]=(ports ? ports : "-")
    for (j=1; j<=3; j++) if (length(r[NR,j]) > w[j]) w[j] = length(r[NR,j])
  }
  END {
    printf "  \033[1m  %-*s  %-*s  %-*s  %s\033[0m\n", w[1],"NAME", w[2],"IMAGE", w[3],"STATUS", "PORTS"
    for (i=1; i<=NR; i++) {
      c = (r[i,3] ~ /Exited|Dead/) ? "31" : (r[i,3] ~ /unhealthy|Restarting/) ? "33" : "32"
      printf "  \033[%sm●\033[0m %-*s  \033[2m%-*s\033[0m  \033[%sm%-*s\033[0m  %s\n", c, w[1],r[i,1], w[2],r[i,2], c, w[3],r[i,3], r[i,4]
    }
  }'
}

## dstats — CPU y RAM por contenedor, con barras
dstats() {
  _run "Leyendo estadísticas" docker stats --no-stream --format '{{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}' |
    sort -t$'\t' -k4,4rn | awk -F'\t' "$_AWKLIB"'
    NR == 1 { printf "  \033[1m%-28s %-20s %-20s %s\033[0m\n", "NAME", "CPU", "MEM", "" }
    { c = $2 + 0; m = $4 + 0; split($3, mu, " / ")
      printf "  %-28s %s %5.1f%%  %s %5.1f%%  \033[2m%s\033[0m\n", substr($1, 1, 28), bar(c, 12), c, bar(m, 12), m, mu[1] }'
}

## dex <contenedor> — shell dentro (bash o sh)
dex() { _args 1 "$@" || return; docker exec -it "$1" sh -c 'command -v bash >/dev/null && exec bash || exec sh'; }

## dlogs <contenedor> [n] — sigue los logs
dlogs() { _args 1 "$@" || return; docker logs -f --tail "${2:-100}" "$1"; }

## dip — redes e IPs internas de los contenedores
dip() {
  docker ps -q | xargs -r docker inspect -f '{{.Name}}{{range $k, $v := .NetworkSettings.Networks}} {{$k}}={{$v.IPAddress}}{{end}}' |
    sed 's#^/##' | sort | awk '{ printf "  \033[1m%-28s\033[0m", $1; for (i = 2; i <= NF; i++) { split($i, a, "="); printf " \033[36m%s\033[0m \033[2m%s\033[0m ", a[2], a[1] } print "" }'
}

## dcu / dcd / dcr / dcl — compose del directorio actual: up -d, down, restart, logs
alias dcu='docker compose up -d'
alias dcd='docker compose down'
alias dcr='docker compose restart'
alias dcl='docker compose logs -f --tail 100'

## dpull — actualiza las imágenes del compose actual, recrea y limpia
dpull() {
  docker compose config -q 2>/dev/null || { _err "No hay un compose válido en $PWD"; return 1; }
  _run -q "Bajando imágenes" docker compose pull &&
    _run -q "Recreando contenedores" docker compose up -d --remove-orphans &&
    _run -q "Borrando imágenes viejas" docker image prune -f &&
    printf '\n' && docker compose ps --format 'table {{.Service}}\t{{.Status}}'
}

## ddf — espacio que usa docker
alias ddf='docker system df'
## dprune — borra imágenes colgadas y caché de build, y muestra cuánto liberó
dprune() {
  local a b
  a=$(_run "Borrando imágenes colgadas" docker image prune -f | awk '/^Total/ { print $NF }') || return
  b=$(_run "Borrando caché de build" docker builder prune -f | awk '/^Total/ { print $NF }') || return
  _ok "Liberado: imágenes ${a:-0B} · build ${b:-0B}"
}
