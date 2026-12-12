# ADR 001: pila tecnológica

> **Estado:** Aceptado.

**Decisión.** Flutter con Riverpod para el estado, go_router para la navegación y Drift (SQLite empaquetado) para
las preferencias y los equipos leídos. Es la misma pila que NB Books Mobile, NB Sound Mobile y NB SelfCare Mobile,
así que los temas, los componentes y los guardianes se comparten. Los componentes de Material llegan de
`material_ui`, la biblioteca oficial de Material de Flutter que sustituye a la que traía el SDK desde Flutter 3.47.

**Consecuencias.** El catálogo de cien temas se genera desde `tool/temas/temas_suite.json` con
`node tool/temas/generar_temas.mjs`; nunca se edita `lib/shared/theme/temas_suite.dart` a mano.
