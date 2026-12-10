import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ApiService, UserDto } from '../../core/services/api.service';

@Component({
  selector: 'app-alertas',
  standalone: true,
  template: `
    <div class="card">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:16px;">
        <h2 style="margin:0;">🚨 Alertas de Seguridad</h2>
        <button class="btn btn-outline" (click)="onlyUnread.set(!onlyUnread())">
          {{ onlyUnread() ? 'Ver todas' : 'Solo no leídas' }}
        </button>
      </div>
      @for (a of filtered(); track a['id']) {
        <div style="padding:12px;border-radius:10px;background:var(--surface);border:1px solid var(--border);margin-bottom:8px;display:flex;justify-content:space-between;align-items:center;gap:12px;">
          <div>
            <strong>{{ a['mensaje'] }}</strong>
            <div style="font-size:12px;color:var(--muted);">Severidad: {{ a['severidad'] }}</div>
          </div>
          @if (!a['leida']) {
            <button class="btn btn-primary" (click)="markRead(a['id'])">Marcar leída</button>
          } @else {
            <span class="badge" style="color:var(--success);">Leída</span>
          }
        </div>
      } @empty {
        <p style="color:var(--muted);">No hay alertas en esta vista.</p>
      }
    </div>
  `,
})
export class AlertasComponent implements OnInit {
  private readonly api = inject(ApiService);
  readonly items = signal<Record<string, unknown>[]>([]);
  readonly onlyUnread = signal(false);

  filtered(): Record<string, unknown>[] {
    return this.onlyUnread() ? this.items().filter((a) => !a['leida']) : this.items();
  }

  ngOnInit(): void {
    this.load();
  }

  load(): void {
    this.api.getAlertas().subscribe({ next: (r) => this.items.set(r) });
  }

  markRead(id: unknown): void {
    this.api.markAlertaRead(id as string).subscribe({ next: () => this.load() });
  }
}

