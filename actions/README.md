# Catálogo de acciones

Cada acción vive en `actions/<área>/<nombre>/action.yml`. Las entradas y su valor por defecto están en el `action.yml`;
cómo importarlas, en el [README de la raíz](../README.md).

| Acción | Para qué | Entradas principales |
|---|---|---|
| `java/preparar` | Instala una versión de Java | `version`, `distribucion` |
| `gradle/preparar` | Configura Gradle con su caché (necesita Java instalado antes) | `guardar` |
| `gradle/ejecutar` | Corre `./gradlew` y lo repite solo si falló la descarga (429, 5xx, cortes), no si falló compilar o probar | `argumentos`, `working-directory`, `reintentos`, `espera` |
| `android/sdk` | Instala solo los paquetes del SDK pedidos, con caché de solo lectura | `paquetes`, `guardar` |
| `node/check` | Instala dependencias, corre los comandos pedidos y, si se indica, una auditoría | `working-directory`, `node-version`, `gestor-cache`, `archivo-lock`, `instalar`, `comandos`, `auditar` |
| `git/solo-desde-rama` | Falla si el PR no viene de una de las ramas indicadas de este mismo repo (no de un fork) | `origenes` |
| `git/cambios` | Dice si un PR toca archivos que coincidan con unos patrones; ante cualquier duda devuelve `true` | `patrones`; salida `cambio` |

## Notas

- **`android/sdk`**: no incluye Java ni Gradle. Los cachés son por repositorio y un PR solo lee los de su rama, su base o main;
  el flujo que los siembra corre en la rama base con `guardar: "true"`.
- **`node/check`**: el checkout lo hace quien la llama. `auditar: ""` omite la auditoría.
  Con `gestor-cache: pnpm` o `yarn` hay que ajustar también `instalar`, `comandos`, `auditar` y `archivo-lock`.
- **`git/solo-desde-rama`**: se usa en un job de un workflow disparado por `pull_request`. `origenes` es una lista de patrones glob, uno por línea (`next`, `hotfix/*`); un `*` final exige al menos un carácter.
- **`git/cambios`**: el job que la llama necesita `permissions: pull-requests: read`. `patrones` son regex extendidas, una por línea, con su propio `^`; se comparan también con el nombre anterior de un archivo renombrado.
  Devuelve `true` si no es un PR, si la API falla, si la lista está vacía o llega truncada (3000 archivos) o si no hay patrones. Uso típico: `if: needs.cambios.outputs.cambio == 'true'` en los jobs pesados.
- **`gradle/preparar`**: por defecto el caché de Gradle solo se escribe desde la rama por defecto. Si el trabajo ocurre en otra (por ejemplo `next`), el flujo que lo siembra la llama con `guardar: "true"` y los PR lo leen; los cachés son por repositorio.
- **`gradle/ejecutar`**: reconoce los mensajes de Gradle en inglés. Se rinde tras `reintentos` intentos y devuelve el código de Gradle.

## Agregar una acción

1. Carpeta `actions/<área>/<nombre>/` con su `action.yml`; la lógica larga, en `scripts/`.
2. Una fila en la tabla de arriba.
3. Su prueba en `.github/workflows/interno-probar.yml`.

