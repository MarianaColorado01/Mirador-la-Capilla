/* Versión web (PC): el servidor sirve la app y la API en el mismo puerto sin que se pisen. */
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from './app';
import { openDb } from './db/index';
import { seed } from './db/seed';

let dir: string;
let app: ReturnType<typeof createApp>;

beforeAll(() => {
  dir = mkdtempSync(join(tmpdir(), 'mirador-web-'));
  writeFileSync(join(dir, 'index.html'), '<!doctype html><title>Mirador</title><div id="root"></div>');
  mkdirSync(join(dir, '_expo', 'static', 'js'), { recursive: true });
  writeFileSync(join(dir, '_expo', 'static', 'js', 'entry-abc.js'), 'console.log(1)');
  const db = openDb(':memory:');
  seed(db);
  app = createApp(db, undefined, join(dir, 'copias'), dir);
});
afterAll(() => rmSync(dir, { recursive: true, force: true }));

describe('versión web', () => {
  it('la raíz abre la app', async () => {
    const r = await request(app).get('/').set('Accept', 'text/html');
    expect(r.status).toBe(200);
    expect(r.text).toContain('<div id="root">');
  });

  it('las rutas de la app (Expo Router) también devuelven la app', async () => {
    for (const path of ['/login', '/mesa/3', '/facturas', '/proveedor/2']) {
      const r = await request(app).get(path).set('Accept', 'text/html');
      expect(r.status, path).toBe(200);
      expect(r.headers['content-type']).toMatch(/html/);
    }
  });

  it('sirve los paquetes de JavaScript con caché larga', async () => {
    const r = await request(app).get('/_expo/static/js/entry-abc.js');
    expect(r.status).toBe(200);
    expect(r.headers['cache-control']).toMatch(/immutable/);
  });

  it('la API sigue respondiendo JSON en sus rutas', async () => {
    expect((await request(app).get('/health')).body.ok).toBe(true);
    expect((await request(app).get('/info')).body.web).toBe(true);
    const r = await request(app).get('/products').set('Accept', 'text/html');
    expect(r.status).toBe(401);
    expect(r.headers['content-type']).toMatch(/json/);
  });

  it('una ruta inexistente pedida como JSON da 404', async () => {
    const r = await request(app).get('/no-existe').set('Accept', 'application/json');
    expect(r.status).toBe(404);
  });
});

it('sin versión web, la raíz muestra la información del servidor', async () => {
  const db = openDb(':memory:');
  seed(db);
  const r = await request(createApp(db, undefined, join(tmpdir(), 'x'))).get('/');
  expect(r.body).toMatchObject({ ok: true, web: false });
});