@Component({
  selector: 'app-incidentes',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:16px;">
      <div class="card">
        <h3 style="margin-top:0;">📝 Reportar incidente</h3>
        <div style="display:flex;flex-direction:column;gap:10px;">
          <input class="input" [(ngModel)]="tipo" placeholder="Tipo de incidente" />
          <input class="input" [(ngModel)]="ubicacion" placeholder="Ubicación / Sitio" />
          <textarea class="input" rows="3" [(ngModel)]="descripcion" placeholder="Descripción"></textarea>
          <button class="btn btn-outline" type="button" (click)="getGps()">
            📍 Usar mi ubicación GPS (Nominatim)
          </button>
          <button class="btn btn-primary" (click)="crear()">Enviar reporte</button>
        </div>
      </div>

      <div class="card">
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px;">
          <h3 style="margin:0;">Incidentes ({{ reportes().length }})</h3>
          <button class="btn btn-outline" (click)="api.openExportPdf('/export/incidentes')">📄 PDF</button>
        </div>
        @for (r of reportes(); track r['id']) {
          <div style="padding:10px;border-radius:10px;background:var(--surface);margin-bottom:8px;">
            <strong>{{ r['tipo_contaminante'] }}</strong>
            <div style="font-size:12px;color:var(--primary);">{{ r['ubicacion'] }}</div>
            <div style="font-size:13px;color:var(--muted);">{{ r['descripcion'] }}</div>
          </div>
        } @empty {
          <p style="color:var(--muted);">No hay reportes registrados.</p>
        }
      </div>
    </div>
  `,
})
export class IncidentesComponent implements OnInit {
  readonly api = inject(ApiService);
  readonly reportes = signal<Record<string, unknown>[]>([]);
  tipo = 'Filtración de datos';
  ubicacion = '';
  descripcion = '';
  lat?: number;
  lng?: number;

  ngOnInit(): void {
    this.load();
  }

  load(): void {
    this.api.getAllReportes().subscribe({ next: (r) => this.reportes.set(r) });
  }

  getGps(): void {
    navigator.geolocation?.getCurrentPosition((pos) => {
      this.lat = pos.coords.latitude;
      this.lng = pos.coords.longitude;
      this.api.reverseGeocode(this.lat, this.lng).subscribe({
        next: (r) => {
          if (!this.ubicacion && r.displayName) this.ubicacion = r.displayName;
        },
      });
    });
  }

  crear(): void {
    if (!this.ubicacion || !this.descripcion) return;
    this.api
      .createReporte({
        tipo_contaminante: this.tipo,
        ubicacion: this.ubicacion,
        descripcion: this.descripcion,
        latitud: this.lat,
        longitud: this.lng,
      })
      .subscribe({
        next: () => {
          this.ubicacion = '';
          this.descripcion = '';
          this.load();
        },
      });
  }
}

@Component({
  selector: 'app-consentimientos',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div style="display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:16px;">
      <div class="card">
        <h3 style="margin-top:0;">⚖️ Otorgar consentimiento ARCO</h3>
        <div style="display:flex;flex-direction:column;gap:10px;">
          <input class="input" [(ngModel)]="empresa" placeholder="Empresa / Entidad" />
          <input class="input" [(ngModel)]="finalidad" placeholder="Finalidad del tratamiento" />
          <input class="input" [(ngModel)]="vigencia" placeholder="Vigencia (ej. 1 año)" />
          <button class="btn btn-primary" (click)="crear()">Guardar</button>
        </div>
      </div>

      <div class="card">
        <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px;gap:8px;flex-wrap:wrap;">
          <h3 style="margin:0;">Consentimientos ({{ items().length }})</h3>
          <div style="display:flex;gap:8px;">
            <button class="btn btn-outline" (click)="api.openExportPdf('/export/consentimientos')">📄 PDF</button>
            @if (api.currentUser()?.role !== 'ciudadano') {
              <button class="btn btn-outline" (click)="api.openExportPdf('/export/certificado-arco')">🏅 Certificado</button>
            }
          </div>
        </div>
        @for (c of items(); track c['id']) {
          <div style="padding:10px;border-radius:10px;background:var(--surface);margin-bottom:8px;display:flex;justify-content:space-between;align-items:center;">
            <div>
              <strong>{{ c['empresa'] || c['empresa_nombre'] }}</strong>
              <div style="font-size:12px;color:var(--muted);">{{ c['finalidad'] }} • {{ c['estado'] }}</div>
            </div>
            @if (c['estado'] === 'activo') {
              <button class="btn btn-danger" (click)="revocar(c['id'])">Revocar</button>
            }
          </div>
        } @empty {
          <p style="color:var(--muted);">No tienes consentimientos registrados.</p>
        }
      </div>
    </div>
  `,
})
export class ConsentimientosComponent implements OnInit {
  readonly api = inject(ApiService);
  readonly items = signal<Record<string, unknown>[]>([]);
  empresa = '';
  finalidad = 'Atención a clientes';
  vigencia = '1 año';

  ngOnInit(): void {
    this.load();
  }

  load(): void {
    this.api.getConsentimientos().subscribe({ next: (r) => this.items.set(r) });
  }

  crear(): void {
    if (!this.empresa) return;
    this.api
      .createConsentimiento({
        empresa: this.empresa,
        finalidad: this.finalidad,
        vigencia: this.vigencia,
      })
      .subscribe({
        next: () => {
          this.empresa = '';
          this.load();
        },
      });
  }

  revocar(id: unknown): void {
    this.api.revokeConsentimiento(id as string).subscribe({ next: () => this.load() });
  }
}

