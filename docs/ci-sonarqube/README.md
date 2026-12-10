# SonarQube y alertas de CI

El workflow de GitHub Actions conserva las pruebas de Flutter y la compilación web. En paralelo, inicia SonarQube Community Build en el runner y analiza el código JavaScript de la API que consume la app móvil. El análisis se hace sobre la revisión del checkout, con un servidor temporal. SonarQube aplica el Quality Gate predeterminado y el workflow publica el artefacto `sonar-quality-gate` cuando hay un resultado. El servidor se destruye al terminar y cada corrida empieza sin historial. Dart se comprueba con el trabajo de Flutter.

Cuando falla un trabajo, `notificar` incluye el trabajo fallido y el enlace de la ejecución. Para habilitar la entrega, crea un webhook de Discord y guarda su URL en **Settings → Secrets and variables → Actions** con nombre `DISCORD_CI_WEBHOOK`. La entrega externa se habilita en pushes a `main` o `develop`. En pull requests y cuando falta el secreto, el mismo envío HTTP se comprueba contra un receptor temporal del runner. El registro permite distinguir la simulación de una entrega a Discord.

## Evidencia

- [Video corto de la integración](./video-integracion-ci.mp4).
- [Pipeline con SonarQube y Quality Gate aprobado](https://github.com/Miriam-Edith/DataGuardMX/actions/runs/48580224714).
- [Fallo controlado y alerta entregada al receptor de prueba](https://github.com/Miriam-Edith/DataGuardMX/actions/runs/48579414606/job/149269797991). La ejecución de prueba también registró el ajuste pendiente de la credencial temporal de SonarQube, corregido en la ejecución aprobada.
