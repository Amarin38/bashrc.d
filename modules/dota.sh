DOTA=/mnt/HDD/estadisticas_dota_app
DOTA_API=/mnt/HDD/estadisticas_dota_api
SCRAPER=/mnt/HDD/data_scraper_sistema
BACKUP_DIR=/mnt/BACKUP/postgres

## hdd / backup / dota — ir a /mnt/HDD, /mnt/BACKUP o a la app
alias hdd='cd /mnt/HDD'
alias backup='cd /mnt/BACKUP'
alias dota='cd $DOTA'
## code / javacode — tmux con nvim en el scraper / en la API Java
alias code='newtmux code $SCRAPER "nvim .; exec \$SHELL"'
alias javacode='newtmux java_api $DOTA_API "nvim .; exec \$SHELL"'
## timers — timers de carga
alias timers="systemctl list-timers 'carga-*'"

health_extra() {
  printf '\n  \e[1mCarga\e[0m\n'
  systemctl list-timers 'carga-*' --no-pager --no-legend 2>/dev/null |
    awk '{ printf "    \033[36m%-26s\033[0m \033[2mpróxima: %s %s %s\033[0m\n", $(NF-1), $1, $2, $3 }'
}

# ── Compose ──
## dc / dct <args> — docker compose de producción / de test, desde cualquier lado
dc()  { ( cd "$DOTA" && docker compose "$@" ); }
dct() { ( cd "$DOTA" && docker compose -p estadisticas_test --env-file .env.test -f docker-compose.test.yaml "$@" ); }

## dlog [servicio...] — logs del compose de producción
dlog() { dc logs -f --tail 100 "$@"; }
## dsh <servicio> — shell dentro de un servicio del compose
dsh() { _args 1 "$@" || return; dc exec "$1" sh; }

## api-test-up / api-test-down — levanta (con build) / baja la API de test
api-test-up()   { _run -q "Build y arranque de la API de test" dct up -d --build api-test; }
api-test-down() { _run -q "Bajando la API de test" dct down; }
## spring-up — rebuild y arranque de la API Java
spring-up() { _run -q "Build y arranque de la API Java" dc up -d --build spring && dps; }
## deploy / deploy-test — scripts de despliegue
alias deploy='ACTUALIZAR=1 ~/Scripts/deploy/production.sh'
alias deploy-test='~/Scripts/deploy/test.sh'

## update — dietpi-update + pull, recreación del compose y limpieza
update() {
  _title "DietPi"
  dietpi-update || return
  _title "Contenedores"
  _run -q "Bajando imágenes" dc pull &&
    _run -q "Recreando contenedores" dc up -d &&
    _run -q "Borrando imágenes viejas" docker image prune -f &&
    printf '\n' && dps
}

