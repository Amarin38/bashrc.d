# bashrc.d

Configuración de bash modular: un solo repo para todas las máquinas, y cada una carga solo los módulos de su **perfil**.

## Instalación

```bash
git clone https://github.com/<usuario>/bashrc.d ~/.config/bash
~/.config/bash/install.sh
```

El instalador:

1. Muestra un menú para elegir el perfil (también se puede pasar directo: `install.sh dota`).
2. Guarda la elección en `~/.config/bash/perfil`.
3. Mueve el `~/.bashrc` actual a `~/.bashrc.bak`.
4. Crea el symlink `~/.bashrc → ~/.config/bash/bashrc`.

Después: `exec bash` o abrir una terminal nueva.

## Perfiles

| Perfil       | Hereda de    | Módulos                                                  | Para                                  |
|--------------|--------------|----------------------------------------------------------|---------------------------------------|
| `minimo`     | —            | base archivos red sistema                                | Máquinas ajenas o recién instaladas   |
| `pc`         | —            | base archivos red paquetes sistema desktop               | PC de uso común                       |
| `pc-dev`     | `pc`         | + git docker dev                                         | PC de desarrollo                      |
| `server`     | —            | base archivos red paquetes sistema admin docker          | Server común                          |
| `server-dev` | `server`     | + git dev                                                | Server de desarrollo                  |
| `dota`       | `server-dev` | + dota                                                   | Server de estadísticas Dota           |
| `soporte`    | `pc`         | + soporte                                                | Notebook de soporte / consultoría     |

### Cambiar de perfil

```bash
perfil          # muestra el actual (●) y los disponibles
perfil pc-dev   # lo cambia y recarga la shell
```

Si no hay perfil elegido se cargan solo `base` y `archivos`, con un aviso al abrir la terminal.

## Ver los comandos disponibles

```bash
ayuda           # todos los comandos de los módulos cargados
ayuda docker    # solo los de un módulo
```

## Módulos

| Módulo     | Qué trae                                                                                   |
|------------|--------------------------------------------------------------------------------------------|
| `base`     | Entorno, historial grande, `ayuda`, `mkcd`, `bak`, `extraer`, `comprimir`, `hist`, tmux     |
| `archivos` | `ls`/`cat` con eza y bat (con fallback), `duh`, `grandes`, `recientes`, `ff`, `espacio`      |
| `red`      | `ipa`, `puertos`, `puerto`, `puerto_abierto`, `miip`, `lan`, `dns`, `web`, `nb`             |
| `paquetes` | `actualizar`, `instalar`, `quitar`, `buscar`, `huerfanos`… (pacman/paru/yay, apt o dnf)     |
| `sistema`  | dmesg filtrado, `sst`, `sre`, `slog`, `errores`, `arranque`, `topmem`, `estado`, `sfailed`  |
| `desktop`  | `copiar`, `pegar`, `abrir`, `bateria`, `temps`, `wifi`                                      |
| `admin`    | `quien`, `accesos`, `ssh_fallidos`, `reinicio_pendiente`, `cert`, `firewall`, `tareas`      |
| `docker`   | `dps`, `dstats`, `dex`, `dlogs`, `dip`, `dcu`/`dcd`/`dcr`/`dcl`, `dpull`, `dprune`          |
| `git`      | `gs`, `gl`, `gd`, `gc`, `gca`, `gp`, `gpl`, `gundo`, `gramas`, `groot`                      |
| `dev`      | `serve`, `venv`, `json`, `api`, `puerto_libre`, uv, nvm, SDKMAN                             |
| `soporte`  | `impresoras`, `cola`, `cancelar_cola`, `cups_log`, `smb`, `vecinos`, `escanear_puertos`, `mtu` |
| `dota`     | Compose (`dc`, `dct`), base (`dpsql`, `db_backup`…), carga, logs y deploy de la app         |

## Estructura

```
~/.config/bash/
├── bashrc        # loader (es el ~/.bashrc vía symlink)
├── install.sh
├── perfil        # perfil de esta máquina (no se versiona)
├── local.sh      # extras de esta máquina (opcional, no se versiona)
├── perfiles/     # un archivo por perfil
└── modules/      # un archivo por módulo
```

## Personalizar

**Agregar un módulo:** crear `modules/<nombre>.sh` y sumarlo al perfil que corresponda. Para que aparezca en `ayuda`, documentar cada comando con una línea `## comando <args> — descripción` arriba de su definición:

```bash
## hola <nombre> — saluda
hola() { echo "Hola, $1"; }
```

**Agregar un perfil:** crear `perfiles/<nombre>.sh`. La primera línea es la descripción que se ve en el menú:

```bash
# Raspberry con Pi-hole
source "$BASH_CFG/perfiles/server.sh"   # opcional: heredar de otro
MODULOS+=(mi_modulo)
```

**Algo solo para una máquina:** va en `~/.config/bash/local.sh`, que se carga al final y no se sube al repo.

## Notas

- El loader quita módulos duplicados y carga `dev` siempre al final (SDKMAN lo requiere).
- Los comandos que necesitan root usan `sudo` automáticamente si no sos root.
- Dependencias opcionales: `eza`, `bat`, `fd`, `jq`, `nmap`, `dig`, `smbclient`, `sensors`, `pacman-contrib`. Si falta alguna, solo falla el comando que la usa; la shell carga igual.
- Para actualizar en cada máquina: `cd ~/.config/bash && git pull && exec bash`.
