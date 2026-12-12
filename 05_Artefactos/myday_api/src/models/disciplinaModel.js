const db = require('../config/db');

// Cada disciplina vem com o número de projetos que a usam (para o administrador
// saber se a pode apagar).
async function listar() {
  const [rows] = await db.query(
    `select dis_id, dis_nome, dis_area,
            (select count(*) from projeto where prj_dis_id = dis_id) as projetos
       from disciplina
      order by dis_nome`,
  );
  return rows;
}

async function obter(id) {
  const [rows] = await db.query(
    `select dis_id, dis_nome, dis_area,
            (select count(*) from projeto where prj_dis_id = dis_id) as projetos
       from disciplina
      where dis_id = ?`,
    [id],
  );
  return rows[0] ?? null;
}

async function existe(id) {
  const [rows] = await db.query('select dis_id from disciplina where dis_id = ?', [id]);
  return rows.length > 0;
}

async function nomeExiste(nome) {
  const [rows] = await db.query('select dis_id from disciplina where lower(dis_nome) = lower(?)', [nome]);
  return rows.length > 0;
}

async function criar(nome, area) {
  const [result] = await db.query('insert into disciplina (dis_nome, dis_area) values (?, ?)', [nome, area]);
  return obter(result.insertId);
}

// Quantas vezes a disciplina é usada: em projetos e nas disciplinas dos estudantes.
async function vezesUsada(id) {
  const [rows] = await db.query(
    `select (select count(*) from projeto where prj_dis_id = ?)
          + (select count(*) from utilizador_disciplina where udi_dis_id = ?) as total`,
    [id, id],
  );
  return Number(rows[0].total);
}

async function apagar(id) {
  await db.query('delete from disciplina where dis_id = ?', [id]);
}

module.exports = { listar, obter, existe, nomeExiste, criar, vezesUsada, apagar };