@Component({
  selector: 'app-chatbot',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div class="card" style="display:flex;flex-direction:column;height:70vh;">
      <h3 style="margin-top:0;">🤖 Guardia IA</h3>
      <div style="flex:1;overflow-y:auto;display:flex;flex-direction:column;gap:8px;margin-bottom:12px;">
        @for (m of messages(); track $index) {
          <div
            style="max-width:80%;padding:10px 14px;border-radius:12px;"
            [style.align-self]="m.isUser ? 'flex-end' : 'flex-start'"
            [style.background]="m.isUser ? 'var(--primary)' : 'var(--surface)'"
            [style.color]="m.isUser ? 'var(--bg)' : 'var(--text)'"
          >
            {{ m.text }}
          </div>
        }
      </div>
      <div style="display:flex;gap:8px;">
        <input class="input" [(ngModel)]="input" (keyup.enter)="send()" placeholder="Pregúntale a Guardia..." />
        <button class="btn btn-primary" (click)="send()">Enviar</button>
      </div>
    </div>
  `,
})
export class ChatbotComponent {
  private readonly api = inject(ApiService);
  readonly messages = signal<{ text: string; isUser: boolean }[]>([
    { text: '¡Hola! Soy Guardia, tu asistente de privacidad en DataGuardMX.', isUser: false },
  ]);
  input = '';

  send(): void {
    const text = this.input.trim();
    if (!text) return;
    this.input = '';
    this.messages.update((m) => [...m, { text, isUser: true }]);
    this.api.sendChatbotMessage(text).subscribe({
      next: (r) =>
        this.messages.update((m) => [
          ...m,
          { text: String(r['reply'] || 'Sin respuesta'), isUser: false },
        ]),
    });
  }
}

@Component({
  selector: 'app-search',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div class="card">
      <h3 style="margin-top:0;">🔍 Buscador Avanzado</h3>
      <div style="display:flex;gap:8px;margin-bottom:16px;">
        <input class="input" [(ngModel)]="q" (keyup.enter)="run()" placeholder="Buscar incidentes o consentimientos..." />
        <button class="btn btn-primary" (click)="run()">Buscar</button>
      </div>
      @for (r of results(); track $index) {
        <div style="padding:10px;border-radius:10px;background:var(--surface);margin-bottom:8px;">
          <strong>{{ r['title'] || r['tipo_contaminante'] || r['empresa'] || 'Resultado' }}</strong>
          <div style="font-size:13px;color:var(--muted);">{{ r['description'] || r['descripcion'] || r['finalidad'] }}</div>
        </div>
      }
    </div>
  `,
})
export class SearchComponent {
  private readonly api = inject(ApiService);
  q = '';
  readonly results = signal<Record<string, unknown>[]>([]);

  run(): void {
    this.api.search(this.q).subscribe({
      next: (r) =>
        this.results.set(((r['results'] || r['data'] || []) as Record<string, unknown>[])),
    });
  }
}

@Component({
  selector: 'app-profile',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div class="card" style="max-width:520px;">
      <h3 style="margin-top:0;">👤 Mi Perfil</h3>
      <div style="display:flex;flex-direction:column;gap:10px;">
        <input class="input" [value]="api.currentUser()?.email || ''" disabled />
        <input class="input" [(ngModel)]="nombre" placeholder="Nombre" />
        <input class="input" [(ngModel)]="telefono" placeholder="Teléfono" />
        <button class="btn btn-primary" (click)="save()">Guardar cambios</button>
        @if (msg()) {
          <p style="margin:0;color:var(--primary);">{{ msg() }}</p>
        }
      </div>
    </div>
  `,
})
export class ProfileComponent {
  readonly api = inject(ApiService);
  nombre = this.api.currentUser()?.nombre || '';
  telefono = this.api.currentUser()?.telefono || '';
  readonly msg = signal('');

  save(): void {
    this.api.updateProfile({ nombre: this.nombre, telefono: this.telefono }).subscribe({
      next: () => this.msg.set('Perfil actualizado'),
    });
  }
}

@Component({
  selector: 'app-admin',
  standalone: true,
  template: `
    <div class="card">
      <h3 style="margin-top:0;">👑 Administración de Usuarios</h3>
      @for (u of users(); track u.id) {
        <div style="padding:10px;border-radius:10px;background:var(--surface);margin-bottom:8px;display:flex;justify-content:space-between;align-items:center;">
          <div>
            <strong>{{ u.nombre || u.email }}</strong>
            <div style="font-size:12px;color:var(--muted);">{{ u.email }} • {{ u.role }}</div>
          </div>
          <button
            class="btn"
            [class.btn-danger]="u.is_active"
            [class.btn-primary]="!u.is_active"
            (click)="toggle(u)"
          >
            {{ u.is_active ? 'Desactivar' : 'Activar' }}
          </button>
        </div>
      }
    </div>
  `,
})
export class AdminComponent implements OnInit {
  private readonly api = inject(ApiService);
  readonly users = signal<UserDto[]>([]);

  ngOnInit(): void {
    this.load();
  }

  load(): void {
    this.api.getUsers().subscribe({ next: (u) => this.users.set(u) });
  }

  toggle(u: UserDto): void {
    this.api.updateUserStatus(u.id, !u.is_active).subscribe({ next: () => this.load() });
  }
}
