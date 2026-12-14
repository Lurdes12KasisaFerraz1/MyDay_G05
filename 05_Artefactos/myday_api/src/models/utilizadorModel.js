const fs = require('fs');
const path = require('path');
const db = require('../config/db');
const { RAIZ } = require('../utils/pessoas');

// "admin" é 1 quando o utilizador está na tabela admin.
const CAMPOS = `
  uti_id, uti_name, uti_nome_utilizador, uti_email, uti_password, uti_foto,
  uti_tentativas, uti_instituicao, uti_curso, uti_dt_criacao,
  (select count(*) from admin where adm_uti_id = uti_id) as admin`;

async function existe(id) {
  const [rows] = await db.query('select uti_id from utilizador where uti_id = ?', [id]);
  return rows.length > 0;
}

async function obter(id) {
  const [rows] = await db.query(`select ${CAMPOS} from utilizador where uti_id = ?`, [id]);
  return rows[0] ?? null;
}

async function listar() {
  const [rows] = await db.query(`select ${CAMPOS} from utilizador order by uti_name`);
  return rows;
}

async function porEmail(email) {
  const [rows] = await db.query(`select ${CAMPOS} from utilizador where lower(uti_email) = lower(?)`, [email]);
  return rows[0] ?? null;
}

async function nomeUtilizadorExiste(nome) {
  const [rows] = await db.query('select uti_id from utilizador where uti_nome_utilizador = ?', [nome]);
  return rows.length > 0;
}

// Soma uma tentativa falhada e devolve o novo total.
async function registarFalha(id) {
  await db.query('update utilizador set uti_tentativas = uti_tentativas + 1 where uti_id = ?', [id]);
  const [rows] = await db.query('select uti_tentativas from utilizador where uti_id = ?', [id]);
  return rows[0].uti_tentativas;
}

async function limparTentativas(id) {
  await db.query('update utilizador set uti_tentativas = 0 where uti_id = ?', [id]);
}

async function bloquear(id, tentativas) {
  await db.query('update utilizador set uti_tentativas = ? where uti_id = ?', [tentativas, id]);
}

// caminho é null para tirar a foto (a app mostra as iniciais).
async function mudarFoto(id, caminho) {
  await db.query('update utilizador set uti_foto = ? where uti_id = ?', [caminho, id]);
}

async function atualizarPerfil(id, perfil) {
  await db.query(
    'update utilizador set uti_name = ?, uti_curso = ?, uti_instituicao = ? where uti_id = ?',
    [perfil.nome, perfil.curso, perfil.instituicao, id],
  );
}

async function mudarPassword(id, hash) {
  await db.query('update utilizador set uti_password = ? where uti_id = ?', [hash, id]);
}

async function criar(u) {
  const [result] = await db.query(
    `insert into utilizador (uti_name, uti_nome_utilizador, uti_email, uti_password, uti_foto,
                             uti_tentativas, uti_instituicao, uti_curso, uti_dt_criacao)
     values (?, ?, ?, ?, null, 0, ?, ?, now())`,
    [u.nome, u.nomeUtilizador, u.email, u.hash, u.instituicao, u.curso],
  );
  return obter(result.insertId);
}

// Apaga a conta e tudo o que depende dela. As chaves estrangeiras são
// ON DELETE NO ACTION, por isso apaga-se primeiro o que aponta para a conta,
// numa transação: ou sai tudo, ou não sai nada.
async function apagar(id) {
  const [projetos] = await db.query('select prj_id from projeto where prj_uti_id = ?', [id]);
  const [notas] = await db.query(
    'select nta_id from nota, projeto where nta_prj_id = prj_id and prj_uti_id = ?',
    [id],
  );
  const ligacao = await db.getConnection();
  const passos = [
    // 1. O que está dentro dos projetos do utilizador.
    ['delete from nota_tag where ntg_nta_id in (select nta_id from nota, projeto where nta_prj_id = prj_id and prj_uti_id = ?)', 1],
    ['delete from favorito where fav_nta_id in (select nta_id from nota, projeto where nta_prj_id = prj_id and prj_uti_id = ?)', 1],
    ['delete from comentario where com_nta_id in (select nta_id from nota, projeto where nta_prj_id = prj_id and prj_uti_id = ?)', 1],
    // 2. Comentários feitos através de partilhas que vão desaparecer.
    ['delete from comentario where com_par_id in (select par_id from utilizador_partilha, projeto where par_prj_id = prj_id and prj_uti_id = ?)', 1],
    ['delete from comentario where com_par_id in (select par_id from utilizador_partilha where par_uti_id = ?)', 1],
    // 3. Os projetos e o que lhes pertence (os ficheiros antes das notas,
    // porque fic_nta_id aponta para a nota).
    ['delete from ficheiro where fic_prj_id in (select prj_id from projeto where prj_uti_id = ?)', 1],
    ['delete from nota where nta_prj_id in (select prj_id from projeto where prj_uti_id = ?)', 1],
    ['delete from utilizador_partilha where par_uti_id = ? or par_prj_id in (select prj_id from projeto where prj_uti_id = ?)', 2],
    ['delete from projeto where prj_uti_id = ?', 1],
    // 4. Relações com outras pessoas.
    ['delete from favorito where fav_uti_id = ?', 1],
    ['delete from seguidor where seg_seguidor_uti_id = ? or seg_seguido_uti_id = ?', 2],
    ['delete from mensagem where msg_remetente_uti_id = ? or msg_destinatario_uti_id = ?', 2],
    ['delete from utilizador_desafio where ude_uti_id = ?', 1],
    ['delete from utilizador_disciplina where udi_uti_id = ?', 1],
    // 5. Grupos: as mensagens, os lembretes e os membros dos grupos que criou, depois os grupos.
    ['delete from mensagem where msg_gru_id in (select gru_id from grupo where gru_uti_id = ?)', 1],
    ['delete from lembrete where lem_uti_id = ? or lem_gru_id in (select gru_id from grupo where gru_uti_id = ?)', 2],
    ['delete from utilizador_grupo where ugr_uti_id = ? or ugr_gru_id in (select gru_id from grupo where gru_uti_id = ?)', 2],
    ['delete from grupo where gru_uti_id = ?', 1],
    // 6. Por fim, a conta.
    ['delete from utilizador where uti_id = ?', 1],
  ];
  try {
    await ligacao.beginTransaction();
    for (const [sql, vezes] of passos) {
      await ligacao.query(sql, Array(vezes).fill(id));
    }
    await ligacao.commit();
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
  // Os ficheiros enviados (notas, capas e foto de perfil) também saem do disco.
  for (const nota of notas) {
    fs.rmSync(path.join(RAIZ, 'uploads', 'notas', String(nota.nta_id)), { recursive: true, force: true });
  }
  for (const projeto of projetos) {
    fs.rmSync(path.join(RAIZ, 'uploads', 'capas', String(projeto.prj_id)), { recursive: true, force: true });
  }
  fs.rmSync(path.join(RAIZ, 'uploads', 'perfis', String(id)), { recursive: true, force: true });
}

module.exports = {
  atualizarPerfil,
  mudarFoto,
  apagar,
  existe,
  obter,
  listar,
  porEmail,
  nomeUtilizadorExiste,
  registarFalha,
  limparTentativas,
  bloquear,
  mudarPassword,
  criar,
};
