import { Component, OnInit, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ApiService } from '../../core/services/api.service';

interface CIStage {
  id: string;
  order: number;
  name: string;
  job: string;
  status: 'success' | 'failed' | 'skipped' | 'running';
  durationSec: number;
  summary: string;
  checks: string[];
  liveLog?: string;
}

@Component({
  selector: 'app-ci-pipeline',
  standalone: true,
  imports: [FormsModule],
  template: `
    <div style="display:flex;flex-direction:column;gap:20px;">
      <!-- Agente Inteligente CI -->
      <div class="card" [style.border-color]="overallStatus() === 'success' ? 'var(--primary)' : 'var(--danger)'">
        <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px;">
          <div>
            <h2 style="margin:0;">🤖 Agente Inteligente de Pipeline CI</h2>
            <p style="margin:4px 0 0;font-size:13px;color:var(--muted);">
              {{ pipeline()?.['workflowFile'] || '.github/workflows/ci.yml' }} •
              Duración total estimada: {{ pipeline()?.['totalDurationSec'] || 0 }}s
            </p>
          </div>
          <span
            class="badge"
            [style.background]="overallStatus() === 'success' ? 'rgba(16,185,129,0.2)' : 'rgba(239,68,68,0.2)'"
            [style.color]="overallStatus() === 'success' ? 'var(--success)' : 'var(--danger)'"
          >
            {{ overallStatus() === 'success' ? 'PIPELINE SALUDABLE' : 'PIPELINE BLOQUEADO' }}
          </span>
        </div>

        <p style="margin:14px 0;font-size:14px;">{{ agentReply() }}</p>

        @if (recommendations().length > 0) {
          <ul style="margin:0 0 14px;padding-left:20px;font-size:13px;color:var(--muted);">
            @for (rec of recommendations(); track $index) {
              <li>{{ rec }}</li>
            }
          </ul>
        }

        <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px;">
          <button class="btn btn-primary" (click)="runLive()" [disabled]="loading()">
            {{ loading() ? 'Analizando...' : '▶ Ejecutar diagnóstico en vivo' }}
          </button>
          <button class="btn btn-outline" (click)="simulateFail('pwa-build')" [disabled]="loading()">
            🐞 Simular fallo en PWA Build
          </button>
          <button class="btn btn-outline" (click)="load()" [disabled]="loading()">
            🔄 Restablecer
          </button>
        </div>

        <div style="display:flex;gap:8px;">
          <input
            class="input"
            [(ngModel)]="prompt"
            (keyup.enter)="ask()"
            placeholder="Pregunta al Agente sobre seguridad, Flutter, PWA o fallos..."
          />
          <button class="btn btn-primary" (click)="ask()" [disabled]="loading()">Consultar</button>
        </div>
      </div>

      <!-- Grafo Visual Horizontal del Pipeline CI -->
      <div class="card">
        <h3 style="margin-top:0;">📊 Mapa Gráfico del Pipeline CI</h3>
        <div style="display:flex;align-items:stretch;gap:10px;overflow-x:auto;padding-bottom:8px;">
          @for (s of stages(); track s.id; let last = $last) {
            <div style="display:flex;align-items:center;gap:10px;min-width:220px;flex:1;">
              <div
                (click)="selectedStage.set(s)"
                style="flex:1;padding:14px;border-radius:12px;background:var(--surface);cursor:pointer;border:2px solid;"
                [style.border-color]="statusColor(s.status)"
              >
                <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;">
                  <span style="font-size:12px;color:var(--secondary);font-weight:600;">{{ s.job }}</span>
                  <span style="font-size:12px;font-weight:700;" [style.color]="statusColor(s.status)">
                    {{ s.status.toUpperCase() }} • {{ s.durationSec }}s
                  </span>
                </div>
                <strong style="display:block;font-size:14px;margin-bottom:6px;">
                  {{ s.order }}. {{ s.name }}
                </strong>
                <div style="font-size:12px;color:var(--muted);">{{ s.summary }}</div>
              </div>
              @if (!last) {
                <span style="font-size:20px;color:var(--muted);user-select:none;">➔</span>
              }
            </div>
          }
        </div>
      </div>

      @if (selectedStage(); as sel) {
        <div class="card">
          <h3 style="margin-top:0;">🔎 Detalle del paso {{ sel.order }}: {{ sel.name }}</h3>
          <p style="font-size:13px;color:var(--muted);">{{ sel.summary }}</p>
          @if (sel.liveLog) {
            <div style="padding:10px;border-radius:8px;background:var(--surface);font-family:monospace;font-size:12px;margin-bottom:10px;">
              {{ sel.liveLog }}
            </div>
          }
          <div style="display:flex;gap:8px;flex-wrap:wrap;">
            @for (c of sel.checks; track $index) {
              <span class="badge" style="background:rgba(14,165,233,0.18);color:var(--secondary);">{{ c }}</span>
            }
          </div>
        </div>
      }
    </div>
  `,
})
export class CIPipelineComponent implements OnInit {
  private readonly api = inject(ApiService);

  readonly pipeline = signal<Record<string, unknown> | null>(null);
  readonly stages = signal<CIStage[]>([]);
  readonly overallStatus = signal<'success' | 'failed'>('success');
  readonly agentReply = signal('');
  readonly recommendations = signal<string[]>([]);
  readonly selectedStage = signal<CIStage | null>(null);
  readonly loading = signal(false);

  prompt = '';

  ngOnInit(): void {
    this.load();
  }

  statusColor(status: string): string {
    if (status === 'success') return 'var(--success)';
    if (status === 'failed') return 'var(--danger)';
    if (status === 'skipped') return 'var(--muted)';
    return 'var(--warning)';
  }

  private applyResponse(res: Record<string, unknown>): void {
    this.pipeline.set(res);
    const list = (res['stages'] as CIStage[]) || [];
    this.stages.set(list);
    this.overallStatus.set(res['overallStatus'] === 'failed' ? 'failed' : 'success');
    this.agentReply.set(String(res['agentReply'] || res['agentSummary'] || ''));
    this.recommendations.set((res['recommendations'] as string[]) || []);
    if (list.length > 0 && !this.selectedStage()) {
      this.selectedStage.set(list[0]);
    }
  }

  load(): void {
    this.loading.set(true);
    this.api.getCIPipeline().subscribe({
      next: (r) => {
        this.applyResponse(r);
        this.loading.set(false);
      },
      error: () => this.loading.set(false),
    });
  }

  runLive(): void {
    this.loading.set(true);
    this.api.analyzeCIPipeline({ runLiveChecks: true }).subscribe({
      next: (r) => {
        this.applyResponse(r);
        this.loading.set(false);
      },
      error: () => this.loading.set(false),
    });
  }

  simulateFail(stageId: string): void {
    this.loading.set(true);
    this.api.analyzeCIPipeline({ simulateFailureStage: stageId }).subscribe({
      next: (r) => {
        this.applyResponse(r);
        this.loading.set(false);
      },
      error: () => this.loading.set(false),
    });
  }

  ask(): void {
    const q = this.prompt.trim();
    if (!q) return;
    this.prompt = '';
    this.loading.set(true);
    this.api.analyzeCIPipeline({ prompt: q }).subscribe({
      next: (r) => {
        this.applyResponse(r);
        this.loading.set(false);
      },
      error: () => this.loading.set(false),
    });
  }
}
