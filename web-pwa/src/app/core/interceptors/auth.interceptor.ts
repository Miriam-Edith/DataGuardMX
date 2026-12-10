import { HttpInterceptorFn } from '@angular/common/http';
import { catchError, throwError } from 'rxjs';

export const authInterceptor: HttpInterceptorFn = (req, next) => {
  const token = localStorage.getItem('dg_token');
  const cloned = req.clone({
    withCredentials: true,
    setHeaders: token ? { Authorization: `Bearer ${token}` } : {},
  });

  return next(cloned).pipe(
    catchError((err) => {
      if ((err.status === 401 || err.status === 403) && !req.url.includes('/auth/')) {
        localStorage.removeItem('dg_token');
        localStorage.removeItem('dg_user');
      }
      return throwError(() => err);
    }),
  );
};
