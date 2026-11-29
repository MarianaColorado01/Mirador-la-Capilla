/* Ayudas para la versión web (PC). Solo se llaman cuando Platform.OS === 'web'. */

/**
 * Imprime el HTML desde un iframe oculto y lanza el diálogo de impresión; ahí se puede «Guardar
 * como PDF» (en iPhone: Compartir › Guardar en Archivos). Con un iframe no hay ventana emergente
 * que el navegador bloquee, y funciona también en la app agregada a la pantalla de inicio del iPhone.
 */
export function printHtml(html: string): boolean {
  const frame = document.createElement('iframe');
  frame.setAttribute('aria-hidden', 'true');
  frame.style.cssText = 'position:fixed;right:0;bottom:0;width:0;height:0;border:0;';
  document.body.appendChild(frame);
  const w = frame.contentWindow;
  if (!w) {
    frame.remove();
    return false;
  }
  w.document.open();
  w.document.write(html);
  w.document.close();
  // Se espera a que el navegador termine de pintar antes de imprimir; el iframe se quita después.
  setTimeout(() => {
    w.focus();
    w.print();
    setTimeout(() => frame.remove(), 60_000);
  }, 300);
  return true;
}

/** Descarga un archivo del servidor con el token de la sesión y lo guarda en Descargas. */
export async function downloadWithToken(url: string, token: string, filename: string): Promise<void> {
  const res = await fetch(url, { headers: { Authorization: `Bearer ${token}` } });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  const blob = await res.blob();
  const href = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = href;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(href), 1000);
}

/**
 * Si la app web la sirve el propio servidor del local (http://IP:3000), esa misma dirección es
 * la del servidor y no hay que configurarla. En desarrollo (Metro en :8081) se devuelve null.
 */
export function servedByServerOrigin(): string | null {
  if (typeof window === 'undefined' || !window.location?.origin?.startsWith('http')) return null;
  return window.location.port === '8081' ? null : window.location.origin;
}
