const db = require('../config/db');
const { idDe, podeVerNota } = require('../utils/visibilidade');

// Pessoas da app (sem os administradores), com os contadores do perfil, se
// "quem" as segue (sigo) e se elas seguem "quem" (segue_me).
// Os registos contados são só os que "quem" pode ver: no próprio perfil
// contam todos; no de outra pessoa, os públicos e os "só amigos" de quem segue.
async function listar(quem) {
  const quemId = idDe(quem);
  const [rows] = await db.query(
    `select uti_id, uti_name, uti_foto, uti_curso, uti_instituicao,
            (select count(*) from nota, projeto where nta_prj_id = prj_id and prj_uti_id = uti_id and ${podeVerNota(quem)}) as registos,
            (select count(*) from seguidor where seg_seguido_uti_id = uti_id) as seguidores,
            (select count(*) from seguidor where seg_seguidor_uti_id = uti_id) as a_seguir,
            exists (select 1 from seguidor where seg_seguidor_uti_id = ? and seg_seguido_uti_id = uti_id) as sigo,
            exists (select 1 from seguidor where seg_seguidor_uti_id = uti_id and seg_seguido_uti_id = ?) as segue_me
       from utilizador
      where uti_id not in (select adm_uti_id from admin)
      order by uti_name`,
    [quemId, quemId],
  );
  return rows;
}

async function perfil(id, quem) {
  const quemId = idDe(quem);
  const [rows] = await db.query(
    `select uti_id, uti_name, uti_foto, uti_curso, uti_instituicao,
            (select count(*) from nota, projeto where nta_prj_id = prj_id and prj_uti_id = uti_id and ${podeVerNota(quem)}) as registos,
            (select count(*) from seguidor where seg_seguido_uti_id = uti_id) as seguidores,
            (select count(*) from seguidor where seg_seguidor_uti_id = uti_id) as a_seguir,
            exists (select 1 from seguidor where seg_seguidor_uti_id = ? and seg_seguido_uti_id = uti_id) as sigo,
            exists (select 1 from seguidor where seg_seguidor_uti_id = uti_id and seg_seguido_uti_id = ?) as segue_me
       from utilizador
      where uti_id = ?`,
    [quemId, quemId, id],
  );
  return rows[0] ?? null;
}

async function seguir(quemId, id) {
  await db.query(
    `insert into seguidor (seg_seguidor_uti_id, seg_seguido_uti_id, seg_dt_inicio)
     select ?, ?, now() from dual
      where not exists (select 1 from seguidor where seg_seguidor_uti_id = ? and seg_seguido_uti_id = ?)`,
    [quemId, id, quemId, id],
  );
}

async function deixarDeSeguir(quemId, id) {
  await db.query('delete from seguidor where seg_seguidor_uti_id = ? and seg_seguido_uti_id = ?', [quemId, id]);
}

module.exports = { listar, perfil, seguir, deixarDeSeguir };
