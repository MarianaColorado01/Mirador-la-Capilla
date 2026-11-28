import { existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import express, { type Express } from 'express';

const here = dirname(fileURLToPath(import.meta.url));

/**
 * Carpeta con la versión web de la app (`npm run build:web` → app/dist).
 * Se puede cambiar con la variable WEB_DIR. Si no existe, el servidor solo expone la API.
 */
export function resolveWebDir(): string | null {
  const dir = process.env.WEB_DIR ? resolve(process.env.WEB_DIR) : join(here, '..', '..', '..', 'app', 'dist');
  return existsSync(join(dir, 'index.html')) ? dir : null;
}

/** Archivos estáticos de la app web (JS, fuentes, imágenes). Va antes de la API: solo responde si el archivo existe. */
export function serveWebAssets(app: Express, webDir: string) {
  // Los paquetes de /_expo llevan un hash en el nombre: se pueden guardar en caché mucho tiempo.
  app.use('/_expo', express.static(join(webDir, '_expo'), { immutable: true, maxAge: '30d' }));
  app.use(express.static(webDir, { index: false, maxAge: '1h' }));
}

/**
 * Cualquier otra ruta que pida una página (GET con Accept: text/html) devuelve index.html y la
 * app la resuelve (Expo Router: /mesa/3, /facturas…). La API está en inglés y la app en español,
 * así que no se pisan. Va después de la API y antes del 404.
 */
export function serveWebApp(app: Express, webDir: string) {
  const index = join(webDir, 'index.html');
  app.use((req, res, next) => {
    if (req.method !== 'GET' || !req.accepts('html') || req.path.startsWith('/socket.io')) return next();
    res.setHeader('Cache-Control', 'no-cache');
    res.sendFile(index);
  });
}
