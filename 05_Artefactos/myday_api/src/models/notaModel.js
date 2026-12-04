const db = require('../config/db');

// Campos devolvidos em todas as consultas de notas, com o projeto, a
// disciplina e as tags (separadas por vírgula).
const CAMPOS = `
  nta_id, nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude,
  nta_local, nta_visibilidade, nta_dt_nota,
  prj_name as projeto,
  (select dis_nome from disciplina where dis_id = prj_dis_id) as disciplina,
  (select group_concat(tag_nome order by tag_nome separator ',')
     from nota_tag, tag
    where ntg_tag_id = tag_id and ntg_nta_id = nta_id) as tags`;

async function listar(projetoId) {
  let sql = `select ${CAMPOS}
               from nota, projeto
              where nta_prj_id = prj_id`;
  const params = [];
  if (projetoId) {
    sql += ' and nta_prj_id = ?';
    params.push(projetoId);
  }
  sql += ' order by nta_dt_nota desc';

  const [rows] = await db.query(sql, params);
  return rows;
}

async function obter(id) {
  const [rows] = await db.query(
    `select ${CAMPOS}
       from nota, projeto
      where nta_prj_id = prj_id and nta_id = ?`,
    [id],
  );
  return rows[0] ?? null;
}

// O autor de um comentário é quem recebeu a partilha (UP → Comentário).
async function comentarios(notaId) {
  const [rows] = await db.query(
    `select com_id, com_texto, com_dt_criacao, uti_name as autor, uti_foto as autor_foto
       from comentario, partilha, utilizador
      where com_par_id = par_id and par_uti_id = uti_id and com_nta_id = ?
      order by com_dt_criacao`,
    [notaId],
  );
  return rows;
}

// Cria a nota e liga-lhe as tags (tabela nota_tag). Uma tag que ainda não
// existe é criada na tabela tag. Tudo numa transação.
async function criar(nota) {
  const ligacao = await db.getConnection();
  try {
    await ligacao.beginTransaction();
    const [result] = await ligacao.query(
      `insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude,
                         nta_local, nta_visibilidade, nta_dt_nota)
       values (?, ?, ?, ?, ?, ?, ?, now())`,
      [nota.projetoId, nota.titulo, nota.texto, nota.latitude, nota.longitude, nota.local, nota.visibilidade],
    );
    const notaId = result.insertId;

    for (const nome of nota.tags) {
      const [existentes] = await ligacao.query('select tag_id from tag where tag_nome = ?', [nome]);
      let tagId = existentes[0]?.tag_id;
      if (!tagId) {
        const [novaTag] = await ligacao.query('insert into tag (tag_nome) values (?)', [nome]);
        tagId = novaTag.insertId;
      }
      await ligacao.query('insert into nota_tag (ntg_nta_id, ntg_tag_id) values (?, ?)', [notaId, tagId]);
    }

    await ligacao.commit();
    return obter(notaId);
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
}

async function atualizar(id, nota) {
  const [result] = await db.query(
    `update nota
        set nta_titulo = ?, nta_texto = ?, nta_local = ?, nta_visibilidade = ?
      where nta_id = ?`,
    [nota.titulo, nota.texto, nota.local, nota.visibilidade, id],
  );
  return result.affectedRows > 0 ? obter(id) : null;
}

// As chaves estrangeiras são "no action": antes de apagar a nota é preciso
// apagar os comentários, favoritos e tags que apontam para ela. Tudo numa
// transação, para não ficar a meio se algo falhar.
async function apagar(id) {
  const ligacao = await db.getConnection();
  try {
    await ligacao.beginTransaction();
    await ligacao.query('delete from comentario where com_nta_id = ?', [id]);
    await ligacao.query('delete from favorito where fav_nta_id = ?', [id]);
    await ligacao.query('delete from nota_tag where ntg_nta_id = ?', [id]);
    const [result] = await ligacao.query('delete from nota where nta_id = ?', [id]);
    await ligacao.commit();
    return result.affectedRows > 0;
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
}

module.exports = { listar, obter, comentarios, criar, atualizar, apagar };
