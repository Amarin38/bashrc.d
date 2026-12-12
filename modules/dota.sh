DOTA=/mnt/HDD/estadisticas_dota_app
DOTA_API=/mnt/HDD/estadisticas_dota_api
SCRAPER=/mnt/HDD/data_scraper_sistema
BACKUP_DIR=/mnt/BACKUP/postgres

## hdd / backup / dota — ir a /mnt/HDD, /mnt/BACKUP o a la app
alias hdd='cd /mnt/HDD'
alias backup='cd /mnt/BACKUP'
alias dota='cd $DOTA'
## code / java_code — tmux con nvim en el scraper / en la API Java
alias code='newtmux code $SCRAPER "nvim .; exec \$SHELL"'
alias java_code='newtmux java_api $DOTA_API "nvim .; exec \$SHELL"'
## timers — timers de carga
alias timers="systemctl list-timers 'carga-*'"

estado_extra() { printf '\n\e[1;36m── Timers de carga ──\e[0m\n'; systemctl list-timers 'carga-*' --no-pager; }

# ── Compose ──
## dc / dct <args> — docker compose de producción / de test, desde cualquier lado
dc()  { ( cd "$DOTA" && docker compose "$@" ); }
dct() { ( cd "$DOTA" && docker compose -p estadisticas_test --env-file .env.test -f docker-compose.test.yaml "$@" ); }

## dlog [servicio...] — logs del compose de producción
dlog() { dc logs -f --tail 100 "$@"; }
## dsh <servicio> — shell dentro de un servicio del compose
dsh()  { dc exec "${1:?uso: dsh <servicio>}" sh; }

## api-test-up / api-test-down — levanta (con build) / baja la API de test
alias api-test-up='dct up -d --build api-test'
alias api-test-down='dct down'
## spring-up — rebuild y levanta la API Java
alias spring-up='dc up -d --build spring'
## deploy / deploy-test — scripts de despliegue
alias deploy='ACTUALIZAR=1 ~/Scripts/deploy/production.sh'
alias deploy-test='~/Scripts/deploy/test.sh'

## update — dietpi-update + pull y recreación del compose
update() {
  dietpi-update && dc pull && dc up -d && docker image prune -f
}

# ── BASE DE DATOS ──
## dpsql [-c "SQL"] — psql dentro del contenedor db
dpsql() {
  dc exec db sh -c 'exec psql -U "$POSTGRES_USER" -d "${POSTGRES_DB:-$POSTGRES_USER}" "$@"' sh "$@"
}

## db_size [n] — tablas más pesadas
db_size() {
  dpsql -c "SELECT relname AS tabla,
                   pg_size_pretty(pg_total_relation_size(relid)) AS total,
                   n_live_tup AS filas
            FROM pg_stat_user_tables
            ORDER BY pg_total_relation_size(relid) DESC
            LIMIT ${1:-15};"
}

## db_activity — consultas activas y conexiones abiertas
db_activity() {
  dpsql -c "SELECT pid, usename, client_addr, state,
                   now() - query_start AS duracion,
                   left(query, 80) AS query
            FROM pg_stat_activity
            WHERE datname = current_database() AND pid <> pg_backend_pid()
            ORDER BY state, duracion DESC;"
}

## db_backup [N] — pg_dump a $BACKUP_DIR, conserva los últimos N (14)
db_backup() {
  local keep="${1:-14}" f
  mkdir -p "$BACKUP_DIR"
  f="$BACKUP_DIR/estadisticas_$(date +%F_%H%M).dump"
  if dc exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -Fc "${POSTGRES_DB:-$POSTGRES_USER}"' > "$f" && [ -s "$f" ]; then
    printf '\e[32m✔ %s (%s)\e[0m\n' "$f" "$(du -h "$f" | cut -f1)"
  else
    printf '\e[31m✖ Falló el backup\e[0m\n'; rm -f "$f"; return 1
  fi
  ls -1t "$BACKUP_DIR"/estadisticas_*.dump | tail -n +"$((keep + 1))" | xargs -r rm --
}

## db_backups — lista los backups
alias db_backups='eza -l --sort=modified -r $BACKUP_DIR'

# ── CARGA ──
## carga_run [nombre] — lista los servicios carga-* o lanza uno y sigue su log
carga_run() {
  if [ -z "$1" ]; then
    systemctl list-units --all --no-legend --plain 'carga-*.service' | awk '{print $1, $3, $4}' | column -t
    return
  fi
  systemctl start --no-block "carga-$1.service" && journalctl -fu "carga-$1.service" -n 20
}

## carga_logs — sigue carga.log con colores
carga_logs() {
  local f=$SCRAPER/logs/carga.log
  [ -f "$f" ] || { echo "No existe $f"; return 1; }
  echo $'\033[1;97;45m CARGA \033[0m  '"$f"
  tail -n 30 -F "$f" | awk -W interactive '
  {
    gsub(/✗|ERROR|Traceback/, "\033[1;31m&\033[0m")
    gsub(/⚠/,                 "\033[1;33m&\033[0m")
    gsub(/✔/,                 "\033[1;32m&\033[0m")
    print
  }'
}

# ── LOGS ──
## api_logs [test|prod|java] [n] — logs de la API con colores
api_logs() {
  local env="${1:-test}" n="${2:-40}" c etiqueta
  case "$env" in
    test) c=estadisticas_test-api-test-1;  etiqueta=$'\033[1;97;44m API TEST \033[0m' ;;
    prod) c=estadisticas_dota_app-api-1;   etiqueta=$'\033[1;97;41m API PRODUCCIÓN \033[0m' ;;
    java) c=estadisticas_dota_app-spring-1; etiqueta=$'\033[1;97;42m API JAVA \033[0m' ;;
    *) echo "uso: api_logs [test|prod|java] [líneas]"; return 1 ;;
  esac
  docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null | grep -q true \
    || { echo "El contenedor $c no está corriendo"; return 1; }
  echo "$etiqueta  $c"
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

## dev_logs [test|prod] — Vite + logs de la API en la misma terminal
dev_logs() {
  local env="${1:-test}" front=$SCRAPER/frontend
  trap 'pkill -f "node_modules/.bin/vite" 2>/dev/null; trap - INT; return' INT
  ( cd "$front" && FORCE_COLOR=1 npm run dev -- --clearScreen false 2>&1 </dev/null ) \
    | sed -u $'s/^/\033[1;30;46m VITE \033[0m /' &
  api_logs "$env"
  pkill -f "node_modules/.bin/vite" 2>/dev/null
}

## logs — sesión tmux con API test, API prod, carga y Vite
logs() {
  local s="logs"
  if tmux has-session -t "=$s" 2>/dev/null; then
    tmux attach -t "=$s"
  else
    tmux new -s "$s" \
      -c "$DOTA" "bash -ic 'api_logs test; exec \$SHELL'" \; \
      set-option -w pane-border-status top \; \
      select-pane -T "API TEST" \; \
      split-window -h \
      -c "$DOTA" "bash -ic 'api_logs prod; exec \$SHELL'" \; \
      select-pane -T "API PRODUCCIÓN" \; \
      split-window -v \
      -c "$SCRAPER" "bash -ic 'carga_logs; exec \$SHELL'" \; \
      select-pane -T "CARGA" \; \
      select-pane -L \; \
      split-window -v \
      -c "$SCRAPER/frontend" "bash -ic 'npm run dev; exec \$SHELL'" \; \
      select-pane -T "VITE"
  fi
}

