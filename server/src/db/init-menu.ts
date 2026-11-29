// npm run db:menu — carga el menú real de La Capilla (src/db/menu.ts) en la base del local.
// Solo funciona en una base sin productos: nunca duplica ni mezcla con productos existentes.
import { join } from 'node:path';
import { DATA_DIR, openDb } from './index';
import { loadMenu } from './menu';

const file = join(DATA_DIR, 'mirador.db');
try {
  const db = openDb(file);
  const n = loadMenu(db);
  db.close();
  if (n === 0) {
    console.error('La base ya tiene productos: no se cargó el menú.');
    process.exit(2);
  }
  console.log(`Menú cargado: ${n} productos en ${file}.`);
} catch (e) {
  console.error((e as Error).message);
  process.exit(1);
}