# ── Base de datos ──
## dpsql [-c "SQL"] — psql dentro del contenedor db
dpsql() {
  local t=()
  { [ -t 1 ] && [ $# -eq 0 ]; } || t=(-T)
  dc exec "${t[@]}" db sh -c 'exec psql -U "$POSTGRES_USER" -d "${POSTGRES_DB:-$POSTGRES_USER}" "$@"' sh "$@"
}

## dbsize [n] — tamaño total y tablas más pesadas, con barras
dbsize() {
  [[ $1 == -h || $1 == --help ]] && { _usage dbsize; return; }
  local r
  r=$(_run "Consultando la base" dpsql -At -F $'\t' -c "
    SELECT '_total', pg_database_size(current_database()), 0
    UNION ALL
    (SELECT relname, pg_total_relation_size(relid), n_live_tup
     FROM pg_stat_user_tables ORDER BY 2 DESC LIMIT ${1:-15});") || return
  awk -F'\t' "$_AWKLIB"'
    $1 == "_total" { printf "\n  \033[1;97;44m DB \033[0m \033[1m%s\033[0m\n\n", hsize($2); next }
    !max { max = $2 }
    { printf "  %-30s %8s  %s  \033[2m%s filas\033[0m\n", substr($1, 1, 30), hsize($2), bar(max ? $2 * 100 / max : 0, 20, 1), $3 }
    END { print "" }' <<< "$r"
}

## dbact — consultas activas y conexiones abiertas
dbact() {
  dpsql -c "SELECT pid, usename, client_addr, state,
                   date_trunc('second', now() - query_start) AS duracion,
                   left(query, 70) AS query
            FROM pg_stat_activity
            WHERE datname = current_database() AND pid <> pg_backend_pid()
            ORDER BY state, duracion DESC;"
}

## dbbackup [N] — pg_dump a $BACKUP_DIR, conserva los últimos N (14)
dbbackup() {
  [[ $1 == -h || $1 == --help ]] && { _usage dbbackup; return; }
  local keep="${1:-14}" f old
  mkdir -p "$BACKUP_DIR"
  f="$BACKUP_DIR/estadisticas_$(date +%F_%H%M).dump"
  if _run -q "Backup de la base" _dbdump "$f" && [ -s "$f" ]; then
    _dim "  $(du -h "$f" | cut -f1)  $f"
  else
    rm -f "$f"; _err "El backup quedó vacío"; return 1
  fi
  old=$(ls -1t "$BACKUP_DIR"/estadisticas_*.dump | tail -n +"$((keep + 1))")
  [ -n "$old" ] && xargs -r rm -- <<< "$old" && _dim "  rotados: $(wc -l <<< "$old") backups viejos"
}
_dbdump() { dc exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -Fc "${POSTGRES_DB:-$POSTGRES_USER}"' > "$1"; }

## dbls — backups guardados, del más nuevo al más viejo
dbls() {
  find "$BACKUP_DIR" -maxdepth 1 -name 'estadisticas_*.dump' -printf '%T@\t%s\t%f\n' 2>/dev/null | sort -rn |
    awk -F'\t' "$_AWKLIB"'
      { printf "  %s  %8s  \033[2m%s\033[0m\n", (NR == 1 ? "\033[1;32m●\033[0m" : "\033[2m○\033[0m"), hsize($2), $3; tot += $2 }
      END { if (NR) printf "\n  \033[1m%d\033[0m backups · %s\n", NR, hsize(tot); else print "  (sin backups)" }'
}

# ── Carga ──
## etlrun [nombre] — lista los servicios carga-* o lanza uno y sigue su log
etlrun() {
  [[ $1 == -h || $1 == --help ]] && { _usage etlrun; return; }
  if [ -z "$1" ]; then
    printf '\n'
    systemctl list-units --all --no-legend --plain 'carga-*.service' | awk '
      { n = $1; sub(/^carga-/, "", n); sub(/\.service$/, "", n)
        c = ($3 == "active") ? "33" : ($3 == "failed") ? "31" : "2"
        printf "  \033[%sm●\033[0m \033[1m%-20s\033[0m \033[2m%s/%s\033[0m\n", c, n, $3, $4 }'
    printf '\n  \e[2metlrun <nombre> para lanzar una\e[0m\n\n'
    return
  fi
  _root systemctl start --no-block "carga-$1.service" || return
  _ok "carga-$1 lanzada (Ctrl+C deja de seguir el log, la carga sigue)"
  SYSTEMD_COLORS=1 journalctl -fu "carga-$1.service" -n 20 -o cat
}

## etllogs — sigue carga.log con colores
etllogs() {
  local f=$SCRAPER/logs/carga.log
  [ -f "$f" ] || { _err "No existe $f"; return 1; }
  printf '\e[1;97;45m CARGA \e[0m  %s\n' "$f"
  tail -n 30 -F "$f" | awk -W interactive '
  {
    gsub(/✗|ERROR|Traceback/, "\033[1;31m&\033[0m")
    gsub(/⚠/,                 "\033[1;33m&\033[0m")
    gsub(/✔/,                 "\033[1;32m&\033[0m")
    print
  }'
}

# ── Logs ──
## apilogs [test|prod|java] [n] — logs de la API con colores
apilogs() {
  [[ $1 == -h || $1 == --help ]] && { _usage apilogs; return; }
  local env="${1:-test}" n="${2:-40}" c label
  case "$env" in
    test) c=estadisticas_test-api-test-1;   label=$'\033[1;97;44m API TEST \033[0m' ;;
    prod) c=estadisticas_dota_app-api-1;    label=$'\033[1;97;41m API PRODUCCIÓN \033[0m' ;;
    java) c=estadisticas_dota_app-spring-1; label=$'\033[1;97;42m API JAVA \033[0m' ;;
    *) _usage apilogs; return 1 ;;
  esac
  docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null | grep -q true \
    || { _err "El contenedor $c no está corriendo"; return 1; }
  echo "$label  $c"
  docker logs -f --tail "$n" "$c" 2>&1 | awk -W interactive '
  {
    if (sub(/^INFO: +[0-9.]+:[0-9]+ - "/, "")) sub(/ HTTP\/[0-9.]+"/, "")
    else sub(/^INFO: +/, "")

    gsub(/(ERROR|FATAL|SEVERE)/, "\033[1;31m&\033[0m")
    gsub(/(WARNING|WARN)/,       "\033[1;33m&\033[0m")
    gsub(/^(GET|POST|PUT|PATCH|DELETE)/, "\033[1;35m&\033[0m")
    gsub(/ 2[0-9][0-9] /, "\033[32m&\033[0m")
    gsub(/ 3[0-9][0-9] /, "\033[36m&\033[0m")
    gsub(/ 4[0-9][0-9] /, "\033[33m&\033[0m")
    gsub(/ 5[0-9][0-9] /, "\033[1;31m&\033[0m")
    print
    fflush()
  }'
}

## devlogs [test|prod] — Vite + logs de la API en la misma terminal
devlogs() {
  local env="${1:-test}" front=$SCRAPER/frontend
  trap 'pkill -f "node_modules/.bin/vite" 2>/dev/null; trap - INT; return' INT
  ( cd "$front" && FORCE_COLOR=1 npm run dev -- --clearScreen false 2>&1 </dev/null ) \
    | sed -u $'s/^/\033[1;30;46m VITE \033[0m /' &
  apilogs "$env"
  pkill -f "node_modules/.bin/vite" 2>/dev/null
}

## logs — sesión tmux con API test, API prod, carga y Vite
logs() {
  local s="logs"
  if tmux has-session -t "=$s" 2>/dev/null; then
    tmux attach -t "=$s"
  else
    tmux new -s "$s" \
      -c "$DOTA" "bash -ic 'apilogs test; exec \$SHELL'" \; \
      set-option -w pane-border-status top \; \
      select-pane -T "API TEST" \; \
      split-window -h \
      -c "$DOTA" "bash -ic 'apilogs prod; exec \$SHELL'" \; \
      select-pane -T "API PRODUCCIÓN" \; \
      split-window -v \
      -c "$SCRAPER" "bash -ic 'etllogs; exec \$SHELL'" \; \
      select-pane -T "CARGA" \; \
      select-pane -L \; \
      split-window -v \
      -c "$SCRAPER/frontend" "bash -ic 'npm run dev; exec \$SHELL'" \; \
      select-pane -T "VITE"
  fi
}
