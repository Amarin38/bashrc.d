# bashrc.d

Configuración de bash modular y por perfiles. Cada máquina carga solo los módulos que necesita, sin bloat. El perfil se elige a mano (no depende del hostname).

## Instalación

```bash
git clone https://github.com/Amarin38/bashrc.d.git ~/.config/bash
~/.config/bash/install.sh            # menú para elegir perfil
~/.config/bash/install.sh dota       # o directo, pasando el perfil
exec bash
```

El instalador hace tres cosas:

1. Guarda el perfil elegido en `~/.config/bash/profile` (está en `.gitignore`, es distinto en cada máquina).
2. Si ya existía un `~/.bashrc`, lo respalda en `~/.bashrc.bak`.
3. Crea el symlink `~/.bashrc → ~/.config/bash/bashrc`.

## Perfiles

| Perfil | Para qué | Módulos |
|---|---|---|
| `minimal` | Máquina ajena o recién instalada | base files net system |
| `pc` | PC de uso común | base files net pkg system desktop |
| `pc-dev` | PC de desarrollo | pc + git docker dev |
| `server` | Server común | base files net pkg system admin docker |
| `server-dev` | Server de desarrollo | server + git dev |
| `dota` | Server de estadísticas Dota | server-dev + dota |
| `support` | Notebook de soporte/consultoría | pc + support |

Los perfiles se heredan entre sí con `source` y `MODULES+=(...)`. El loader saca los módulos duplicados y carga `dev` siempre al final (SDKMAN lo exige).

```bash
profile            # muestra el perfil actual y los disponibles
profile pc-dev     # cambia de perfil y recarga la shell
```

## Estructura

```
~/.config/bash/
├── bashrc          # loader (el ~/.bashrc es un symlink a este archivo)
├── install.sh
├── profile         # perfil de esta máquina (gitignored)
├── local.sh        # opcional: ajustes solo de esta máquina (gitignored)
├── profiles/       # un archivo por perfil: define MODULES=(...)
└── modules/
    ├── base.sh     # exports, historial, helpers de UI, cmds, mkcd, extract...
    ├── files.sh    # ls/cat/grep, dus, biggest, recent, ff, disks
    ├── net.sh      # ports, portcheck, myip, lanscan, dnscheck, httpcheck
    ├── pkg.sh      # pkgu/pkgi/pkgr/pkgs/pkgo/pkgc/pkgw (pacman, apt, dnf)
    ├── system.sh   # dmesg, systemd, journal, health, topmem, sfailed
    ├── desktop.sh  # portapapeles, batería, temperaturas, wifi
    ├── admin.sh    # logins, sshfails, certcheck, fw, crons
    ├── docker.sh   # dps, dstats, dex, dpull, dprune
    ├── git.sh      # gs, gl, gc, gp, gundo, gprune
    ├── dev.sh      # serve, venv, api, json, freeport, nvm, SDKMAN
    ├── support.sh  # impresoras, SMB, ARP, escaneo de puertos, MTU
    └── dota.sh     # app de estadísticas: compose, base, carga, logs
```

## Ver los comandos

```bash
cmds              # todos los comandos de tu perfil, agrupados por módulo
cmds net          # solo los de un módulo
cmds port         # busca por texto en nombre y descripción
cmds -l           # lista los módulos y cuántos comandos tiene cada uno
<comando> -h      # muestra el uso de un comando
```

Los comandos siguen el estilo de los de Unix: aceptan `-h`/`--help`, avisan con el uso si faltan argumentos y los que tardan muestran un spinner con el tiempo. Al terminar imprimen `✔` o `✘` con el error.

## Comandos principales

### base y files
| Comando | Qué hace |
|---|---|
| `cmds` / `reload` / `bashrc` | ayuda, recarga la shell, edita la config |
| `mkcd <dir>` | crea el directorio y entra |
| `bak <archivo>` | copia con fecha al lado |
| `extract <archivo>` / `pack <salida> <archivos...>` | descomprime / comprime (zstd) |
| `hgrep <texto>` | busca en el historial |
| `path` | PATH numerado, en rojo lo que no existe |
| `dus [dir]` | tamaño de cada elemento, con barras |
| `biggest [dir] [n]` | los archivos más grandes |
| `recent [dir] [n]` | los modificados más recientemente |
| `ff <patrón> [dir]` | busca archivos por nombre |
| `disks` | uso de los discos con barras |

### net
| Comando | Qué hace |
|---|---|
| `ports [puerto]` | puertos en escucha con su proceso |
| `portcheck <host> <puerto>` | prueba si un puerto remoto responde |
| `myip` | IP pública, ubicación y proveedor |
| `lanscan [red]` | dispositivos de la LAN (requiere nmap) |
| `dnscheck <dominio>` | compara local, 1.1.1.1 y 8.8.8.8 (requiere dig) |
| `httpcheck <url>` | código HTTP y tiempo de cada fase |

### pkg
| Comando | Qué hace |
|---|---|
| `pkgu` | actualiza todo el sistema |
| `pkgi` / `pkgr` | instala / desinstala |
| `pkgs <texto>` | busca en los repos |
| `pkgo` | lista y borra dependencias huérfanas |
| `pkgc` | limpia la caché |
| `pkgw <comando>` | a qué paquete pertenece |

