# Contribuir a DataGuardMX móvil

## Flujo de esta práctica

1. Crea una rama corta desde `main`, por ejemplo `feature/login-validation` o `fix/acceso-google`.
2. Vincula el issue, realiza cambios pequeños y ejecuta desde `mobile/` `flutter pub get`, `flutter analyze --no-fatal-infos` y `flutter test`.
3. Abre un PR hacia `main` con el contexto, los pasos de verificación y evidencia sin datos personales. Requiere una aprobación, checks en verde, rama actualizada y conversaciones resueltas.
4. Fusiona con la revisión del equipo. El repositorio mantiene `develop` protegida para el Sprint 0 de la práctica anterior.

## Convención de commits

Usa `tipo(alcance): resumen`. Tipos habituales: `feat`, `fix`, `test`, `docs`, `ci`, `chore` y `refactor`. Ejemplo: `feat(login): valida el correo del formulario`. Para cambios incompatibles usa `!` o documenta `BREAKING CHANGE`.

## Versionado y liberación

El tag `vX.Y.Z` identifica la versión del producto. Aumenta MAYOR para cambios incompatibles, MENOR para funciones compatibles y PARCHE para correcciones. Flutter registra la versión y el número de compilación en `pubspec.yaml`. Ejemplo: `1.0.1+2` corresponde al tag `v1.0.1` y al build 2. Sube el número de build con cada binario nuevo. Valida primero el candidato con testers y verifica acceso, escaneo y pantalla de riesgo antes de ampliar la distribución.
