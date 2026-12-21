import { pool } from '../src/db.js';

try {
  const { rows } = await pool.query(
    `SELECT r.id, u.name AS driver, r.from_city, r.to_city, r.departure_time,
            r.price_inr, r.seats_total, r.seats_available, r.status, r.created_at
       FROM rides r JOIN users u ON u.id = r.driver_id
      ORDER BY r.created_at DESC
      LIMIT 5`,
  );
  const total = await pool.query('SELECT count(*)::int AS n FROM rides');
  console.log(`rides table rows: ${total.rows[0].n}`);
  console.table(rows);
} catch (err) {
  console.error('Query failed:', err.code ?? '', err.message);
  process.exitCode = 1;
} finally {
  await pool.end();
}
