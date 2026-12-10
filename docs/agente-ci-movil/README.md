# Agente CI de DataGuardMX móvil

El módulo **Agente CI** consulta la última ejecución pública de GitHub Actions de DataGuardMX. Lee el trabajo `mobile` y muestra sus pasos, tiempos publicados, estado y progreso. El diagnóstico indica si GitHub está preparando el trabajo, si sigue activo o qué paso falló.

Mientras hay una ejecución activa, el panel consulta GitHub cada 20 segundos. El botón de actualización permite obtener una ejecución nueva. Si falla la conexión o GitHub limita las consultas, el panel muestra el problema y conserva el último resultado recibido. Para localizar los logs se puede copiar el enlace de la ejecución.

## Reproducción

1. Instala la app Flutter desde `mobile/` y abre **Agente CI**.
2. Con un PR autorizado que esté ejecutando CI, pulsa **Actualizar GitHub Actions**.
3. Observa los estados de espera, ejecución y finalización. Contrasta el identificador con GitHub Actions.
4. Desde `mobile/`, ejecuta `flutter test test/ci_pipeline_test.dart` para comprobar la lectura de pasos y el estado cuando el trabajo móvil está ausente.

La app usa la API pública en modo lectura, sin token integrado. El diagnóstico se deriva de reglas sobre los estados publicados por GitHub.

## Evidencia de la práctica

- [Video narrado del progreso (1:05)](./video-pipeline-ci.mp4).
- [PR #6](https://github.com/Miriam-Edith/DataGuardMX/pull/6) y [ejecución real de referencia](https://github.com/Miriam-Edith/DataGuardMX/actions/runs/48572086768).
- La secuencia muestra capturas del widget Flutter con estados registrados de GitHub: preparación de Flutter, dependencias, pruebas y finalización del trabajo móvil.
