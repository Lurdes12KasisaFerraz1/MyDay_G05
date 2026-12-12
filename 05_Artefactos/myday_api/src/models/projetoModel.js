const db = require('../config/db');
const { podeVerProjeto } = require('../utils/visibilidade');

// A disciplina vem de uma subconsulta porque prj_dis_id pode ser nulo:
// assim os projetos sem disciplina também aparecem.
// A capa é o ficheiro mais recente do projeto com fic_tipo = 'capa'.
const CAMPOS = `
  prj_id, prj_name, prj_descricao, prj_visibilidade, prj_dt_criacao, prj_dis_id, prj_uti_id,
  uti_name as dono,
  (select dis_nome from disciplina where dis_id = prj_dis_id) as disciplina,
  (select fic_caminho from ficheiro where fic_prj_id = prj_id and fic_tipo = 'capa'
    order by fic_id desc limit 1) as capa`;

// Projetos que "quem" pode ver (os seus, os públicos, os "só amigos" de quem
// segue e os partilhados com ele).
async function listar(quem) {
  const [rows] = await db.query(
    `select ${CAMPOS}
       from projeto, utilizador
      where prj_uti_id = uti_id and ${podeVerProjeto(quem)}
      order by prj_dt_criacao desc`,
  );
  return rows;
}

async function obter(id) {
  const [rows] = await db.query(
    `select ${CAMPOS}
       from projeto, utilizador
      where prj_uti_id = uti_id and prj_id = ?`,
    [id],
  );
  return rows[0] ?? null;
}

async function existe(id) {
  const [rows] = await db.query('select prj_id from projeto where prj_id = ?', [id]);
  return rows.length > 0;
}

async function nomeExiste(nome) {
  const [rows] = await db.query('select prj_id from projeto where lower(prj_name) = lower(?)', [nome]);
  return rows.length > 0;
}

async function criar(projeto) {
  const [result] = await db.query(
    `insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
     values (?, ?, ?, ?, ?, now())`,
    [projeto.nome, projeto.donoId, projeto.disciplinaId, projeto.descricao, projeto.visibilidade],
  );
  if (projeto.capa) {
    await guardarCapa(result.insertId, projeto.capa);
  }
  return obter(result.insertId);
}

// A capa fica na tabela ficheiro, com fic_tipo = 'capa'. Pode ser uma imagem
// da app (tamanho 0) ou uma foto enviada (uploads/capas/...). Mudar a capa é
// juntar uma linha nova: conta sempre a mais recente.
async function guardarCapa(projetoId, caminho, tamanho = 0) {
  await db.query(
    `insert into ficheiro (fic_prj_id, fic_tipo, fic_caminho, fic_tamanho, fic_dt_envio)
     values (?, 'capa', ?, ?, now())`,
    [projetoId, caminho, tamanho],
  );
}

module.exports = { listar, obter, existe, nomeExiste, criar, guardarCapa };
