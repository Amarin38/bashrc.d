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
    printf "\033[1m%-*s  %-*s  %-*s  %s\033[0m\n", w[1],"NAME", w[2],"IMAGE", w[3],"STATUS", "PORTS"
    for (i=1; i<=NR; i++) {
      c = (r[i,3] ~ /Exited|Dead/) ? "\033[31m" : (r[i,3] ~ /unhealthy|Restarting/) ? "\033[33m" : "\033[32m"
      printf "%-*s  %-*s  %s%-*s\033[0m  %s\n", w[1],r[i,1], w[2],r[i,2], c, w[3],r[i,3], r[i,4]
    }
  }'
}
## dstats — CPU y RAM por contenedor
dstats() { docker stats --no-stream --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}'; }
## dex <contenedor> — shell dentro (bash o sh)
dex() { docker exec -it "$1" sh -c 'command -v bash >/dev/null && exec bash || exec sh'; }
## dlogs <contenedor> [n] — sigue los logs
dlogs() { docker logs -f --tail "${2:-100}" "$1"; }
## dip — IPs internas de los contenedores
dip() {
  docker ps -q | xargs -r docker inspect -f '{{.Name}}{{range $k, $v := .NetworkSettings.Networks}} {{$k}}={{$v.IPAddress}}{{end}}' |
    sed 's#^/##' | column -t
}
## dcu / dcd / dcr / dcl — compose del directorio actual: up -d, down, restart, logs
alias dcu='docker compose up -d'
alias dcd='docker compose down'
alias dcr='docker compose restart'
alias dcl='docker compose logs -f --tail 100'
## dpull — actualiza las imágenes del compose actual y recrea
alias dpull='docker compose pull && docker compose up -d && docker image prune -f'
## ddf / dprune — espacio usado / borra imágenes colgadas y caché de build
alias ddf='docker system df'
alias dprune='docker image prune -f && docker builder prune -f'
