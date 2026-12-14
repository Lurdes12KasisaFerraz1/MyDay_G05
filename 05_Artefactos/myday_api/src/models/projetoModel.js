const fs = require('fs');
const path = require('path');
const db = require('../config/db');
const { RAIZ } = require('../utils/pessoas');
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

// Um projeto, só se "quem" o puder ver.
async function obterVisivel(id, quem) {
  const [rows] = await db.query(
    `select ${CAMPOS}
       from projeto, utilizador
      where prj_uti_id = uti_id and prj_id = ? and ${podeVerProjeto(quem)}`,
    [id],
  );
  return rows[0] ?? null;
}

async function existe(id) {
  const [rows] = await db.query('select prj_id from projeto where prj_id = ?', [id]);
  return rows.length > 0;
}

// Ao editar, o próprio projeto não conta (exceptoId).
async function nomeExiste(nome, exceptoId = 0) {
  const [rows] = await db.query(
    'select prj_id from projeto where lower(prj_name) = lower(?) and prj_id <> ?',
    [nome, exceptoId],
  );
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

async function atualizar(id, projeto) {
  await db.query(
    `update projeto
        set prj_name = ?, prj_dis_id = ?, prj_descricao = ?, prj_visibilidade = ?
      where prj_id = ?`,
    [projeto.nome, projeto.disciplinaId, projeto.descricao, projeto.visibilidade, id],
  );
  return obter(id);
}

// Apaga o projeto e tudo o que lhe pertence. As chaves estrangeiras são
// ON DELETE NO ACTION, por isso apaga-se primeiro o que aponta para o projeto,
// numa transação: ou sai tudo, ou não sai nada.
async function apagar(id) {
  const [notas] = await db.query('select nta_id from nota where nta_prj_id = ?', [id]);
  const ligacao = await db.getConnection();
  const passos = [
    'delete from nota_tag where ntg_nta_id in (select nta_id from nota where nta_prj_id = ?)',
    'delete from favorito where fav_nta_id in (select nta_id from nota where nta_prj_id = ?)',
    'delete from comentario where com_nta_id in (select nta_id from nota where nta_prj_id = ?)',
    'delete from comentario where com_par_id in (select par_id from utilizador_partilha where par_prj_id = ?)',
    'delete from ficheiro where fic_prj_id = ?',
    'delete from nota where nta_prj_id = ?',
    'delete from utilizador_partilha where par_prj_id = ?',
    'delete from projeto where prj_id = ?',
  ];
  try {
    await ligacao.beginTransaction();
    for (const sql of passos) {
      await ligacao.query(sql, [id]);
    }
    await ligacao.commit();
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
  // Os ficheiros enviados (fotos das notas e capa) também saem do disco.
  for (const nota of notas) {
    fs.rmSync(path.join(RAIZ, 'uploads', 'notas', String(nota.nta_id)), { recursive: true, force: true });
  }
  fs.rmSync(path.join(RAIZ, 'uploads', 'capas', String(id)), { recursive: true, force: true });
}

module.exports = { listar, obter, obterVisivel, existe, nomeExiste, criar, atualizar, apagar, guardarCapa };
