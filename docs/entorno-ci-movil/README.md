# Preparación del entorno para desarrollo e integración continua

**DataGuardMX móvil · Flutter**

Práctica de investigación en equipo · Primer parcial
Docente: Héctor Saldaña Benítez
Grupo: ING-10-GPDS-DS02SV-25
Integrantes: Miriam Edith Garcia Miguel, Sabina Perez Olvera y Eduardo Ochoa Almaraz
Fecha de elaboración: 10 de diciembre de 2026

**Caso:** inicio de sesión por correo en DataGuardMX.
**Evidencia principal:** [PR #5 hacia main](https://github.com/Miriam-Edith/DataGuardMX/pull/5) y [ejecución de CI](https://github.com/Miriam-Edith/DataGuardMX/actions/runs/48492351855).

<!-- page -->

## A. Workflow de versionamiento

Pro Git describe cómo combinar ramas estables con ramas de trabajo e integrar los cambios cuando están listos. GitHub Flow aplica esa idea a un repositorio con una rama principal, ramas cortas y revisión por PR. Gitflow añade una rama de integración y ramas para estabilizar versiones y atender correcciones urgentes. Trunk-Based concentra integraciones frecuentes en un tronco con ramas muy breves y requiere automatización madura para evitar acumulación de cambios.

| Criterio | GitHub Flow | Gitflow | Trunk-Based |
|---|---|---|---|
| Modelo | Una principal y ramas cortas. | Principal, integración y ramas de soporte. | Un tronco y ramas de duración muy corta. |
| Integración | PR revisado hacia la principal. | Integraciones programadas entre varias ramas. | Integraciones pequeñas y muy frecuentes. |
| Ventaja | Revisión y trazabilidad con poco mantenimiento. | Aísla estabilización y soporte de versiones. | Reduce la divergencia cuando se integra a menudo. |
| Riesgo | PR extensos retrasan la entrega. | Las fusiones entre ramas permanentes agregan trabajo. | El tronco se degrada sin CI rápido ni disciplina. |

**Elección.** Para esta práctica se aplica **GitHub Flow** a la mejora de login. El equipo tiene tres integrantes y un cambio pequeño que se puede revisar en un único PR hacia `main`. La rama `develop` permanece protegida para la planeación de la práctica anterior. Esta entrega toma `main` como base y destino.

<div class="flow3"><div>main<br>Base estable</div><div>→</div><div>feature/login-validation<br>Implementación y pruebas</div><div>→</div><div>PR #5 → main<br>CI + revisión</div></div>

Al aprobarse el PR, el cambio puede integrarse. La evidencia tomada muestra el PR abierto con CI exitoso y pendiente de la aprobación requerida.

## B y C. Gobernanza y versionado

- **Protección verificada de main.** PR obligatorio, una aprobación, rama al día, checks `mobile` y `pwa` en verde, conversaciones resueltas y reglas aplicadas también a administradores. Los pushes forzados y borrados están deshabilitados.
- **Archivos de contribución.** El PR agrega `.github/pull_request_template.md` y `CONTRIBUTING.md`. El primero pide contexto, guía de verificación y evidencia. El segundo documenta el flujo, los commits y la relación entre tag y build.
- **Commit.** `feat(login): valida correo y demuestra una bandera local`.
- **SemVer y build.** El proyecto declara `1.0.0+1`. Como ejemplo de corrección compatible, `1.0.1+2` relaciona el tag `v1.0.1` con el build 2 de Flutter, el `versionCode` de Android y el `CFBundleVersion` de iOS. No se publicó un tag para la práctica.

<!-- page -->

## D. Validación automática del login

El formulario reemplaza la validación que solo buscaba una arroba por `validateEmail`, una función pura en `mobile/lib/core/validators.dart`. Recorta espacios externos, distingue el campo vacío y comprueba una estructura básica con dominio. La autenticación real sigue a cargo del proveedor de identidad. La segunda función pura, `passwordStrength`, devuelve un nivel orientativo de 0 a 3. El indicador queda separado de la regla que acepta las contraseñas existentes.

| Escenario probado | Resultado esperado y observado |
|---|---|
| `ana+prueba@example.org` con espacios externos | Correo válido. |
| Correo nulo, vacío o solo con espacios | «El correo es obligatorio». |
| `ana@`, `@example.org`, dominio mal formado o espacio interno | «Ingresa un correo válido». |
| Contraseña corta o vacía | Nivel 0, muy débil. |
| Entradas de prueba con longitud y variedad crecientes | Niveles 1, 2 y 3 en los ejemplos definidos. |
| Interruptor del indicador apagado → encendido → apagado | La vista muestra y oculta el componente durante la misma sesión. |

### Pipeline comprobado

El workflow `.github/workflows/ci.yml` se ejecuta en un PR a `main`. El job `mobile` usa Flutter 3.50.2 en Ubuntu y ejecuta:

~~~sh
cd mobile
flutter pub get
flutter analyze --no-fatal-infos
flutter test
~~~

**Resultado:** 13 pruebas pasaron localmente. El check móvil aprobó el análisis y las pruebas en GitHub Actions. El análisis local informó avisos informativos y terminó con código 0. El check `pwa` también pasó porque es una comprobación obligatoria del monorepo. Los checks y la revisión se aplican independientemente. El PR **sigue abierto y bloqueado hasta recibir la aprobación**.

### Prueba de humo tras la distribución

1. Instalar el binario del canal interno y comparar versión y build con el candidato.
2. Abrir la pantalla de acceso, comprobar mensajes con datos sintéticos y entrar usando una cuenta de prueba.
3. Ejecutar un escaneo de correo y repetir con la red interrumpida. Registrar dispositivo, resultado y versión.
4. Confirmar que la compilación de producción carece del interruptor de depuración. Revisar telemetría por versión, sin datos personales.

<!-- page -->

## E. Distribución móvil y recuperación

| Estrategia | Aplicación al caso |
|---|---|
| Corte directo | Publicar al 100 %. Se descarta para actualizaciones del acceso por la exposición simultánea a una regresión. |
| Escalonado | Aumentar el público de una actualización de Android por porcentajes en Play Console. En iOS, usar los incrementos definidos por App Store Connect. |
| Preview / azul-verde | Probar una candidata en Firebase App Distribution o TestFlight mientras el público usa la versión estable. Es una adaptación móvil de la coexistencia de versiones. |
| Canario | Admitir primero a un grupo reducido de testers o al primer porcentaje de producción para observar estabilidad. |
| Feature flags | Separar la disponibilidad de un componente de la publicación del binario. El laboratorio usa una bandera local de depuración. |
| A/B | Comparar variantes con una métrica definida, por ejemplo finalización del acceso. Posponer hasta contar con una muestra suficiente. |

**Estrategia elegida.** Canal interno → beta cerrada → publicación gradual de actualizaciones. Android puede usar 1 %, 5 %, 20 %, 50 % y 100 % como etapas propuestas. Para iOS se usa el calendario de la tienda. La publicación inicial se valida con testers antes de salir a producción. Esta práctica no distribuyó un binario a tiendas.

| Etapa y ventana propuesta | Condición para avanzar |
|---|---|
| Interno, ≥24 h | Prueba de humo en Android y sin defectos críticos de acceso. |
| Beta cerrada, ≥3 días | Usuarios sin cierres ≥99.5 %, errores de red ≤2 % de intentos, sin fallas críticas. |
| Primer porcentaje y ampliaciones | Mantener umbrales durante la ventana de observación. Extender si hay menos de 500 sesiones o no existe línea base para desinstalaciones. |
| Disponibilidad general | Seguir métricas por versión durante siete días, revisar alertas y documentar anomalías. |

**Medición.** Usuarios sin cierres = usuarios sin crash / usuarios observados por versión. Tasa de errores de red = fallos de red, tiempos de espera y errores 5xx / intentos del flujo medido. Comparar desinstalaciones contra la versión estable con una ventana comparable. Los umbrales y volúmenes anteriores son criterios propuestos.

**Contingencia.** Si falla el acceso o se incumple el umbral, se detiene el avance y se documenta el incidente. Una bandera **remota** ya preparada permitiría desactivar una función aislada. La bandera local de esta práctica solo demuestra el comportamiento de la interfaz. Si se requiere corregir el binario, abrir un hotfix, incrementar el build, validar en QA y enviar la actualización firmada a la tienda. La pausa evita ampliar la exposición; quienes recibieron la versión requieren una corrección posterior. No se usan parches OTA de código en este ejercicio.

<!-- page -->

## F. Demostrador de bandera local

La bandera del indicador de fortaleza vive en `mobile/lib/core/feature_flags.dart` y empieza apagada. El interruptor y el medidor están limitados a compilaciones de depuración. El valor se mantiene durante la sesión de la pantalla y cambia sin recompilar.

1. Desde la rama del PR, ejecutar `cd mobile`, `flutter pub get` y `flutter run` en modo debug.
2. Escribir una contraseña sintética y observar que el medidor permanece oculto.
3. Activar **Indicador de fortaleza**. Cambiar de una entrada corta a una larga con mayúsculas, minúsculas, número y símbolo.
4. Volver a apagar el interruptor. Confirmar que el indicador desaparece.
5. Ejecutar `flutter test test/login_feature_flag_test.dart` para reproducir el caso automatizado.

<div class="proofrow"><figure><img src="p3-flag-off.png"><figcaption>Apagada · sin indicador.</figcaption></figure><figure><img src="p3-flag-on.png"><figcaption>Encendida · fortaleza visible.</figcaption></figure></div>

Las dos capturas muestran el widget real de Flutter renderizado en una prueba a tamaño de teléfono. La instalación en un dispositivo o un emulador queda para la comprobación posterior.

<!-- page -->

## Evidencias de GitHub

<div class="proofrow cloud"><figure><img src="p3-pr.png"><figcaption>PR #5 abierto de feature/login-validation a main.</figcaption></figure><figure><img src="p3-ci.png"><figcaption>GitHub Actions · mobile y pwa exitosos.</figcaption></figure></div>

![Protección de main consultada mediante la API de GitHub](p3-protection.png)

**Protección de rama.** La ficha anterior transcribe los campos verificados mediante la API de GitHub. Las vistas de PR y Actions son capturas de GitHub. La aprobación del revisor y la fusión quedan pendientes.

### Referencias

1. Chacon, S., y Straub, B. (s. f.). [Branching Workflows](https://git-scm.com/book/en/v2/Git-Branching-Branching-Workflows). *Pro Git*.
2. GitHub. (s. f.). [GitHub flow](https://docs.github.com/en/get-started/using-github/github-flow).
3. Atlassian. (s. f.). [Gitflow Workflow](https://www.atlassian.com/git/tutorials/comparing-workflows/gitflow-workflow).
4. Trunk Based Development. (s. f.). [Introduction](https://trunkbaseddevelopment.com/).
5. Google. (s. f.). [Release app updates with staged rollouts](https://support.google.com/googleplay/android-developer/answer/6346149). Apple. (s. f.). [Release a version update in phases](https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/).
6. AWS. (2021). [Blue/Green Deployments on AWS](https://docs.aws.amazon.com/whitepapers/latest/blue-green-deployments/welcome.html). Google SRE. (s. f.). [Canarying Releases](https://sre.google/workbook/canarying-releases/).
7. Unleash. (s. f.). [Feature flag guides](https://docs.getunleash.io/). Statsig. (s. f.). [Feature flags and experimentation](https://docs.statsig.com/welcome).
8. Kubernetes. (s. f.). [Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/).
