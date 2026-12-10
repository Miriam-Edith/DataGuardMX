import { inject } from '@angular/core';
import { CanActivateFn, Router, Routes } from '@angular/router';
import { map, take } from 'rxjs';
import { ApiService } from './core/services/api.service';
import { CIPipelineComponent } from './pages/ci-pipeline/ci-pipeline.component';
import { DashboardComponent } from './pages/dashboard/dashboard.component';
import { LoginComponent } from './pages/login/login.component';
import {
  AdminComponent,
  AlertasComponent,
  ChatbotComponent,
  ConsentimientosComponent,
  IncidentesComponent,
  ProfileComponent,
  SearchComponent,
} from './pages/modules/modules.components';
import { ShellComponent } from './pages/shell/shell.component';

const authGuard: CanActivateFn = () => {
  const api = inject(ApiService);
  const router = inject(Router);
  return api.authReady$().pipe(
    take(1),
    map((user) => (user ? true : router.createUrlTree(['/login']))),
  );
};

const publicOnlyGuard: CanActivateFn = () => {
  const api = inject(ApiService);
  const router = inject(Router);
  return api.authReady$().pipe(
    take(1),
    map((user) => (user ? router.createUrlTree(['/dashboard']) : true)),
  );
};

export const routes: Routes = [
  { path: 'login', component: LoginComponent, canActivate: [publicOnlyGuard] },
  {
    path: '',
    component: ShellComponent,
    canActivate: [authGuard],
    children: [
      { path: '', redirectTo: 'dashboard', pathMatch: 'full' },
      { path: 'dashboard', component: DashboardComponent },
      { path: 'alertas', component: AlertasComponent },
      { path: 'incidentes', component: IncidentesComponent },
      { path: 'consentimientos', component: ConsentimientosComponent },
      { path: 'chatbot', component: ChatbotComponent },
      { path: 'ci', component: CIPipelineComponent },
      { path: 'buscar', component: SearchComponent },
      { path: 'perfil', component: ProfileComponent },
      { path: 'admin', component: AdminComponent },
    ],
  },
  { path: '**', redirectTo: '' },
];
