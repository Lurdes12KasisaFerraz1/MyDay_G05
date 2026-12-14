const db = require('../config/db');

// Mensagens privadas em que o utilizador é remetente ou destinatário, com os
// dados da outra pessoa ("contacto"). As mensagens de grupo não têm
// destinatário, por isso não entram aqui.
async function doUtilizador(id) {
  const [rows] = await db.query(
    `select msg_id, msg_remetente_uti_id, msg_destinatario_uti_id, msg_texto, msg_dt_envio, msg_dt_leitura,
            uti_id, uti_name, uti_foto, uti_curso, uti_instituicao
       from mensagem, utilizador
      where (msg_remetente_uti_id = ? and msg_destinatario_uti_id = uti_id)
         or (msg_destinatario_uti_id = ? and msg_remetente_uti_id = uti_id)
      order by msg_dt_envio`,
    [id, id],
  );
  return rows;
}

async function enviar(remetenteId, destinatarioId, texto) {
  await db.query(
    `insert into mensagem (msg_remetente_uti_id, msg_destinatario_uti_id, msg_texto, msg_dt_leitura, msg_dt_envio)
     values (?, ?, ?, null, now())`,
    [remetenteId, destinatarioId, texto],
  );
}

async function marcarLidas(destinatarioId, remetenteId) {
  await db.query(
    `update mensagem set msg_dt_leitura = now()
      where msg_destinatario_uti_id = ? and msg_remetente_uti_id = ? and msg_dt_leitura is null`,
    [destinatarioId, remetenteId],
  );
}

// Uma mensagem privada (as de grupo têm a sua rota em /grupos).
async function obter(id) {
  const [rows] = await db.query(
    'select msg_id, msg_remetente_uti_id from mensagem where msg_id = ? and msg_gru_id is null',
    [id],
  );
  return rows[0] ?? null;
}

async function apagar(id) {
  await db.query('delete from mensagem where msg_id = ?', [id]);
}

module.exports = { doUtilizador, enviar, marcarLidas, obter, apagar };
