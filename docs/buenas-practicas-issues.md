# Buenas prácticas para reportar issues

Guía para quien abra un issue en este repositorio. Explica qué debe incluir cada
tipo de reporte y cómo se reflejan esos elementos en las plantillas de
`.github/ISSUE_TEMPLATE/`.

## Principios generales

Valen para los cuatro tipos de reporte:

- **Un issue, un tema.** Si hay dos problemas, se abren dos issues. Así cada uno se
  puede asignar, discutir y cerrar por separado.
- **Buscar antes de abrir.** Revisar los issues abiertos y cerrados para no
  duplicar un reporte.
- **Título específico.** Debe decir qué y dónde: "Compra con stock en cero no
  muestra alerta" en lugar de "No anda la compra". El prefijo de la plantilla
  (`[BUG]`, `[DOCS]`, `[FEATURE]`, `[MEJORA]`) deja claro el tipo a simple vista.
- **Información suficiente para actuar.** Quien lo lea no debería tener que
  preguntar lo básico. Si hace falta contexto, se incluye.
- **Hechos antes que opiniones.** Se describe lo que ocurre, con datos
  verificables, y después se propone.
- **Sin datos sensibles.** No se pegan contraseñas, hashes reales, claves ni
  información personal en el texto, en capturas o en logs. Los issues son visibles
  para quien tenga acceso al repositorio.
- **Una plantilla por tipo.** Usar la plantilla correcta evita olvidar campos y
  permite que el equipo filtre por tipo de reporte.
- **Etiquetas.** Cada plantilla asigna la etiqueta de su tipo. Se pueden agregar
  otras (por ejemplo, el módulo afectado) para filtrar.
- **Cerrar con referencia.** Al resolver un issue desde un Pull Request, se
  menciona en la descripción (`Closes #12`) para que se cierre solo al mergear.

## Bug

**Cuándo usarlo:** el sistema hace algo distinto de lo que debería.

**Qué debe incluir:**

- **Descripción** breve del problema.
- **Pasos para reproducir**, numerados y en orden, partiendo de un estado conocido.
  Es el elemento más importante: un bug que no se puede reproducir es difícil de
  corregir.
- **Resultado esperado** y **resultado actual**, por separado.
- **Entorno:** sistema operativo, versión de `sqlite3` y rama o commit.
- **Capturas o logs** del error, sin información sensible.

**Buenas prácticas:**

- Reducir el caso al mínimo: los pasos justos para que ocurra.
- Indicar si ocurre siempre o a veces.
- Un bug por issue, aunque parezcan relacionados.

**Errores comunes:** títulos vagos, pasos que dependen de algo que solo existe en
la máquina de quien reporta, y mezclar el problema con la solución propuesta.

## Documentación

**Cuándo usarlo:** la documentación falta, está desactualizada, es ambigua o tiene
errores.

**Qué debe incluir:**

- **Documento o sección afectada**, con el archivo y, si se puede, el enlace.
- **Qué falta o está mal**, explicando por qué confunde o a quién afecta.
- **Propuesta de texto**, o al menos una idea de cómo debería decir.
- **Enlaces útiles** a código, issues o fuentes que respalden el cambio.

**Buenas prácticas:**

- Citar la frase exacta que está mal.
- Si la corrección es obvia, proponerla directamente en el issue o en un Pull
  Request, en lugar de describirla en abstracto.
- Distinguir un error (dice algo falso) de una carencia (no dice algo necesario).

**Errores comunes:** pedir "mejorar la documentación" sin decir cuál ni en qué.

## Feature request

**Cuándo usarlo:** se pide una funcionalidad que hoy no existe.

**Qué debe incluir:**

- **Problema o necesidad:** qué no se puede hacer hoy y por qué importa. Esto va
  antes que la solución.
- **Solución propuesta**, descrita desde el punto de vista de quien usa el sistema.
- **Alternativas consideradas**, incluida la opción de no hacer nada.
- **Criterios de aceptación:** una lista verificable de condiciones para dar el
  pedido por cumplido.

**Buenas prácticas:**

- Explicar el problema primero: a veces hay una solución mejor que la imaginada.
- Escribir criterios de aceptación que se puedan comprobar con sí o no.
- Mantener el alcance acotado; lo grande se divide en varios pedidos.

**Errores comunes:** pedir una solución sin explicar el problema y criterios
imposibles de comprobar ("que sea rápido").

## Mejora

**Cuándo usarlo:** algo que ya existe funciona, pero se puede hacer mejor (más
claro, más seguro, más simple o más mantenible). No hay un fallo, y tampoco una
funcionalidad nueva.

**Qué debe incluir:**

- **Situación actual:** cómo funciona hoy.
- **Mejora propuesta:** qué cambiaría.
- **Beneficio esperado:** qué se gana y para quién.
- **Impacto o riesgos:** qué archivos o comportamientos toca y qué podría romperse.

**Buenas prácticas:**

- Justificar el beneficio con algo concreto, idealmente medible.
- Indicar el costo y el riesgo, para que el equipo pueda priorizar.
- Distinguirlo de un bug: si el comportamiento actual es incorrecto, es un bug.

**Errores comunes:** presentar un bug como mejora, o proponer reescrituras grandes
sin explicar el beneficio ni el riesgo.

## Cómo se aplican en este repositorio

| Tipo | Plantilla | Prefijo del título | Etiqueta |
|---|---|---|---|
| Bug | `.github/ISSUE_TEMPLATE/bug.md` | `[BUG]` | `bug` |
| Documentación | `.github/ISSUE_TEMPLATE/documentacion.md` | `[DOCS]` | `documentation` |
| Feature request | `.github/ISSUE_TEMPLATE/feature_request.md` | `[FEATURE]` | `feature-request` |
| Mejora | `.github/ISSUE_TEMPLATE/mejora.md` | `[MEJORA]` | `mejora` |

Cada plantilla se ofrece al pulsar **New issue** en la pestaña Issues. Las etiquetas
se aplican solas si existen en el repositorio.

## Referencias

- GitHub Docs: *About issue and pull request templates*.
- GitHub Docs: *Managing labels*.
