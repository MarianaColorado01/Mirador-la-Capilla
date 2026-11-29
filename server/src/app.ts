import cors from 'cors';
import express from 'express';
import type { HealthResponse } from '@mirador/shared';
import { getSettings, type DB } from './db/index';
import { noopEmit, type Emit } from './lib/events';
import { errorHandler } from './lib/http';
import { BACKUP_DIR } from './lib/backups';
import { serveWebApp, serveWebAssets } from './lib/web';
import { accountRoutes } from './modules/accounts.routes';
import { backupRoutes } from './modules/backups.routes';
import { authRoutes } from './modules/auth.routes';
import { categoryRoutes } from './modules/categories.routes';
import { expenseRoutes } from './modules/expenses.routes';
import { inventoryRoutes } from './modules/inventory.routes';
import { invoiceRoutes } from './modules/invoices.routes';
import { productRoutes } from './modules/products.routes';
import { purchaseRoutes } from './modules/purchases.routes';
import { reportRoutes } from './modules/reports.routes';
import { roundRoutes } from './modules/rounds.routes';
import { settingsRoutes } from './modules/settings.routes';
import { supplierRoutes } from './modules/suppliers.routes';
import { tableRoutes } from './modules/tables.routes';
import { userRoutes } from './modules/users.routes';

export const VERSION = '0.2.0';

const ENDPOINTS = ['/health', '/auth/profiles', '/auth/login', '/settings', '/products', '/categories', '/tables', '/accounts', '/rounds', '/invoices', '/users', '/inventory', '/suppliers', '/purchases', '/expenses', '/reports/summary', '/reports/purchases-by-supplier', '/backups'];

/**
 * Crea la app Express. Recibe la base (en las pruebas, una en memoria), la
 * función que emite eventos de tiempo real (en las pruebas, una que no hace nada)
 * y la carpeta de copias (en las pruebas, una temporal).
 */
export function createApp(db: DB, emit: Emit = noopEmit, backupDir = BACKUP_DIR, webDir: string | null = null) {
  const app = express();
  app.use(cors());
  app.use(express.json());
  // Versión web (PC): sus archivos se sirven desde este mismo servidor y puerto.
  if (webDir) serveWebAssets(app, webDir);

  // Información del servidor. Sin versión web, abrir http://IP:3000 muestra esto.
  const info = (_req: express.Request, res: express.Response) => {
    res.json({ ok: true, business: getSettings(db).businessName, version: VERSION, web: !!webDir, endpoints: ENDPOINTS });
  };
  app.get('/info', info);
  if (!webDir) app.get('/', info);

  // La app lo usa en /setup para probar la conexión antes de guardarla (RF-01).
  app.get('/health', (_req, res) => {
    const body: HealthResponse = { ok: true, business: getSettings(db).businessName, version: VERSION, time: new Date().toISOString() };
    res.json(body);
  });

  app.use('/auth', authRoutes(db));
  app.use('/settings', settingsRoutes(db));
  app.use('/users', userRoutes(db));
  app.use('/products', productRoutes(db));
  app.use('/categories', categoryRoutes(db));
  app.use('/tables', tableRoutes(db));
  app.use('/accounts', accountRoutes(db, emit));
  app.use('/rounds', roundRoutes(db, emit));
  app.use('/invoices', invoiceRoutes(db));
  app.use('/inventory', inventoryRoutes(db, emit));
  app.use('/suppliers', supplierRoutes(db));
  app.use('/purchases', purchaseRoutes(db));
  app.use('/expenses', expenseRoutes(db));
  app.use('/reports', reportRoutes(db));
  app.use('/backups', backupRoutes(db, emit, backupDir));

  // Con versión web, cualquier página que no sea de la API la resuelve la app (Expo Router).
  if (webDir) serveWebApp(app, webDir);
  app.use((_req, res) => res.status(404).json({ error: 'Ruta no encontrada' }));
  app.use(errorHandler);
  return app;
}
