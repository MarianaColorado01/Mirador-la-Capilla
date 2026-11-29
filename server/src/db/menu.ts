import type { DB } from './index';

/**
 * Menú real de La Capilla (documento «MENÚ LA CAPILLA.pdf», noviembre de 2026).
 *
 * - `preparado`: se hace en la barra (cócteles, shots, jarras…). No se cuenta por unidades: entra
 *   con un inventario inicial de 999 para que siempre se pueda vender.
 * - Lo que no es preparado (cervezas, gaseosas, agua…) entra con 0: el dueño carga el conteo real
 *   en Inventario o al registrar la primera compra.
 * - El costo es provisional, el 40 % del precio, porque el menú no lo trae. Se corrige en Productos
 *   o solo, con la primera compra de cada producto.
 */
export const MENU: { categoria: string; productos: [nombre: string, precio: number, preparado: boolean][] }[] = [
  {
    categoria: 'Cócteles',
    productos: [
      ['Coronita Sunrise', 26000, true],
      ['Sunrise', 22000, true],
      ['Coronita Ocean Blue', 26000, true],
      ['Ocean Blue', 22000, true],
      ['Margarita Tradicional', 26000, true],
      ['Margarita Sunrise', 28000, true],
      ['Margarita Blue', 25000, true],
      ['Mula Azul', 20000, true],
    ],
  },
  {
    categoria: 'Vinos',
    productos: [
      ['Copa de sangría', 18000, true],
      ['Copa de vino', 15000, true],
      ['Tinto de verano', 15000, true],
    ],
  },
  {
    categoria: 'Cervezas',
    productos: [
      ['Corona', 10000, false],
      ['Poker', 7000, false],
      ['Águila', 7000, false],
      ['Club', 8000, false],
      ['Corona de colores', 18000, true],
    ],
  },
  {
    categoria: 'Bebidas',
    productos: [
      ['Soda especial', 13000, true],
      ['Soda la capilla', 15000, true],
      ['Tamarindo especial', 13000, true],
      ['Tamarindo clásica', 8000, true],
      ['Tamarindo frutal', 13000, true],
      ['Gatorade', 5000, false],
      ['Hatsu', 10000, false],
      ['Agua', 4000, false],
      ['Agua con gas', 5000, false],
      ['Hit', 5000, false],
      ['Gaseosas', 5000, false],
      ['Bretaña', 5000, false],
      ['Pony malta', 4000, false],
    ],
  },
  {
    categoria: 'Shots',
    productos: [
      ['Shot aguardiente Amarillo', 8000, true],
      ['Shot de ron', 12000, true],
      ['Shot de tequila', 15000, true],
      ['Shot de whisky', 25000, true],
    ],
  },
  {
    categoria: 'Refajos',
    productos: [
      ['Refajo doble', 18000, true],
      ['Refajo sencillo', 12000, true],
    ],
  },
  {
    categoria: 'Jarras',
    productos: [
      ['Jarrón cervecero', 20000, true],
      ['Jarra de refajo', 30000, true],
      ['Jarra tamarindo', 25000, true],
    ],
  },
];

export const STOCK_PREPARADO = 999;
export const COSTO_PROVISIONAL = 0.4;

/**
 * Carga el menú en una base sin productos. Devuelve cuántos productos cargó, o 0 si ya había
 * productos (no mezcla ni duplica). El inventario inicial queda como movimiento de entrada (RN-02).
 */
export function loadMenu(db: DB): number {
  const { n } = db.prepare('SELECT COUNT(*) AS n FROM products').get() as { n: number };
  if (n > 0) return 0;
  const owner = db.prepare("SELECT id FROM users WHERE role = 'dueno' ORDER BY id LIMIT 1").get() as { id: number } | undefined;
  if (!owner) throw new Error('Primero crea el perfil del dueño (npm run db:limpia).');

  const findCat = db.prepare('SELECT id FROM categories WHERE name = ?');
  const addCat = db.prepare('INSERT INTO categories(name) VALUES(?)');
  const addProduct = db.prepare('INSERT INTO products(name, category_id, price, cost, stock, min_stock) VALUES(?, ?, ?, ?, ?, 0)');
  const move = db.prepare("INSERT INTO stock_movements(product_id, type, qty, reason, reference, user_id) VALUES(?, 'entrada', ?, 'Inventario inicial', 'menú', ?)");

  let count = 0;
  db.transaction(() => {
    for (const { categoria, productos } of MENU) {
      const existing = findCat.get(categoria) as { id: number } | undefined;
      const catId = existing ? existing.id : addCat.run(categoria).lastInsertRowid;
      for (const [nombre, precio, preparado] of productos) {
        const stock = preparado ? STOCK_PREPARADO : 0;
        const cost = Math.max(1, Math.round((precio * COSTO_PROVISIONAL) / 100) * 100);
        const id = addProduct.run(nombre, catId, precio, cost, stock).lastInsertRowid;
        if (stock > 0) move.run(id, stock, owner.id);
        count++;
      }
    }
  })();
  return count;
}
