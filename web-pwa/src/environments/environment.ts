import { AppEnvironment } from './environment.model';

export type { AppEnvironment, FirebaseConfig } from './environment.model';

/**
 * Configuración de entorno para producción (Firebase Authentication + Cloud Firestore).
 */
export const environment: AppEnvironment = {
  production: true,
  firebase: {
    apiKey: 'AIzaSyAJUzCRGFc50bAMa5dUN58lHFcL8rNC2hc',
    authDomain: 'h-awp-5e38c.firebaseapp.com',
    projectId: 'h-awp-5e38c',
    storageBucket: 'h-awp-5e38c.firebasestorage.app',
    messagingSenderId: '223176304972',
    appId: '1:223176304972:web:f507c8167403bb823047e9',
  },
};
