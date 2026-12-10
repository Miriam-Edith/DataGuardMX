import { TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';
import { ApiService, type EmailBreach } from '../../core/services/api.service';
import { DashboardComponent } from './dashboard.component';

describe('Escaneo de correo en el panel', () => {
  async function renderScan(result: EmailBreach[] | Error): Promise<HTMLElement> {
    await TestBed.configureTestingModule({
      imports: [DashboardComponent],
      providers: [{
        provide: ApiService,
        useValue: {
          currentUser: () => ({ nombre: 'Usuario de prueba' }),
          getFullSecurityCheck: () => of({ riskLevel: 'bajo' }),
          getLatestBreaches: () => of([]),
          checkMyBreaches: () =>
            result instanceof Error ? throwError(() => result) : of(result),
        },
      }],
    }).compileComponents();

    const fixture = TestBed.createComponent(DashboardComponent);
    fixture.detectChanges();
    const root: HTMLElement = fixture.nativeElement;
    root.querySelector<HTMLButtonElement>('button.btn-primary')!.click();
    fixture.detectChanges();
    return root;
  }

  it('muestra los detalles de cada coincidencia', async () => {
    const root = await renderScan([
      {
        name: 'Servicio de prueba',
        domain: 'example.com',
        date: '2024',
        description: 'Resumen del incidente de prueba.',
        dataClasses: ['Correos electrónicos'],
      },
    ]);

    const result = root.querySelector('.breach-list')?.textContent;
    expect(result).toContain('Servicio de prueba');
    expect(result).toContain('example.com');
    expect(result).toContain('2024');
    expect(result).toContain('Resumen del incidente de prueba.');
    expect(result).toContain('Correos electrónicos');
  });

  it('distingue un escaneo sin coincidencias', async () => {
    const root = await renderScan([]);
    expect(root.textContent).toContain('Tu correo no aparece en las filtraciones indexadas');
    expect(root.querySelector('[role="alert"]')).toBeNull();
  });

  it('muestra un error sin declarar que el correo está libre de filtraciones', async () => {
    const root = await renderScan(new Error('Proveedor temporalmente indisponible'));
    expect(root.querySelector('[role="alert"]')?.textContent).toContain(
      'Proveedor temporalmente indisponible',
    );
    expect(root.textContent).not.toContain('Tu correo no aparece');
  });
});
