# Plan DevOps del Proyecto Móvil

**DataGuardMX · Aplicación Flutter**

Práctica DevOps del primer parcial
Docente: Héctor Saldaña Benítez
Grupo: ING-10-GPDS-DS02SV-25
Equipo: Miriam Edith Garcia Miguel, Sabina Perez Olvera y Eduardo Ochoa Almaraz
Fecha de elaboración: 10 de diciembre de 2026

**Alcance.** App móvil Flutter, sus dependencias operativas y el proceso para probarla y distribuirla.

**Repositorio.** [App móvil en GitHub](https://github.com/Miriam-Edith/DataGuardMX/tree/main/mobile)
**Evidencia inicial.** [Ejecución exitosa de CI](https://github.com/Miriam-Edith/DataGuardMX/actions/runs/48481576457)

<!-- page -->

## 1. Caso de estudio y objetivos

Las personas que usan su correo para operar servicios financieros, escolares o comerciales pueden tardar en enterarse de que su información apareció en una filtración. También resulta difícil distinguir una alerta relevante de una advertencia genérica o saber cómo registrar un incidente. DataGuardMX reúne estas tareas en una aplicación móvil Flutter. Está dirigida a ciudadanos, pequeñas empresas que gestionan consentimientos y personas administradoras que atienden reportes. El flujo prioritario comienza al iniciar sesión, continúa con el escaneo del correo y termina con un resultado que orienta al usuario. Si la consulta falla, el flujo debe mostrar un estado de error y permitir reintentar, evitando confundir una falla con la ausencia de coincidencias.

El valor esperado es que la persona pueda revisar su exposición desde el teléfono y decidir qué acción tomar. El equipo propone tres KPIs: que al menos el 70 % de las personas nuevas complete un escaneo en su primera sesión, que al menos el 99 % de las sesiones transcurra sin cierres inesperados y que el percentil 95 del tiempo de escaneo sea menor a dos segundos. Las metas se validarían con una beta instrumentada.

### Arquitectura de alto nivel

**Pantallas Flutter → ViewModels → ApiService → Firebase Authentication y Firestore.**

- Firebase Authentication gestiona credenciales y la sesión. El acceso con Google en Android depende de que el paquete y la huella de firma estén registrados.
- Firestore guarda perfiles, alertas, reportes y consentimientos. Las consultas externas son dependencias de las funciones de escaneo cuando hay conexión.
- La app conserva datos en caché para consultas compatibles con el modo sin conexión. La versión de Flutter, el archivo de dependencias y el Gradle Wrapper permiten recrear el entorno de compilación.
- El repositorio también contiene otros clientes. La validación descrita en esta práctica corresponde al job `mobile`.

### Objetivos de entrega

1. Validar cada cambio con revisión y pruebas automáticas.
2. Preparar una versión candidata para QA al cierre de cada sprint de dos semanas.
3. Vincular historia, PR, CI y versión, y recoger resultados de pruebas y de uso antes de ampliar la distribución.

<!-- page -->

## 2. Mapa del ciclo DevOps

<div class="map">
<div><b>1. Plan →</b><br>Projects · Historia</div><div><b>2. Code →</b><br>Git · PR</div><div><b>3. Build →</b><br>Flutter · APK</div><div><b>4. Test →</b><br>Flutter test · Reporte</div><div><b>5. Package ↓</b><br>Gradle · AAB</div>
<div><b>10. Feedback</b><br>Issues · Mejoras</div><div><b>← 9. Monitor</b><br>Firebase · SLI</div><div><b>← 8. Operate</b><br>Teams · Runbook</div><div><b>← 7. Deploy</b><br>App Distribution · Entrega</div><div><b>← 6. Release</b><br>GitHub · Tag</div>
</div>

**Feedback regresa a Plan** con resultados de QA, incidencias y mejoras priorizadas.

| Fase | Objetivo | Herramienta y salida | Criterio de hecho |
|---|---|---|---|
| Plan | Priorizar el valor para el usuario. | GitHub Projects · historia y criterios. | Historia priorizada y comprobable. |
| Code | Implementar y revisar un cambio. | Flutter, Git · commits y PR. | Una aprobación y conversaciones resueltas. |
| Build | Reproducir la compilación. | Flutter, Gradle · APK debug. | APK generado sin errores y asociado al commit. |
| Test | Detectar regresiones. | flutter_test · reporte unitario y de widget. | Pruebas aprobadas. |
| Package | Preparar el binario distribuible. | Gradle o Fastlane · AAB o IPA firmado. | Firma, versión y número de build verificados. |
| Release | Identificar un candidato. | GitHub Releases · tag y notas. | Lista de liberación aprobada. |
| Deploy | Entregar al público autorizado. | App Distribution o TestFlight · registro de publicación. | Un tester instala la versión y supera la prueba de humo. |
| Operate | Investigar fallas y restaurar el servicio. | Teams e Issues · bitácora y runbook. | Incidente registrado, responsable asignado y recuperación verificada. |
| Monitor | Medir estabilidad y desempeño. | Crashlytics y Performance · panel y alertas. | Indicadores revisados periódicamente con datos de la versión. |
| Feedback | Mejorar el siguiente sprint. | GitHub Issues · acciones de retrospectiva. | Acción priorizada con criterio de aceptación. |

El job móvil de CI se encuentra operativo. El empaquetado firmado, los canales de testers y la telemetría se describen como diseño de operación.

<!-- page -->

## 3. Versionamiento, CI y distribución

| Rama | Uso y destino de los cambios |
|---|---|
| `main` | Versión estable. Se integra por PR. |
| `develop` | Integración del sprint. Recibe PR de funcionalidad. |
| `feature/HU-03-escanear-correo` | Ejemplo de rama corta que nace de `develop` y vuelve a esa rama. |
| `hotfix/acceso-google` | Corrección urgente desde `main`. Se integra por PR y se incorpora también a `develop`. |

Usar Conventional Commits, por ejemplo `fix(auth): muestra error al iniciar sesión`. La política exige vincular el issue, describir el cambio, adjuntar evidencia, obtener una aprobación, mantener la rama actualizada y resolver conversaciones. En ambas ramas se verificó la protección con checks obligatorios. El repositorio comparte CI con otras interfaces y por ello exige también el check `pwa`.

**Versionado.** Para un prototipo nuevo, la convención pedagógica sería `v0.1.0`. La app existente declara `1.0.0+1` en `mobile/pubspec.yaml`. Las siguientes entregas incrementarán la versión según SemVer y el número de build de acuerdo con el canal. No se registró un tag nuevo para esta práctica.

### CI/CD y criterios de liberación

- **CI operativo.** Push a `develop` y PR a `main` o `develop` disparan `.github/workflows/ci.yml`. El job `mobile` instala Flutter, ejecuta `flutter pub get` y `flutter test`.
- **Ampliación propuesta.** Incorporar análisis estático, cobertura y APK debug. Registrar el binario contra su commit antes de promoverlo.
- **Criterio de merge.** PR actualizado y aprobado, checks verdes, sin conversaciones pendientes y criterios de aceptación comprobados.
- **Criterio de release.** Binario firmado y versionado, notas de versión, cero defectos críticos abiertos y prueba de humo de arranque, acceso y escaneo.
- **Alfa y beta propuestas.** Firebase App Distribution en Android y TestFlight en iOS. Primero el equipo, después testers invitados. Confirmar instalación y respuesta a fallos de red.
- **Producción propuesta.** Promover desde pruebas internas a un rollout gradual con Play Console o App Store. Si una versión falla, detener la expansión y preparar una corrección. Solo usar una bandera remota si el flujo está instrumentado para responder a ella.
- **Firma.** Guardar el keystore y credenciales en GitHub Secrets o en el almacén institucional autorizado. Registrar huellas según el canal y limitar acceso al proceso de firma.

### Estrategia de pruebas

**Entrada.** Historia con criterios, entorno disponible y compilación reproducible.
**Unitarias.** Riesgo inicial, conteos y transformación de respuestas de API.
**Widget.** Renderizado y navegación en 320 y 1100 píxeles.
**Instrumentadas.** Instalación en equipo Android, acceso Google y recorrido acceso → escaneo → resultado, con red normal y con fallo simulado.
**Salida.** Pruebas ejecutadas en verde, evidencia enlazada y flujos críticos validados antes de liberar. Cobertura inicial propuesta de 60 %.

<!-- page -->

## 4. Operación, indicadores y riesgos

| Indicador | Objetivo inicial | Obtención y respuesta |
|---|---|---|
| Primer escaneo completado | ≥ 70 % en primera sesión | Eventos de inicio y fin del flujo. Revisar pasos con mayor abandono. |
| Sesiones sin cierres | ≥ 99 % en 30 días | Crashlytics por versión. Investigar la concentración de fallos por dispositivo. |
| Latencia p95 de escaneo | < 2 s semanal | Firebase Performance o trazas del servicio. Separar fallos de red y llamadas al proveedor. |
| Escaneos fallidos | < 2 % de intentos medidos | Contar errores sin incluir cancelaciones. Revisar cuotas, tiempo de espera y red. |

La instrumentación y los umbrales se proponen para la primera beta. El lunes se revisarán indicadores con muestra suficiente y se guardarán acciones en el repositorio. Los logs excluirán contraseñas, correos y tokens.

| Riesgo | Mitigación |
|---|---|
| Cuota o caída de un proveedor | Distinguir error de consulta de resultado vacío. Aplicar reintento controlado y medir fallos. |
| Huella o firma incorrecta en Android | Registrar huellas por canal, usar almacén seguro y comprobar acceso con Google en QA. |
| Regresión en pantallas o dispositivos | Probar tamaños de pantalla y ejecutar prueba de humo en dispositivo real. |
| Falla de CI o dependencias incompatibles | Fijar versiones, conservar logs y probar las actualizaciones en PR. |
| Datos sensibles en evidencia | Usar cuentas de prueba y redactar logs y capturas antes de compartir. |

### Runbook de primera respuesta

| Falla | Diagnóstico y acción | Cierre |
|---|---|---|
| CI roto | Abrir el job fallido, identificar el cambio y reproducirlo localmente. Publicar un PR de corrección o reversión. | Checks verdes en el PR y en la rama protegida. Enlazar los logs al issue. |
| Credencial vencida o acceso Google fallido | Confirmar el canal, permisos, paquete y huella de firma. Rotar la credencial por el canal autorizado si está vencida. | Iniciar sesión en una instalación limpia de QA y registrar la rotación sin publicar el secreto. |
| Cuota agotada o proveedor inaccesible | Diferenciar 429, timeout y ausencia de coincidencias. Informar en `#ops` y permitir reintento cuando corresponda. | Consulta controlada exitosa y mensaje de error verificado cuando falla la dependencia. |

<!-- page -->

## 5. Comunicación del equipo

### Matriz comparativa

Escala de 1 a 5, donde 5 representa el mayor ajuste al equipo. Los puntajes son una evaluación de la práctica, con igual peso por criterio. Licencias, retención y grabación dependen del plan y de las políticas de cada organización.

| Criterio | Slack | Teams | Discord |
|---|---:|---:|---:|
| Canales e hilos | 5 | 4 | 4 |
| Reuniones y calendario | 3 | 5 | 3 |
| Llamadas | 3 | 5 | 5 |
| Compartir pantalla | 3 | 5 | 5 |
| Bots y automatización | 5 | 4 | 5 |
| Integraciones GitHub, Jira o Drive | 5 | 4 | 3 |
| Permisos y roles | 4 | 5 | 4 |
| Seguridad y gobierno institucional | 4 | 5 | 3 |
| Historial disponible | 2 | 4 | 4 |
| Costo para el equipo educativo | 4 | 4 | 5 |
| Facilidad de uso móvil | 5 | 4 | 5 |
| Grabaciones de reunión | 2 | 4 | 1 |
| **Total sobre 60** | **45** | **53** | **47** |

### Dictamen

Se elige **Microsoft Teams** porque concentra tres necesidades del proyecto: **reuniones de seguimiento con calendario**, **control de pertenencia y permisos** y **colaboración en llamadas con pantalla compartida**. Esta combinación permite revisar una ejecución fallida de CI o reproducir un problema en el emulador durante una daily. Slack destaca por sus hilos e integraciones, pero sus límites de historial y reuniones grupales en el plan gratuito disminuyen su utilidad para este caso. Discord resulta fácil de usar desde el celular y ofrece voz y pantalla compartida, aunque exige organizar fuera del servidor parte del seguimiento académico y la evidencia.

El acceso universitario, la retención, las integraciones y la grabación de reuniones deben confirmarse para las cuentas del equipo. Las decisiones, enlaces a PR y registros de incidentes se conservarán en GitHub para que puedan consultarse en forma independiente del historial del chat. Si la grabación no está habilitada, se capturará únicamente la evidencia autorizada, sin datos privados. Las alertas de CI enviarán un enlace a la ejecución, sin secretos ni trazas completas.

<!-- page -->

## 6. Guía de comunicación

**Espacio propuesto:** equipo privado `DataGuardMX móvil`. Miriam coordinaría la configuración. Sabina y Eduardo serían miembros con acceso a los canales del proyecto. Los responsables de cada tarea se confirman al inicio de sprint.

| Canal | Uso |
|---|---|
| `#anuncios` | Fechas, entregables y decisiones confirmadas. |
| `#dev` | PR, decisiones técnicas y enlaces al board. |
| `#qa` | Casos de prueba, versiones candidatas y evidencia de defectos. |
| `#ops` | CI fallido, fallas de servicios y seguimiento de incidentes. |
| `#dudas` | Preguntas técnicas con contexto y pasos reproducibles. |
| `#random` | Conversaciones informales del equipo. |

**Horario propuesto.** Lunes a viernes de 09:00 a 18:00, hora de Ciudad de México. Daily de 09:15 a 09:30 en el calendario de Teams. Los lunes se reservan los últimos cinco minutos para revisar métricas. Si una persona no asiste, deja en `#dev` qué terminó, qué hará y qué la bloquea. El equipo debe ratificar este horario antes de agendar.

**Plazos de respuesta propuestos.** Incidente que bloquea la entrega, acuse en una hora hábil. Bloqueo de desarrollo, cuatro horas hábiles. Consulta general, un día hábil. Fuera de horario, continuar el siguiente día hábil salvo acuerdo del equipo.

**Convenciones.** Un hilo por tema. Mencionar a la persona responsable cuando se necesite una acción. Reservar las menciones generales para cambios que afecten a todo el equipo. Las preguntas incluyen objetivo, pasos, resultado esperado y evidencia redactada. Los incidentes incluyen hora, versión, impacto, responsable, acción actual y enlace al issue.

**Integraciones previstas.** Fijar el enlace a GitHub Projects y al repositorio en `#dev`, programar las dailies y enviar a `#ops` el nombre del workflow y el enlace al run cuando CI falle. Verificar primero la política institucional de automatizaciones. **Estado:** equipo, canales, calendario y notificaciones pendientes de habilitación en Teams.

<!-- page -->

## 7. Sprint 0 y tablero

**Objetivo.** Asegurar que el equipo pueda probar el flujo móvil principal y que cada historia tenga criterio de aceptación y evidencia. El Sprint 0 se propone para dos semanas desde la fecha acordada por el equipo.

| ID | Historia de usuario | Prioridad | Criterio verificable |
|---|---|---|---|
| HU-01 | Como usuario, quiero entrar con Google para usar mi cuenta del teléfono. | Must | Seleccionar una cuenta en Android y llegar al panel. |
| HU-02 | Como usuario, quiero ver mi nivel de riesgo para decidir qué revisar. | Must | Sin alertas ni reportes, el ViewModel devuelve el riesgo inicial esperado. |
| HU-03 | Como usuario, quiero escanear mi correo para conocer posibles filtraciones. | Must | Una respuesta exitosa muestra el resultado; un fallo de red ofrece reintento. |
| HU-04 | Como usuario, quiero consultar reportes en lista y mapa para ubicar incidentes. | Should | Puedo alternar lista y mapa; un reporte con coordenadas aparece en su ubicación. |
| HU-05 | Como usuario, quiero registrar un consentimiento para consultar lo que autoricé. | Should | El registro aparece asociado a mi cuenta y se puede consultar tras recargar. |
| HU-06 | Como integrante de QA, quiero recibir un APK instalable para verificar el flujo móvil. | Must | Instalo la versión candidata y registro arranque, acceso y escaneo. |
| HU-07 | Como desarrollador, quiero que el PR ejecute pruebas para detectar regresiones. | Must | El check `mobile` queda publicado y un fallo bloquea el merge. |
| HU-08 | Como operador, quiero medir cierres y latencia para investigar regresiones. | Could | Un evento de prueba y una traza aparecen en el panel de QA. |

**Fuera del Sprint 0 (Won’t).** Publicación en tiendas y despliegue a producción. Cada tarjeta tiene un resultado verificable y puede revisarse por separado. HU-06 requiere un binario candidato antes de la prueba de instalación.

| Backlog | To-Do | In-Progress | Review | Done |
|---|---|---|---|---|
| HU-05, HU-08 | HU-04, HU-06 | — | HU-03 | HU-01, HU-02, HU-07 |

**Lectura de la vista local.** Done indica evidencia disponible: acceso con Google confirmado en Android, prueba automatizada de riesgo base y ejecución del job móvil con protección de rama. HU-03 quedó en Review como trabajo por verificar en Android con y sin conexión. Las otras tarjetas se mantienen como planificación inicial. No se atribuyen movimientos a GitHub Projects.

**Regla de avance.** Backlog → To-Do al acordar criterios; In-Progress al iniciar trabajo; Review con evidencia o PR; Done tras revisión y validación. Adjuntar enlaces al asignar un estado. Los bloqueos se indican en la tarjeta y se comunican en la daily.

**Archivo de carga.** [Backlog del Sprint 0 en CSV](./backlog-sprint-0.csv). La creación del proyecto y la carga en GitHub siguen pendientes del permiso `project`.

<!-- page -->

## 8. Evidencias y fuentes

| Requisito | Evidencia y estado |
|---|---|
| Repositorio y README | [DataGuardMX](https://github.com/Miriam-Edith/DataGuardMX). El código Flutter está en `mobile/` y la configuración ejecutable de CI se encuentra en `.github/workflows/`. `ci/` enlaza a la configuración y explica cómo reproducir la validación móvil. |
| CI mínimo | [Ejecución exitosa](https://github.com/Miriam-Edith/DataGuardMX/actions/runs/48481576457). La rama está protegida y el check móvil es obligatorio. |
| Plantillas | Plantilla de PR y formatos para historias y defectos incluidos con la entrega. |
| Sprint 0 | Ocho tarjetas en la vista local y el archivo CSV. Falta crear el board remoto y verificar sus movimientos. |
| Comunicación | Matriz, dictamen, seis canales y horario propuesto. Falta activar Teams y verificar la integración de CI. |
| Demo | Recorrido narrado del mapa, de la vista local del tablero y de la configuración propuesta de Teams. La demo final del espacio activo se completa después de verificar ambas integraciones. |

[Plan en PDF](./evidencias/plan-devops-movil.pdf) | [Demo narrada (3:37)](./evidencias/demo-plan-devops.mp4)

### Referencias consultadas

1. GitHub. (s. f.). [GitHub Actions](https://docs.github.com/actions) y [Planning and tracking with Projects](https://docs.github.com/issues/planning-and-tracking-with-projects).
2. Flutter. (s. f.). [Testing Flutter apps](https://docs.flutter.dev/testing).
3. Google. (s. f.). [Firebase App Distribution](https://firebase.google.com/docs/app-distribution), [Crashlytics](https://firebase.google.com/docs/crashlytics) y [Performance Monitoring](https://firebase.google.com/docs/perf-mon).
4. Microsoft. (s. f.). [Configure Microsoft Teams policies and settings for education organizations](https://learn.microsoft.com/en-us/microsoft-365/education/guide/2-baseline/applications/baseline-apps-teams-policies) y [Teams recording policy](https://learn.microsoft.com/microsoftteams/teams-recording-policy).
5. Slack. (s. f.). [Slack plans and features](https://slack.com/help/articles/115003205446-Slack-plans-and-features).
6. Discord. (s. f.). [Go Live and Screen Share](https://support.discord.com/hc/en-us/articles/360040816151-Go-Live-and-Screen-Share).
7. Preston-Werner, T. (s. f.). [Semantic Versioning 2.0.0](https://semver.org/).
8. Conventional Commits. (s. f.). [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/).
