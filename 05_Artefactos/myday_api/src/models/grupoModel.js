const db = require('../config/db');

// Grupos com o número de projetos partilhados entre membros: projetos de um
// membro que foram partilhados (tabela utilizador_partilha) com outro membro do grupo.
async function listar() {
  const [rows] = await db.query(
    `select gru_id, gru_nome, gru_descricao, gru_dt_criacao, gru_uti_id,
            (select count(distinct prj_id)
               from projeto, utilizador_partilha, utilizador_grupo dono, utilizador_grupo outro
              where par_prj_id = prj_id
                and dono.ugr_gru_id = gru_id and dono.ugr_uti_id = prj_uti_id
                and outro.ugr_gru_id = gru_id and outro.ugr_uti_id = par_uti_id
                and par_uti_id <> prj_uti_id) as projetos_partilhados
       from grupo
      order by gru_dt_criacao desc`,
  );
  return rows;
}

async function membros() {
  const [rows] = await db.query(
    `select ugr_gru_id, ugr_papel, ugr_dt_entrada, uti_id, uti_name, uti_foto, uti_curso, uti_instituicao
       from utilizador_grupo, utilizador
      where ugr_uti_id = uti_id
      order by ugr_gru_id, ugr_papel = 'dono' desc, ugr_dt_entrada, ugr_id`,
  );
  return rows;
}

async function lembretes() {
  const [rows] = await db.query(
    `select lem_id, lem_gru_id, lem_titulo, lem_hora, lem_dias_semana, lem_ativo
       from lembrete
      where lem_gru_id is not null`,
  );
  return rows;
}

async function existe(id) {
  const [rows] = await db.query('select gru_id from grupo where gru_id = ?', [id]);
  return rows.length > 0;
}

async function papel(grupoId, utilizadorId) {
  const [rows] = await db.query(
    'select ugr_papel from utilizador_grupo where ugr_gru_id = ? and ugr_uti_id = ?',
    [grupoId, utilizadorId],
  );
  return rows[0]?.ugr_papel ?? null;
}

async function entrar(grupoId, utilizadorId) {
  await db.query(
    "insert into utilizador_grupo (ugr_uti_id, ugr_gru_id, ugr_papel, ugr_dt_entrada) values (?, ?, 'membro', now())",
    [utilizadorId, grupoId],
  );
}

// Cria o grupo e põe quem o criou como dono. Devolve o id do grupo novo.
async function criar(criadorId, nome, descricao) {
  const ligacao = await db.getConnection();
  try {
    await ligacao.beginTransaction();
    const [result] = await ligacao.query(
      'insert into grupo (gru_uti_id, gru_nome, gru_descricao, gru_dt_criacao) values (?, ?, ?, now())',
      [criadorId, nome, descricao],
    );
    await ligacao.query(
      "insert into utilizador_grupo (ugr_uti_id, ugr_gru_id, ugr_papel, ugr_dt_entrada) values (?, ?, 'dono', now())",
      [criadorId, result.insertId],
    );
    await ligacao.commit();
    return result.insertId;
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
}

async function sair(grupoId, utilizadorId) {
  await db.query('delete from utilizador_grupo where ugr_gru_id = ? and ugr_uti_id = ?', [grupoId, utilizadorId]);
}

async function ativarLembrete(grupoId, ativo) {
  await db.query('update lembrete set lem_ativo = ? where lem_gru_id = ?', [ativo, grupoId]);
}

// Mensagens da conversa do grupo (mensagem com msg_gru_id), com o autor.
async function mensagens(grupoId) {
  const [rows] = await db.query(
    `select msg_id, msg_texto, msg_dt_envio, uti_id, uti_name, uti_foto, uti_curso, uti_instituicao
       from mensagem, utilizador
      where msg_gru_id = ? and msg_remetente_uti_id = uti_id
      order by msg_dt_envio`,
    [grupoId],
  );
  return rows;
}

async function enviarMensagem(grupoId, remetenteId, texto) {
  await db.query(
    `insert into mensagem (msg_remetente_uti_id, msg_destinatario_uti_id, msg_gru_id, msg_texto, msg_dt_leitura, msg_dt_envio)
     values (?, null, ?, ?, null, now())`,
    [remetenteId, grupoId, texto],
  );
}

async function atualizar(grupoId, nome, descricao) {
  await db.query('update grupo set gru_nome = ?, gru_descricao = ? where gru_id = ?', [nome, descricao, grupoId]);
}

async function obter(grupoId) {
  const [rows] = await db.query('select gru_id, gru_nome, gru_descricao from grupo where gru_id = ?', [grupoId]);
  return rows[0] ?? null;
}

// Apaga o grupo com as mensagens, o lembrete e os membros. As chaves
// estrangeiras são ON DELETE NO ACTION, por isso vai tudo numa transação.
async function apagar(grupoId) {
  const ligacao = await db.getConnection();
  try {
    await ligacao.beginTransaction();
    await ligacao.query('delete from mensagem where msg_gru_id = ?', [grupoId]);
    await ligacao.query('delete from lembrete where lem_gru_id = ?', [grupoId]);
    await ligacao.query('delete from utilizador_grupo where ugr_gru_id = ?', [grupoId]);
    await ligacao.query('delete from grupo where gru_id = ?', [grupoId]);
    await ligacao.commit();
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
}

// Uma mensagem da conversa do grupo (para saber quem a escreveu).
async function mensagem(grupoId, mensagemId) {
  const [rows] = await db.query(
    'select msg_id, msg_remetente_uti_id from mensagem where msg_id = ? and msg_gru_id = ?',
    [mensagemId, grupoId],
  );
  return rows[0] ?? null;
}

async function apagarMensagem(mensagemId) {
  await db.query('delete from mensagem where msg_id = ?', [mensagemId]);
}

module.exports = {
  listar,
  obter,
  atualizar,
  apagar,
  mensagem,
  apagarMensagem,
  criar,
  membros,
  lembretes,
  existe,
  papel,
  entrar,
  sair,
  ativarLembrete,
  mensagens,
  enviarMensagem,
};
