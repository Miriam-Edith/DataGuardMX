import { Component, inject, signal } from '@angular/core';
import { Router, RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { ApiService } from '../../core/services/api.service';
import { PwaInstallService } from '../../core/services/pwa-install.service';

@Component({
  selector: 'app-shell',
  standalone: true,
  imports: [RouterOutlet, RouterLink, RouterLinkActive],
  template: `
    <div style="min-height:100vh;display:flex;flex-direction:column;">
      <header style="background:var(--surface);border-bottom:1px solid var(--border);padding:12px 20px;display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:12px;">
        <div style="display:flex;align-items:center;gap:12px;">
          <strong style="font-size:18px;color:var(--primary);">🛡️ DataGuardMX</strong>
          <span class="badge" style="background:rgba(0,200,150,0.15);color:var(--primary);">
            {{ api.currentUser()?.role?.toUpperCase() || 'CIUDADANO' }}
          </span>
          <span
            class="badge"
            [style.background]="api.isOnline() ? 'rgba(16,185,129,0.15)' : 'rgba(245,158,11,0.2)'"
            [style.color]="api.isOnline() ? 'var(--success)' : 'var(--warning)'"
          >
            {{ api.isOnline() ? '🟢 En línea' : '🟠 Offline' }}
          </span>
        </div>

        <nav style="display:flex;gap:8px;flex-wrap:wrap;">
          <a class="btn btn-outline" routerLink="/dashboard" routerLinkActive="btn-primary">Riesgo</a>
          <a class="btn btn-outline" routerLink="/alertas" routerLinkActive="btn-primary">Alertas</a>
          <a class="btn btn-outline" routerLink="/incidentes" routerLinkActive="btn-primary">Incidentes</a>
          <a class="btn btn-outline" routerLink="/consentimientos" routerLinkActive="btn-primary">ARCO</a>
          <a class="btn btn-outline" routerLink="/chatbot" routerLinkActive="btn-primary">Guardia IA</a>
          <a class="btn btn-outline" routerLink="/ci" routerLinkActive="btn-primary">⚙️ Agente CI</a>
          <a class="btn btn-outline" routerLink="/buscar" routerLinkActive="btn-primary">Buscar</a>
          <a class="btn btn-outline" routerLink="/perfil" routerLinkActive="btn-primary">Perfil</a>
          @if (api.currentUser()?.role === 'admin') {
            <a class="btn btn-outline" routerLink="/admin" routerLinkActive="btn-primary">Admin</a>
          }
        </nav>

        <div style="display:flex;gap:8px;align-items:center;">
          @if (pwa.canInstall()) {
            <button class="btn btn-primary" (click)="installPwa()">📲 Descargar App</button>
          } @else if (!pwa.isInstalled()) {
            <button class="btn btn-outline" (click)="showInstallTip.set(!showInstallTip())">
              📲 Instalar PWA
            </button>
          }
          <button class="btn btn-danger" (click)="logout()">Salir</button>
        </div>
      </header>

      @if (!api.isOnline()) {
        <div style="background:rgba(245,158,11,0.15);border-bottom:1px solid var(--warning);padding:10px 20px;font-size:13px;">
          📡 <b>Modo sin conexión activo:</b> puedes consultar tus datos guardados y registrar incidentes o consentimientos ARCO; se sincronizarán con Firestore automáticamente al volver a tener internet.
        </div>
      }

      @if (showInstallTip()) {
        <div style="background:rgba(14,165,233,0.15);border-bottom:1px solid var(--secondary);padding:10px 20px;font-size:13px;">
          Para instalar DataGuardMX como app en tu dispositivo: en Chrome/Edge haz clic en el ícono de instalar en la barra de direcciones; en iPhone (Safari) toca <b>Compartir → Agregar a pantalla de inicio</b>.
        </div>
      }

      <main style="flex:1;max-width:1100px;width:100%;margin:0 auto;padding:20px;">
        <router-outlet />
      </main>
    </div>
  `,
})
export class ShellComponent {
  readonly api = inject(ApiService);
  readonly pwa = inject(PwaInstallService);
  private readonly router = inject(Router);
  readonly showInstallTip = signal(false);

  async installPwa(): Promise<void> {
    const res = await this.pwa.promptInstall();
    if (res === 'unavailable') {
      this.showInstallTip.set(true);
    }
  }

  logout(): void {
    this.api.logout().subscribe({
      next: () => this.router.navigate(['/login']),
      error: () => {
        this.api.clearSession();
        this.router.navigate(['/login']);
      },
    });
  }
}
