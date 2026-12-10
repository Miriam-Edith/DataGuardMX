# Arquitectura MVVM en DataGuardMX Mobile

**DataGuardMX Mobile** utiliza el patrón **MVVM (Model-View-ViewModel)** para mantener las pantallas desacopladas de la lógica de estado y red.

```mermaid
flowchart LR
    View["Presentation: View (Widgets)"] -->|observa / invoca| VM["Presentation: ViewModel (ChangeNotifier)"]
    VM -->|llama| API["Core: ApiService (Dio + SecureStorage)"]
    API -->|HTTPS + Bearer JWT| Backend["Backend Express (CQRS) + Supabase"]
    VM -->|expone| Model["Domain: Models"]
```

## Capas

- **Model (`lib/domain/models/models.dart`)**: Estructuras de datos (`UserModel`, `AlertaModel`, `ReporteModel`, `ConsentimientoModel`, `ChatMessageModel`).
- **ViewModel (`lib/presentation/viewmodels/`)**: `AuthViewModel`, `DashboardViewModel`, `ChatbotViewModel`, `SearchViewModel`, `AdminViewModel`. Gestionan `isLoading`, `error`, caché local y llamadas a `ApiService`.
- **View (`lib/presentation/views/`)**: Widgets declarativos que escuchan cambios con `context.watch<ViewModel>()` y envían acciones con `context.read<ViewModel>()`.
- **Core (`lib/core/`)**: `ApiService` (interceptor JWT + descarga de PDFs), `ApiConfig` y `AppTheme`.
