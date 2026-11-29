import { describe, expect, it } from 'vitest';
import { openDb } from './db/index';
import { MENU, STOCK_PREPARADO, loadMenu } from './db/menu';
import { seed, seedOwnerOnly } from './db/seed';

type Row = { name: string; category: string; price: number; cost: number; stock: number };
const rows = (db: ReturnType<typeof openDb>) =>
  db.prepare('SELECT p.name, c.name AS category, p.price, p.cost, p.stock FROM products p JOIN categories c ON c.id = p.category_id').all() as Row[];

describe('menú real de La Capilla', () => {
  it('carga todas las categorías y productos con su precio, costo provisional e inventario inicial', () => {
    const db = openDb(':memory:');
    seedOwnerOnly(db, 'Dueño', '1234');
    const total = MENU.reduce((n, c) => n + c.productos.length, 0);
    expect(loadMenu(db)).toBe(total);
    expect(total).toBe(38);

    const all = rows(db);
    expect(all).toHaveLength(38);
    expect(new Set(all.map((r) => r.category))).toEqual(new Set(['Cócteles', 'Vinos', 'Cervezas', 'Bebidas', 'Shots', 'Refajos', 'Jarras']));

    const byName = Object.fromEntries(all.map((r) => [r.name, r]));
    expect(byName['Margarita Sunrise']).toMatchObject({ category: 'Cócteles', price: 28000, cost: 11200, stock: STOCK_PREPARADO });
    expect(byName['Corona']).toMatchObject({ category: 'Cervezas', price: 10000, cost: 4000, stock: 0 });
    expect(byName['Jarra de refajo']).toMatchObject({ category: 'Jarras', price: 30000, stock: STOCK_PREPARADO });
    for (const r of all) {
      expect(r.cost).toBeGreaterThan(0);
      expect(r.cost).toBeLessThan(r.price);
    }

    // El inventario inicial queda registrado como movimiento (RN-02), solo para los preparados.
    const moves = db.prepare("SELECT COUNT(*) AS n, SUM(qty) AS q FROM stock_movements WHERE reference = 'menú'").get() as { n: number; q: number };
    const preparados = MENU.flatMap((c) => c.productos).filter((p) => p[2]).length;
    expect(moves).toEqual({ n: preparados, q: preparados * STOCK_PREPARADO });
  });

  it('no duplica ni mezcla: en una base con productos no carga nada', () => {
    const db = openDb(':memory:');
    seed(db);
    expect(loadMenu(db)).toBe(0);
    expect(rows(db).some((r) => r.name === 'Coronita Sunrise')).toBe(false);
  });

  it('pide el perfil del dueño antes de cargar', () => {
    expect(() => loadMenu(openDb(':memory:'))).toThrow(/dueño/);
  });
});
