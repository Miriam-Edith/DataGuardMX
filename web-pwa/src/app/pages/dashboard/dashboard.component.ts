import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ApiService, type EmailBreach } from '../../core/services/api.service';

@Component({
  selector: 'app-dashboard',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div style="display:flex;flex-direction:column;gap:20px;">
      <div>
        <h2 style="margin:0;">Hola, {{ api.currentUser()?.nombre || api.currentUser()?.email }}</h2>
        <p style="margin:4px 0 0;color:var(--muted);font-size:13px;">
          Panel de ciberseguridad y monitoreo en tiempo real
        </p>
      </div>

      <div class="card" style="display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:16px;">
        <div>
          <div style="font-size:13px;color:var(--muted);">Semáforo de Riesgo</div>
          <div style="font-size:28px;font-weight:700;color:var(--primary);">
            {{ (checkResult()?.['riskLevel'] || 'bajo').toString().toUpperCase() }}
          </div>
        </div>
        <button class="btn btn-primary" (click)="scanEmail()" [disabled]="scanning()">
          {{ scanning() ? 'Escaneando...' : '🔍 Escanear mi correo' }}
        </button>
      </div>

      @if (scanError(); as message) {
        <section class="card" role="alert">
          <strong>Escaneo no completado</strong>
          <p class="breach-meta">{{ message }}</p>
        </section>
      }

      @if (breachResult(); as breaches) {
        <section
          class="card"
          aria-live="polite"
          [style.border-color]="breaches.length ? 'var(--warning)' : 'var(--success)'"
        >
          <h3 class="breach-heading">Filtraciones de tu correo</h3>
          @if (breaches.length) {
            <p class="breach-meta">{{ breaches.length }} {{ breaches.length === 1 ? 'coincidencia' : 'coincidencias' }} en XposedOrNot.</p>
            <ul class="breach-list">
              @for (breach of breaches; track breach.name) {
                <li>
                  <strong>{{ breach.name }}</strong>
                  @if (breach.domain || breach.date) {
                    <p class="breach-meta">
                      {{ breach.domain }}{{ breach.domain && breach.date ? ' · ' : '' }}{{ breach.date }}
                    </p>
                  }
                  @if (breach.description) {
                    <p>{{ breach.description }}</p>
                  }
                  @if (breach.dataClasses.length) {
                    <p><strong>Tipos de datos expuestos</strong></p>
                    <ul class="breach-tags">
                      @for (category of breach.dataClasses; track category) {
                        <li>{{ category }}</li>
                      }
                    </ul>
                  }
                </li>
              }
            </ul>
          } @else {
            <p class="breach-meta">Tu correo no aparece en las filtraciones indexadas por XposedOrNot.</p>
          }
        </section>
      }

      <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:16px;">
        <div class="card">
          <h3 style="margin-top:0;">🔑 Verificar contraseña filtrada</h3>
          <p style="font-size:13px;color:var(--muted);">k-anonimato SHA-1 (HIBP Pwned Passwords)</p>
          <div class="password-check">
            <div class="password-field">
              <input
                id="password-to-check"
                class="input"
                [type]="showPassword() ? 'text' : 'password'"
                [(ngModel)]="passToCheck"
                aria-label="Contraseña a verificar"
                autocomplete="off"
                autocapitalize="none"
                spellcheck="false"
                placeholder="Contraseña..."
              />
              <button
                class="btn btn-outline"
                type="button"
                aria-controls="password-to-check"
                [attr.aria-label]="showPassword() ? 'Ocultar contraseña' : 'Mostrar contraseña'"
                (click)="showPassword.set(!showPassword())"
              >{{ showPassword() ? 'Ocultar' : 'Mostrar' }}</button>
            </div>
            <button class="btn btn-primary" (click)="checkPassword()">Verificar</button>
          </div>
          @if (passResult()) {
            <p style="margin:10px 0 0;font-size:13px;" [style.color]="passResult()?.['pwned'] ? 'var(--danger)' : 'var(--success)'">
              {{ passResult()?.['message'] }}
            </p>
          }
        </div>

        <div class="card">
          <h3 style="margin-top:0;">🔗 Analizar enlace sospechoso</h3>
          <p style="font-size:13px;color:var(--muted);">Cloudflare Security DNS + Shodan InternetDB</p>
          <div style="display:flex;gap:8px;">
            <input class="input" type="url" [(ngModel)]="urlToCheck" placeholder="https://ejemplo.com" />
            <button class="btn btn-primary" (click)="checkUrl()">Analizar</button>
          </div>
          @if (urlResult()) {
            <p style="margin:10px 0 0;font-size:13px;" [style.color]="urlResult()?.['malicious'] ? 'var(--danger)' : 'var(--success)'">
              {{ urlResult()?.['message'] }}
            </p>
          }
        </div>
      </div>

      <div class="card">
        <h3 style="margin-top:0;">Últimas filtraciones e incidentes</h3>
        @if (latestBreaches().length === 0) {
          <p style="color:var(--muted);">No hay incidentes recientes.</p>
        } @else {
          <div style="display:flex;flex-direction:column;gap:10px;">
            @for (b of latestBreaches(); track $index) {
              <div style="padding:12px;border-radius:10px;background:var(--surface);border:1px solid var(--border);">
                <strong>{{ b['name'] }}</strong>
                <div style="font-size:13px;color:var(--muted);">{{ b['domain'] }} — {{ b['description'] }}</div>
              </div>
            }
          </div>
        }
      </div>
    </div>
  `,
  styles: [
    `
      .password-check, .password-field { display: flex; gap: 8px; }
      .password-check { flex-wrap: wrap; }
      .password-field { flex: 1 1 190px; min-width: 0; }
      .password-field .input { flex: 1; min-width: 0; }
      .breach-heading { margin: 0; }
      .breach-meta { margin: 4px 0 0; color: var(--muted); font-size: 14px; }
      .breach-list, .breach-tags { list-style: none; padding: 0; }
      .breach-list { display: grid; gap: 10px; margin: 14px 0 0; }
      .breach-list > li {
        padding: 14px;
        border: 1px solid var(--border);
        border-radius: 12px;
        background: var(--surface);
        overflow-wrap: anywhere;
      }
      .breach-list p:not(.breach-meta) { margin: 8px 0 0; font-size: 14px; }
      .breach-tags { display: flex; flex-wrap: wrap; gap: 6px; margin: 6px 0 0; }
      .breach-tags li {
        padding: 3px 9px;
        color: var(--text);
        background: var(--card);
        border: 1px solid var(--border);
        border-radius: 999px;
        font-size: 12px;
      }
    `,
  ],
})
export class DashboardComponent implements OnInit {
  readonly api = inject(ApiService);
  readonly checkResult = signal<Record<string, unknown> | null>(null);
  readonly breachResult = signal<EmailBreach[] | null>(null);
  readonly scanError = signal<string | null>(null);
  readonly latestBreaches = signal<Record<string, unknown>[]>([]);
  readonly scanning = signal(false);

  passToCheck = '';
  readonly showPassword = signal(false);
  urlToCheck = '';
  readonly passResult = signal<Record<string, unknown> | null>(null);
  readonly urlResult = signal<Record<string, unknown> | null>(null);

  ngOnInit(): void {
    this.api.getFullSecurityCheck().subscribe({ next: (r) => this.checkResult.set(r) });
    this.api.getLatestBreaches(8).subscribe({ next: (r) => this.latestBreaches.set(r) });
  }

  scanEmail(): void {
    if (this.scanning()) return;
    this.scanning.set(true);
    this.breachResult.set(null);
    this.scanError.set(null);
    this.api.checkMyBreaches().subscribe({
      next: (r) => {
        this.breachResult.set(r);
        this.scanning.set(false);
      },
      error: (error: unknown) => {
        this.scanError.set(error instanceof Error ? error.message : 'No se pudo escanear tu correo.');
        this.scanning.set(false);
      },
    });
  }

  checkPassword(): void {
    if (!this.passToCheck) return;
    this.api.checkPasswordLeak(this.passToCheck).subscribe({
      next: (r) => this.passResult.set(r),
    });
  }

  checkUrl(): void {
    if (!this.urlToCheck.trim()) return;
    this.api.checkUrlSafety(this.urlToCheck).subscribe({
      next: (r) => this.urlResult.set(r),
    });
  }
}
