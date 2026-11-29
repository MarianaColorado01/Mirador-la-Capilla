import * as Crypto from 'expo-crypto';

/**
 * UUID v4 para las claves de idempotencia de las rondas (RF-27).
 *
 * En el navegador, `crypto.randomUUID` (lo que usa expo-crypto en web) solo existe en conexión
 * segura: HTTPS o localhost. El iPhone y los demás equipos abren la versión web en
 * http://IP-del-PC:3000, donde no existe y agregar productos fallaba. `getRandomValues` sí está
 * disponible sin HTTPS, así que se arma el mismo UUID v4 con él.
 */
export function uuid(): string {
  try {
    return Crypto.randomUUID();
  } catch {
    const b = new Uint8Array(16);
    if (globalThis.crypto?.getRandomValues) globalThis.crypto.getRandomValues(b);
    else for (let i = 0; i < 16; i++) b[i] = Math.floor(Math.random() * 256);
    b[6] = (b[6] & 0x0f) | 0x40; // versión 4
    b[8] = (b[8] & 0x3f) | 0x80; // variante RFC 4122
    const h = Array.from(b, (x) => x.toString(16).padStart(2, '0')).join('');
    return `${h.slice(0, 8)}-${h.slice(8, 12)}-${h.slice(12, 16)}-${h.slice(16, 20)}-${h.slice(20)}`;
  }
}
