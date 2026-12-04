const db = require('../config/db');

async function existe(id) {
  const [rows] = await db.query('select uti_id from utilizador where uti_id = ?', [id]);
  return rows.length > 0;
}

module.exports = { existe };
