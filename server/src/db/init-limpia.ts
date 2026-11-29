// npm run db:limpia -- --pin 4821 [--nombre "Dueño"]  (o MIRADOR_DUENO_PIN / MIRADOR_DUENO_NOMBRE)
// Crea la base de producción vacía, solo con el perfil del dueño. Nunca borra una base con datos:
// si ya hay usuarios, termina con error y no toca nada.
import { existsSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { DATA_DIR, openDb } from './index';
import { seedOwnerOnly } from './seed';

function arg(name: string): string | undefined {
  const i = process.argv.indexOf(`--${name}`);
  return i >= 0 ? process.argv[i + 1] : undefined;
}

// El instalador del local los pasa por variables de entorno para no dejar el PIN en la línea de comandos.
const pin = arg('pin') ?? process.env.MIRADOR_DUENO_PIN ?? '';
const name = arg('nombre') ?? process.env.MIRADOR_DUENO_NOMBRE ?? 'Dueño';
const file = join(DATA_DIR, 'mirador.db');
const existed = existsSync(file);

try {
  const db = openDb(file);
  const created = seedOwnerOnly(db, name, pin);
  db.close();
  if (!created) {
    console.error(`La base ${file} ya tiene usuarios: no se cambió nada.`);
    process.exit(2);
  }
  // Nueva llave de sesiones: los id de usuario vuelven a empezar en 1, y un token viejo (por ejemplo
  // del perfil 1 de la base anterior) no debe valer para el dueño nuevo. El servidor crea otra al arrancar.
  rmSync(join(DATA_DIR, '.jwt-secret'), { force: true });
  console.log(`${existed ? 'Base' : 'Base nueva'} lista en ${file}: perfil «${name}» (dueño) con el PIN indicado.`);
} catch (e) {
  console.error((e as Error).message);
  process.exit(1);
}
