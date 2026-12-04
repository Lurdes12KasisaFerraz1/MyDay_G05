const db = require('../config/db');

async function listar() {
  const [rows] = await db.query('select dis_id, dis_nome, dis_area from disciplina order by dis_nome');
  return rows;
}

async function existe(id) {
  const [rows] = await db.query('select dis_id from disciplina where dis_id = ?', [id]);
  return rows.length > 0;
}

module.exports = { listar, existe };
