const db = require('../config/db');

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

module.exports = {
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
