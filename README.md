# obligatorio-2-sistema-ventas
Sistema de gestión de ventas y automatización semanal con Bash | Taller de Tecnologías 1

## Requisitos

| Herramienta | Versión | Para qué se usa | Cómo verificarla |
|---|---|---|---|
| `bash` | 4 o superior | Todo el sistema | `bash --version` |
| `sqlite3` | cualquiera reciente | Base de datos (`data/sales.db`) | `sqlite3 --version` |
| `openssl` | 1.1.1 o superior | Hash de contraseñas (`openssl passwd -6`) | `openssl version` |
| `git` | cualquiera reciente | Control de versiones y script semanal | `git --version` |
| `crontab` | cualquiera | Programar el script semanal | `crontab -l` |

La base de datos no se sube a GitHub (`data/` y `*.db` están en `.gitignore`):
cada persona tiene la suya, que se crea sola al ejecutar el sistema.

### Instalación de `sqlite3`

- **Ubuntu o WSL:** `sudo apt install sqlite3`
- **Windows:** `winget install --id SQLite.SQLite --exact`, y abrir una terminal nueva
  para que se actualice el `PATH`.

## Uso

Desde la carpeta del proyecto:

```bash
./menu.sh
```

## Script semanal

`weekly_push.sh` automatiza la subida del código a GitHub. Cada vez que se ejecuta:

1. Confirma los cambios pendientes de la rama actual (sin incluir `data/`, `*.db` ni `*.log`).
2. Muestra las líneas modificadas en la última semana, o una alerta si no hubo commits.
3. Registra el resultado en la tabla **Registro semanal**, al final de este archivo, y la confirma.
4. Sube la rama a `origin`.

Se niega a ejecutarse en `main` y `develop`: hay que estar en una rama `feature/*`.

Para ejecutarlo a mano:

```bash
./weekly_push.sh
```

Para que se ejecute solo cada lunes a las 9:00:

### Linux / WSL

Abrir el editor de tareas con `crontab -e` y agregar:

```
0 9 * * 1 /ruta/absoluta/weekly_push.sh >> "$HOME/weekly_push.log" 2>&1
```

`crontab -l` lista las tareas programadas.

### Windows (Programador de tareas)

1. Buscar **Programador de tareas** en el menú inicio y abrirlo.
2. Panel derecho → **Crear tarea básica...**
3. Nombre: `weekly_push_obligatorio2` → Siguiente.
4. Desencadenador: **Semanalmente**, día **Lunes**, hora **09:00** → Siguiente.
5. Acción: **Iniciar un programa** → Siguiente.
   - Programa: `C:\Program Files\Git\bin\bash.exe`
   - Argumentos: `--login -c "/ruta/al/repo/weekly_push.sh >> /c/Users/<usuario>/weekly_push.log 2>&1"`
6. Finalizar.

Para probar sin esperar al lunes: click derecho sobre la tarea → **Ejecutar**.
El log queda en `C:\Users\<usuario>\weekly_push.log`.

### Autenticación sin terminal (paso previo obligatorio)

El script corre sin ventana de terminal, por lo que el `git push` no puede pedir
usuario y contraseña. Hay que guardar las credenciales antes de configurar la tarea:

- **Windows:** hacer al menos un `git push` manual desde Git Bash en este repositorio.
  Git for Windows guarda el token en el Administrador de credenciales de Windows y lo
  reutiliza en silencio en todas las ejecuciones posteriores, incluidas las del
  Programador de tareas.
- **Linux / WSL:** usar una clave SSH (`ssh-keygen` + agregar la clave pública en
  GitHub → Settings → SSH keys), o ejecutar `gh auth login` y elegir HTTPS con
  almacenamiento de credenciales.

Si no se hace este paso primero, el script falla de inmediato con un error de
autenticación (no queda colgado: tiene `GIT_TERMINAL_PROMPT=0`).

### Indicaciones comunes

- Usar la ruta absoluta del script y dejar el log fuera del repositorio.
- Confirma y sube el trabajo aunque no esté terminado, por eso conviene usarlo solo en
  ramas propias. Los motivos están en [Decisiones de diseño](docs/decisiones.md).

## Documentación

- [Decisiones de diseño](docs/decisiones.md): convenciones, base de datos, contraseñas y uso de IA.
- [Buenas prácticas para reportar issues](docs/buenas-practicas-issues.md): qué incluir en un bug, una documentación, un feature request y una mejora.

## Registro semanal

| Fecha | Rama | Commits | Líneas modificadas | Estado |
|---|---|---|---|---|
| 2026-11-23 22:00 | feature/fix-weekly-ignored-paths | 37 | 1691 (+1634 / -57) | OK |
