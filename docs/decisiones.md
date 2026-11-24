# Decisiones de diseño

Este documento registra las decisiones de diseño del sistema y sus motivos.

## Convenciones

- **Idioma:** el código, los identificadores y los comentarios están en inglés.
  Todo lo que ve el usuario (menús, mensajes, errores) está en español.
- **Un archivo por parte:** cada integrante trabaja en sus propios archivos
  (`menu.sh`, `auth.sh`, `products.sh`, `sales.sh`) y los integra a `develop`
  por Pull Request. El menú los carga con `source`.
- **Prefijos propios:** las funciones auxiliares de cada módulo llevan un prefijo
  (`auth_`, `products_`) para no chocar entre sí al cargarse juntas.
- **Usuario logueado:** `login` guarda el nombre en la variable `CURRENT_USER`.
  Las funciones de productos y ventas solo siguen si no está vacía.

## Base de datos

- **Motor:** SQLite, usado desde Bash con `sqlite3`. Todos los módulos comparten
  el archivo `data/sales.db`.
- **SQL fuera del código:** las consultas viven en `database/*.sql` y los scripts
  las cargan. Así la lógica y el SQL quedan separados.
- **Un único esquema:** `database/schema.sql` define todas las tablas (`users`,
  `products` y `sales`) en orden de dependencia, porque `sales` referencia a
  `products`. Hay un solo lugar donde ver cómo es la base.
- **Arranque idempotente:** `menu.sh` ejecuta el esquema completo cada vez que se
  abre el programa. Las tablas usan `CREATE TABLE IF NOT EXISTS`: se crea lo que
  falta y no se toca lo que ya existe, incluidos los datos. Esto también repara una
  base que haya quedado incompleta, cosa que no haría comprobar solo si el archivo
  existe.
- **Módulos independientes:** cada módulo (`auth.sh`, `products.sh`, `sales.sh`)
  puede inicializar la base por su cuenta con ese mismo esquema, así que se pueden
  cargar y probar por separado.
- **Historia:** durante el desarrollo en paralelo había un archivo de esquema por
  módulo, para que cada integrante trabajara sin pisar a los demás. Al integrar las
  ramas se unificaron en `schema.sql`.
- **Inyección SQL:** todo dato que escribe el usuario se escapa duplicando las
  comillas simples antes de entrar a una consulta. Un nombre como `D'Angelo` no
  rompe la consulta ni abre la puerta a inyección.

## Contraseñas

Las contraseñas nunca se guardan en texto plano. Se guarda un hash con
`openssl passwd -6` (SHA-512 crypt), con el formato `$6$<salt>$<digest>`.

**Por qué este hash:**

- Un hash no se puede revertir, solo repetir. Para iniciar sesión se recalcula el
  hash de la contraseña escrita con el salt guardado y se compara con el almacenado.
- Cada usuario tiene un salt aleatorio, así que dos usuarios con la misma
  contraseña tienen hashes distintos y no sirven las tablas precalculadas.
- SHA-512 crypt repite el cálculo miles de veces, por lo que es mucho más lento de
  atacar que un SHA-256 simple.
- No agrega dependencias nuevas: `openssl` ya suele estar instalado.
- La contraseña se envía a `openssl` por entrada estándar, para que no aparezca en
  la lista de procesos.
- El prefijo `$6$` identifica el algoritmo, lo que permitiría migrar a otro más
  adelante.

**Limitaciones:**

- Quien obtenga la base de datos no puede revertir los hashes, pero sí puede
  **adivinar** contraseñas probando candidatos con el salt guardado (fuerza bruta o
  diccionario, sin conexión).
- SHA-512 crypt no consume memoria, así que una GPU lo paraleliza bien. Las
  contraseñas débiles, como `123456`, se descubren igual.
- Lo recomendable en producción es **Argon2 o bcrypt**, que están pensados para
  frenar este tipo de ataque y no vienen listos en Bash.

**Otras medidas:**

- Ante un fallo de inicio de sesión se muestra siempre el mismo mensaje, sin revelar
  si el usuario existe.
- Se calcula el hash aunque el usuario no exista, para que ambos fallos tarden
  parecido.
- Usuario: de 3 a 20 letras, números o guiones bajos. Contraseña: de 6 a 64
  caracteres, sin espacios.

## Script semanal

`weekly_push.sh` confirma los cambios pendientes y sube la rama a GitHub cada semana,
sin intervención. Se implementó porque la consigna lo exige. Cómo usarlo y programarlo
está en el [README](../README.md).

**Por qué no se recomienda en un equipo real:**

- Un commit debe ser intencional y revisable. El script confirma lo que encuentre en
  ese momento, aunque el trabajo esté a medias, sin que nadie decida que está listo.
- Puede subir código que no compila, archivos de prueba o, con mala suerte, datos
  sensibles.
- Los mensajes automáticos (`chore: weekly automatic commit`) no explican qué cambió,
  y llenan el historial de commits que no aportan al leerlo o al buscar un error.
- Se salta la revisión: el flujo normal es que cada persona suba su trabajo cuando
  termina.

**Qué parte es más grave:** el commit automático queda en la máquina y se puede
corregir (`git commit --amend`, `git reset`, `git rebase -i`). El push lo **publica**:
si se coló un secreto o código roto, queda en GitHub, y borrarlo exige reescribir el
historial remoto.

**Medidas que reducen el riesgo:**

- Se niega a ejecutarse en `main` y `develop`, y con HEAD desacoplado. Solo sube
  ramas `feature/*`, que siguen entrando a `develop` por Pull Request y revisión.
- No incluye `data/`, `*.db` ni `*.log`, para que la base de datos y los registros
  locales no lleguen a GitHub aunque falte el `.gitignore`.
- Los commits que registran el informe (`docs: weekly report`) se excluyen del
  conteo. Si no, el script se contaría a sí mismo y ocultaría la alerta de las
  semanas sin actividad.
- Al mergear la rama, conviene un merge commit y revisar el historial antes de
  integrarlo.

**Limitaciones conocidas:**

- Se probó contra un repositorio remoto local; la ejecución programada con `cron`
  depende de que el push pueda autenticarse sin terminal.
- El registro semanal debe ser la última sección del `README.md`, porque el script
  agrega las filas al final del archivo.

## Uso de inteligencia artificial

- **Herramienta:** Claude Code.
- **Para qué:** análisis del plan de trabajo y de la consigna, revisión de las ramas
  del equipo, escritura del módulo de autenticación y de sus consultas SQL, y
  discusión de seguridad de contraseñas.
- **Decisiones de diseño:** las discusiones detrás de las decisiones de este
  documento se hicieron con Claude Code, que propuso alternativas y sus
  consecuencias. La decisión final fue siempre de su autor.
- Todo el código fue revisado y subido por su autor.
