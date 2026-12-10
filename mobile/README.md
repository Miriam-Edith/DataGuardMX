# 🛡️ DataGuardMX Mobile (Flutter)

Aplicación móvil multiplataforma (Android, iOS, Web y Desktop) de **DataGuardMX**, construida con **Flutter** bajo arquitectura **MVVM (Model-View-ViewModel)**, conectada al backend Node.js/Express con arquitectura **CQRS**.

---

## 🧱 Arquitectura (MVVM)

```text
lib/
├── core/
│   ├── config/          # Tema Material 3 y configuración dinámica de URL API
│   └── network/         # Cliente Dio con interceptor JWT (FlutterSecureStorage)
├── domain/
│   └── models/          # Modelos de dominio (User, Alerta, Reporte, Consentimiento, etc.)
└── presentation/
    ├── viewmodels/      # ViewModels (ChangeNotifier) con estado y lógica de presentación
    └── views/           # Pantallas Flutter reactivas
```

Consulta la documentación detallada en [docs/ARQUITECTURA_MVVM.md](docs/ARQUITECTURA_MVVM.md).

---

## 🚀 Cómo ejecutar

1. **Levanta el backend** (`D:\01_Proyectos\dataguard\backend`):
   ```bash
   npm install
   npm run dev
   ```
2. **Instala dependencias y corre la app Flutter**:
   ```bash
   flutter pub get
   flutter run
   ```
   > **Tip:** En emulador Android la URL por defecto es `http://10.0.2.2:3001/api`. Si usas un dispositivo físico, cámbiala desde el ícono de servidor en la pantalla de Login.

---

## Inicio de sesión con Google en Android

En Firebase Authentication del proyecto `h-awp-5e38c`, habilita el
proveedor Google. Registra la huella SHA-1 de la clave que firma la
compilación de `com.dataguardmx.dataguardmx_app`. Puedes consultar la
huella con `.\gradlew.bat signingReport` desde `android`.

Copia el ID de cliente OAuth de tipo **Aplicación web** del mismo
proyecto y pásalo al ejecutar Flutter desde `mobile`.

```powershell
flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=TU_ID_WEB.apps.googleusercontent.com
```

En la pantalla de inicio de sesión, usa la configuración de servidor
Firebase para acceder con Google.

## 🧪 Calidad y pruebas

```bash
flutter analyze
flutter test
```
