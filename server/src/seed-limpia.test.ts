import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from './app';
import { openDb } from './db/index';
import { seed, seedOwnerOnly } from './db/seed';

const count = (db: ReturnType<typeof openDb>, table: string) =>
  (db.prepare(`SELECT COUNT(*) AS n FROM ${table}`).get() as { n: number }).n;

describe('base limpia para la entrega', () => {
  it('crea solo el dueño, sin productos, mesas ni proveedores, y puede entrar con su PIN', async () => {
    const db = openDb(':memory:');
    expect(seedOwnerOnly(db, 'Dueño', '4821')).toBe(true);
    expect(count(db, 'users')).toBe(1);
    for (const t of ['products', 'tables', 'suppliers', 'categories', 'accounts', 'invoices']) expect(count(db, t)).toBe(0);
    // Con un usuario ya creado, los datos de ejemplo no se cargan al arrancar el servidor.
    expect(seed(db)).toBe(false);

    const app = createApp(db);
    const profiles = await request(app).get('/auth/profiles').expect(200);
    const owner = profiles.body[0];
    expect(owner.role).toBe('dueno');
    await request(app).post('/auth/login').send({ userId: owner.id, pin: '1234' }).expect(401);
    await request(app).post('/auth/login').send({ userId: owner.id, pin: '4821' }).expect(200);
  });

  it('no toca una base que ya tiene usuarios y valida el PIN', () => {
    const db = openDb(':memory:');
    seed(db);
    expect(seedOwnerOnly(db, 'Dueño', '4821')).toBe(false);
    expect(() => seedOwnerOnly(openDb(':memory:'), 'Dueño', '12a4')).toThrow();
  });
});
