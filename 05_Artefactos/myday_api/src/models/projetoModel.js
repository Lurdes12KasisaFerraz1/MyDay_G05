const db = require('../config/db');

async function listar() {
  const [rows] = await db.query(
    `select prj_id, prj_name, prj_descricao, prj_visibilidade, prj_dt_criacao,
            uti_name as dono, dis_nome as disciplina
       from projeto, utilizador, disciplina
      where prj_uti_id = uti_id and prj_dis_id = dis_id
      order by prj_dt_criacao desc`,
  );
  return rows;
}

async function existe(id) {
  const [rows] = await db.query('select prj_id from projeto where prj_id = ?', [id]);
  return rows.length > 0;
}

module.exports = { listar, existe };
