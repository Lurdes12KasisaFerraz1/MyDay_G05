const db = require('../config/db');

// Pessoas da app (sem os administradores), com os contadores do perfil e se
// "quem" as segue.
async function listar(quemId) {
  const [rows] = await db.query(
    `select uti_id, uti_name, uti_foto, uti_curso, uti_instituicao,
            (select count(*) from nota, projeto where nta_prj_id = prj_id and prj_uti_id = uti_id) as registos,
            (select count(*) from seguidor where seg_seguido_id = uti_id) as seguidores,
            (select count(*) from seguidor where seg_seguidor_id = uti_id) as a_seguir,
            exists (select 1 from seguidor where seg_seguidor_id = ? and seg_seguido_id = uti_id) as sigo
       from utilizador
      where uti_id not in (select adm_uti_id from admin)
      order by uti_name`,
    [quemId],
  );
  return rows;
}

async function perfil(id, quemId) {
  const [rows] = await db.query(
    `select uti_id, uti_name, uti_foto, uti_curso, uti_instituicao,
            (select count(*) from nota, projeto where nta_prj_id = prj_id and prj_uti_id = uti_id) as registos,
            (select count(*) from seguidor where seg_seguido_id = uti_id) as seguidores,
            (select count(*) from seguidor where seg_seguidor_id = uti_id) as a_seguir,
            exists (select 1 from seguidor where seg_seguidor_id = ? and seg_seguido_id = uti_id) as sigo
       from utilizador
      where uti_id = ?`,
    [quemId, id],
  );
  return rows[0] ?? null;
}

async function seguir(quemId, id) {
  await db.query(
    `insert into seguidor (seg_seguidor_id, seg_seguido_id, seg_dt_inicio)
     select ?, ?, now() from dual
      where not exists (select 1 from seguidor where seg_seguidor_id = ? and seg_seguido_id = ?)`,
    [quemId, id, quemId, id],
  );
}

async function deixarDeSeguir(quemId, id) {
  await db.query('delete from seguidor where seg_seguidor_id = ? and seg_seguido_id = ?', [quemId, id]);
}

module.exports = { listar, perfil, seguir, deixarDeSeguir };
