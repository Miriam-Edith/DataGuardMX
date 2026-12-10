import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { ApiService } from '../../core/services/api.service';
import { PwaInstallService } from '../../core/services/pwa-install.service';

@Component({
  selector: 'app-login',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div style="min-height:100vh;display:flex;align-items:center;justify-content:center;padding:24px;">
      <div class="card" style="width:100%;max-width:440px;">
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:20px;">
          <div>
            <h1 style="margin:0;font-size:24px;color:var(--primary);">🛡️ DataGuardMX</h1>
            <p style="margin:4px 0 0;font-size:13px;color:var(--muted);">
              Tu identidad digital bajo control (Firebase + PWA)
            </p>
          </div>
          @if (pwa.canInstall()) {
            <button class="btn btn-outline" (click)="installApp()" title="Descargar / Instalar App">
              📲 Instalar App
            </button>
          }
        </div>

        <div style="display:flex;gap:8px;margin-bottom:20px;">
          <button
            class="btn"
            style="flex:1;"
            [class.btn-primary]="!isRegister()"
            [class.btn-outline]="isRegister()"
            (click)="isRegister.set(false); message.set('')"
          >
            Iniciar sesión
          </button>
          <button
            class="btn"
            style="flex:1;"
            [class.btn-primary]="isRegister()"
            [class.btn-outline]="!isRegister()"
            (click)="isRegister.set(true); message.set('')"
          >
            Crear cuenta
          </button>
        </div>

        <form (ngSubmit)="submit()" style="display:flex;flex-direction:column;gap:12px;">
          @if (isRegister()) {
            <input class="input" [(ngModel)]="nombre" name="nombre" placeholder="Nombre completo" required />
            <select class="input" [(ngModel)]="role" name="role">
              <option value="ciudadano">Ciudadano</option>
              <option value="empresa">Empresa</option>
            </select>
            @if (role === 'empresa') {
              <input class="input" [(ngModel)]="empresaNombre" name="empresaNombre" placeholder="Nombre de la empresa" />
            }
            <input class="input" [(ngModel)]="telefono" name="telefono" placeholder="Teléfono (opcional)" />
          }

          <input class="input" type="email" [(ngModel)]="email" name="email" placeholder="Correo electrónico" required />
          <input class="input" type="password" [(ngModel)]="password" name="password" placeholder="Contraseña (mín. 6)" required />

          @if (message()) {
            <p style="margin:0;font-size:13px;color:var(--warning);">{{ message() }}</p>
          }

          <button class="btn btn-primary" type="submit" [disabled]="loading()">
            {{ loading() ? 'Procesando...' : (isRegister() ? 'Registrarme' : 'Entrar') }}
          </button>
        </form>

        <div style="display:flex;align-items:center;gap:10px;margin:14px 0;">
          <div style="flex:1;height:1px;background:var(--border);"></div>
          <span style="font-size:12px;color:var(--muted);">o</span>
          <div style="flex:1;height:1px;background:var(--border);"></div>
        </div>

        <button
          class="btn btn-outline"
          style="width:100%;"
          type="button"
          [disabled]="loading()"
          (click)="loginGoogle()"
        >
          🔐 Continuar con Google
        </button>

        @if (!isRegister()) {
          <div style="display:flex;justify-content:center;margin-top:14px;font-size:13px;">
            <button class="btn btn-outline" style="padding:6px 10px;font-size:12px;" (click)="forgot()">
              ¿Olvidaste tu contraseña?
            </button>
          </div>
        }
      </div>
    </div>
  `,
})
export class LoginComponent {
  private readonly api = inject(ApiService);
  private readonly router = inject(Router);
  readonly pwa = inject(PwaInstallService);

  readonly isRegister = signal(false);
  readonly loading = signal(false);
  readonly message = signal('');

  email = '';
  password = '';
  nombre = '';
  role = 'ciudadano';
  empresaNombre = '';
  telefono = '';

  async installApp(): Promise<void> {
    await this.pwa.promptInstall();
  }

  submit(): void {
    this.loading.set(true);
    this.message.set('');

    if (this.isRegister()) {
      this.api
        .register({
          email: this.email,
          password: this.password,
          nombre: this.nombre,
          role: this.role,
          empresa_nombre: this.role === 'empresa' ? this.empresaNombre : undefined,
          telefono: this.telefono || undefined,
        })
        .subscribe({
          next: () => {
            this.loading.set(false);
            this.router.navigate(['/dashboard']);
          },
          error: (e: Error) => {
            this.loading.set(false);
            this.message.set(e?.message || 'Error al registrar usuario');
          },
        });
      return;
    }

    this.api.login(this.email, this.password).subscribe({
      next: () => {
        this.loading.set(false);
        this.router.navigate(['/dashboard']);
      },
      error: (e: Error) => {
        this.loading.set(false);
        this.message.set(e?.message || 'Credenciales inválidas');
      },
    });
  }

  loginGoogle(): void {
    this.loading.set(true);
    this.message.set('');
    this.api.loginWithGoogle().subscribe({
      next: () => {
        this.loading.set(false);
        this.router.navigate(['/dashboard']);
      },
      error: (e: Error) => {
        this.loading.set(false);
        this.message.set(e?.message || 'Error al iniciar sesión con Google');
      },
    });
  }

  forgot(): void {
    if (!this.email) {
      this.message.set('Escribe tu correo electrónico arriba primero.');
      return;
    }
    this.loading.set(true);
    this.api.forgotPassword(this.email).subscribe({
      next: (r) => {
        this.loading.set(false);
        this.message.set(r.message);
      },
      error: (e: Error) => {
        this.loading.set(false);
        this.message.set(e?.message || 'Error al enviar solicitud');
      },
    });
  }
}
