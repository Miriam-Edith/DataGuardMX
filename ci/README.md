# CI de DataGuardMX móvil

El job móvil se ejecuta desde [GitHub Actions](../.github/workflows/ci.yml). Para reproducir su validación con Flutter 3.50.2 estable:

```sh
cd mobile
flutter pub get
flutter test
```

Para probar el arranque en Android, selecciona un dispositivo en `flutter devices` y ejecuta `flutter run`.

[Plan DevOps móvil](../docs/devops-movil/) · [Ejecución de CI](https://github.com/Miriam-Edith/DataGuardMX/actions/runs/48481576457)