### system
| Comando | Qué hace |
|---|---|
| `health` | resumen: CPU, temperatura, RAM, discos, docker y systemd |
| `sfailed [-u] [n]` | servicios fallados con motivo y log |
| `srestart <unidad>` | reinicia y muestra cómo quedó |
| `slog <unidad>` | sigue el log de un servicio |
| `jerr [horas]` | errores del journal con resumen por servicio |
| `boottime` | qué demoró el arranque |
| `topmem` / `topcpu` | procesos que más RAM / CPU usan |
| `dmerr`, `dmpower`, `dmoom`, `dmdisk`, `dmnet` | el log del kernel, filtrado por tema |

### admin
`logins`, `sshfails [horas]`, `needreboot`, `certcheck <dominio>`, `fw`, `crons`, `jsize [tamaño]`

### docker
`dps`, `dstats`, `dex <contenedor>`, `dlogs <contenedor>`, `dip`, `dcu`/`dcd`/`dcr`/`dcl`, `dpull`, `ddf`, `dprune`

### git
`gs`, `gl`, `gla`, `gd`, `gds`, `gc "<msg>"`, `gca`, `gp`, `gpl`, `gundo`, `gbr`, `groot`, `gprune`

### dev
`serve [puerto]`, `venv`, `json`, `api <METHOD> <url> [json]`, `freeport`

### desktop
`clipcopy` / `clippaste`, `open`, `battery`, `temps`, `wifi`

### support
`printers`, `pqueue`, `pclear`, `cupslog`, `smbls <host>`, `neigh`, `portscan <host>`, `mtu <host>`

### dota
| Comando | Qué hace |
|---|---|
| `hdd` / `backup` / `dota` | ir a `/mnt/HDD`, `/mnt/BACKUP` o a la app |
| `code` / `javacode` | tmux con nvim en el scraper / en la API Java |
| `dc` / `dct` | docker compose de producción / de test, desde cualquier directorio |
| `dlog`, `dsh <servicio>` | logs y shell dentro del compose |
| `api-test-up` / `api-test-down` | levanta (con build) / baja la API de test |
| `spring-up` | rebuild y arranque de la API Java |
| `deploy` / `deploy-test` | scripts de despliegue |
| `update` | dietpi-update, pull del compose, recreación y limpieza |
| `dpsql`, `dbsize`, `dbact` | psql en el contenedor, tamaño de tablas, consultas activas |
| `dbbackup [N]` / `dbls` | pg_dump a `/mnt/BACKUP/postgres` con rotación / lista los backups |
| `etlrun [nombre]` / `etllogs` | lanza una carga `carga-*` y sigue su log / sigue `carga.log` |
| `apilogs [test\|prod\|java]` | logs de la API con colores |
| `devlogs` / `logs` | Vite + API en una terminal / sesión tmux con todo |

## Agregar un comando

Escribilo en el módulo que corresponda y poné arriba una línea de documentación:

```bash
## micomando <arg> [opcional] — qué hace
micomando() {
  _args 1 "$@" || return     # muestra el uso con -h o si falta el argumento
  _run -q "Haciendo algo" sleep 2
}
```

Esa línea `## ...` alimenta `cmds` y `micomando -h`, así que el uso se escribe una sola vez.

Helpers disponibles en todos los módulos:

| Helper | Uso |
|---|---|
| `_ok` / `_err` / `_warn` / `_title` / `_dim` | mensajes con estilo (`✔`, `✘`, `!`, `==>`) |
| `_run [-q\|-s] "msg" cmd...` | spinner con tiempo mientras corre el comando |
| `_bar <%> [ancho] [modo]` | barra de progreso en bash |
| `$_AWKLIB` | funciones `bar()` y `hsize()` para usar dentro de awk |
| `_root cmd...` | `sudo` si no sos root |
| `_args <mín> "$@"` | valida argumentos y muestra el uso |

## Crear un módulo o un perfil

- **Módulo:** creá `modules/<nombre>.sh` y agregalo al `MODULES=(...)` de los perfiles donde lo quieras.
- **Perfil:** creá `profiles/<nombre>.sh`. La primera línea es un comentario con la descripción que aparece en el menú.
- **Ajustes de una sola máquina:** ponelos en `local.sh` (gitignored), se carga al final de todo.

## Dependencias opcionales

Los comandos que necesitan una herramienta fallan con un mensaje claro si no está instalada: `nmap` (`lanscan`, `portscan`), `dig` (`dnscheck`), `jq` (`api`, `json`), `zstd` (`pack`), `smbclient` (`smbls`), `lm-sensors` (`temps`), `upower` (`battery`), `nmcli` (`wifi`), `paccache` (`pkgc` en Arch). Además se usan si están: `eza`, `bat`, `fd`, `batpipe`.

## Supuestos del módulo dota

Revisá estos valores en `modules/dota.sh` si algo cambia:

- Rutas: `/mnt/HDD/estadisticas_dota_app`, `/mnt/HDD/data_scraper_sistema`, `/mnt/HDD/estadisticas_dota_api`, `/mnt/BACKUP/postgres`.
- Servicios del compose: `db`, `api`, `spring`. El test usa `.env.test` y `docker-compose.test.yaml`.
- Contenedores: `estadisticas_dota_app-api-1`, `estadisticas_dota_app-spring-1`, `estadisticas_test-api-test-1`.
- Postgres: lee `POSTGRES_USER` y `POSTGRES_DB` de las variables del contenedor `db`.
- Servicios systemd: `carga-*.service` y `carga-*.timer`.
