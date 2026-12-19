# ci-components

Piezas de CI reutilizables para GitHub Actions. Genéricas: no dependen de ningún proyecto.
El repo es público para que puedan usarlo repos públicos y privados.
El catálogo de acciones y sus entradas está en [`actions/README.md`](actions/README.md).

## Cómo se usa

Fijar siempre una versión (`@v1`) o un SHA, nunca `@main`. Cada acción hace una sola cosa y quien la usa las combina:

```yaml
jobs:
  android:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: eliasss3990/ci-components/actions/java/preparar@v1
        with: { version: "21" }
      - uses: eliasss3990/ci-components/actions/gradle/preparar@v1
      - uses: eliasss3990/ci-components/actions/android/sdk@v1
        with:
          paquetes: "platforms;android-35 build-tools;35.0.0"

  servidor:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: eliasss3990/ci-components/actions/node/check@v1
        with:
          working-directory: server
          comandos: |
            npm run check
            npm test

  guard:
    if: github.base_ref == 'main'
    runs-on: ubuntu-latest
    steps:
      - uses: eliasss3990/ci-components/actions/git/solo-desde-rama@v1
        with:
          origenes: |
            next
            hotfix/*
```

`runs-on`, permisos, disparadores y `timeout-minutes` quedan en el job de quien las usa.

## Estructura

```
actions/<área>/<nombre>/action.yml          acción compuesta
actions/<área>/<nombre>/scripts/            lógica larga (.sh, o .py si hay datos que procesar)
actions/README.md                           catálogo de acciones
tests/                                      pruebas de los scripts y proyectos mínimos para las acciones
.github/workflows/interno-probar.yml        CI de este repo
```

Los `run:` largos o con varias ramas van a `scripts/` y la acción los llama con `"$RUTA/scripts/<script>"`
(`RUTA: ${{ github.action_path }}` en `env`). Un workflow reutilizable no puede traer scripts propios
(corre en el workspace de quien lo llama), por eso todo son acciones.

## Reglas del repo

- Nada específico de un proyecto: todo sale por `inputs`.
- Una acción por herramienta; las combinaciones las arma quien las usa.
- Nada sensible: el repo es público. Los secretos los pasa quien llama.
- Las acciones de terceros se fijan por SHA, con la versión en un comentario corto.
- Cada acción tiene su prueba en el CI propio, con un caso que falla cuando corresponde.
- `v1` se mueve solo con el CI en verde; un cambio que rompe el comportamiento es `v2`.
