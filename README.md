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

## Documentación

- [Decisiones de diseño](docs/decisiones.md): convenciones, base de datos, contraseñas y uso de IA.
- [Buenas prácticas para reportar issues](docs/buenas-practicas-issues.md): qué incluir en un bug, una documentación, un feature request y una mejora.
