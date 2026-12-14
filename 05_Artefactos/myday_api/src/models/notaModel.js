const db = require('../config/db');
const { idDe, segue, podeVerNota } = require('../utils/visibilidade');

// Campos devolvidos em todas as consultas de notas: o projeto, a disciplina,
// o autor (dono do projeto), as tags, os contadores e se "quem" a favoritou.
function campos(quem) {
  const v = idDe(quem);
  return `
    nta_id, nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude,
    nta_local, nta_visibilidade, nta_dt_nota,
    prj_name as projeto, prj_uti_id,
    uti_id, uti_name, uti_foto, uti_curso, uti_instituicao,
    (select dis_nome from disciplina where dis_id = prj_dis_id) as disciplina,
    (select group_concat(tag_nome order by tag_nome separator ',')
       from nota_tag, tag
      where ntg_tag_id = tag_id and ntg_nta_id = nta_id) as tags,
    (select count(*) from favorito where fav_nta_id = nta_id) as favoritos,
    (select count(*) from comentario where com_nta_id = nta_id) as num_comentarios,
    exists (select 1 from favorito where fav_nta_id = nta_id and fav_uti_id = ${v}) as favorito,
    (select group_concat(concat(fic_id, '|', fic_caminho) order by fic_id separator ',')
       from ficheiro where fic_nta_id = nta_id and fic_tipo = 'foto') as fotos,
    (select fic_caminho from ficheiro where fic_nta_id = nta_id and fic_tipo = 'video'
      order by fic_id desc limit 1) as video,
    (select fic_caminho from ficheiro where fic_nta_id = nta_id and fic_tipo = 'audio'
      order by fic_id desc limit 1) as audio`;
}

const ORIGEM = 'from nota, projeto, utilizador where nta_prj_id = prj_id and prj_uti_id = uti_id';

// Notas que "quem" pode ver (opcionalmente só de um projeto).
async function listar({ projetoId, quem }) {
  let sql = `select ${campos(quem)} ${ORIGEM} and ${podeVerNota(quem)}`;
  const params = [];
  if (projetoId) {
    sql += ' and nta_prj_id = ?';
    params.push(projetoId);
  }
  sql += ' order by nta_dt_nota desc';
  const [rows] = await db.query(sql, params);
  return rows;
}

// Sem "quem" não há filtro (uso interno, ex.: depois de criar).
async function obter(id, quem) {
  const filtro = quem ? ` and ${podeVerNota(quem)}` : '';
  const [rows] = await db.query(`select ${campos(quem)} ${ORIGEM} and nta_id = ?${filtro}`, [id]);
  return rows[0] ?? null;
}

// Feed da Comunidade. "seguir": de quem sigo; "descobrir": todas as notas
// públicas das outras pessoas, de qualquer curso ou instituição (IADE, FCUL…);
// "grupos": de quem está nos meus grupos. O convidado vê todas as públicas.
async function comunidade({ quem, feed, pesquisa }) {
  const v = idDe(quem);
  let sql = `select ${campos(quem)} ${ORIGEM} and ${podeVerNota({ id: v })}`;
  const params = [];

  if (v === 0) {
    sql += " and nta_visibilidade = 'publico'";
  } else {
    sql += ` and prj_uti_id <> ${v}`;
    if (feed === 'descobrir') {
      sql += " and nta_visibilidade = 'publico'";
    } else if (feed === 'grupos') {
      sql += ` and prj_uti_id in (select b.ugr_uti_id
                                    from utilizador_grupo a, utilizador_grupo b
                                   where a.ugr_gru_id = b.ugr_gru_id and a.ugr_uti_id = ${v})`;
    } else {
      sql += ` and ${segue(v, 'prj_uti_id')}`;
    }
  }

  if (pesquisa) {
    const termo = `%${pesquisa}%`;
    sql += ` and (nta_titulo like ? or nta_texto like ? or uti_name like ? or prj_name like ?
                  or exists (select 1 from nota_tag, tag
                              where ntg_tag_id = tag_id and ntg_nta_id = nta_id and tag_nome like ?))`;
    params.push(termo, termo, termo, termo, termo);
  }
  sql += ' order by nta_dt_nota desc limit 50';
  const [rows] = await db.query(sql, params);
  return rows;
}

// O autor de um comentário é quem recebeu a partilha (UP → Comentário).
async function comentarios(notaId) {
  const [rows] = await db.query(
    `select com_id, com_texto, com_dt_criacao, uti_id, uti_name, uti_foto, uti_curso, uti_instituicao
       from comentario, utilizador_partilha, utilizador
      where com_par_id = par_id and par_uti_id = uti_id and com_nta_id = ?
      order by com_dt_criacao`,
    [notaId],
  );
  return rows;
}

// Um comentário da nota, com o autor (quem recebeu a partilha).
async function comentario(notaId, comentarioId) {
  const [rows] = await db.query(
    `select com_id, par_uti_id as autor_id
       from comentario, utilizador_partilha
      where com_par_id = par_id and com_id = ? and com_nta_id = ?`,
    [comentarioId, notaId],
  );
  return rows[0] ?? null;
}

async function apagarComentario(comentarioId) {
  await db.query('delete from comentario where com_id = ?', [comentarioId]);
}

// Um comentário pertence a uma partilha. Se quem comenta ainda não tem
// partilha neste projeto, cria-se uma só de leitura ("ver").
async function comentar({ notaId, projetoId, utilizadorId, texto }) {
  const ligacao = await db.getConnection();
  try {
    await ligacao.beginTransaction();
    const [partilhas] = await ligacao.query(
      'select par_id from utilizador_partilha where par_uti_id = ? and par_prj_id = ? order by par_id limit 1',
      [utilizadorId, projetoId],
    );
    let partilhaId = partilhas[0]?.par_id;
    if (!partilhaId) {
      const [nova] = await ligacao.query(
        "insert into utilizador_partilha (par_uti_id, par_prj_id, par_permissao, par_dt_partilha) values (?, ?, 'ver', now())",
        [utilizadorId, projetoId],
      );
      partilhaId = nova.insertId;
    }
    await ligacao.query(
      'insert into comentario (com_nta_id, com_par_id, com_texto, com_dt_criacao) values (?, ?, ?, now())',
      [notaId, partilhaId, texto],
    );
    await ligacao.commit();
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
}

async function favoritar(notaId, utilizadorId) {
  await db.query(
    `insert into favorito (fav_uti_id, fav_nta_id, fav_dt_criacao)
     select ?, ?, now() from dual
      where not exists (select 1 from favorito where fav_uti_id = ? and fav_nta_id = ?)`,
    [utilizadorId, notaId, utilizadorId, notaId],
  );
}

async function desfavoritar(notaId, utilizadorId) {
  await db.query('delete from favorito where fav_uti_id = ? and fav_nta_id = ?', [utilizadorId, notaId]);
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
    await guardarTags(ligacao, notaId, nota.tags);
    await ligacao.commit();
    return obter(notaId);
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
}

// Liga as tags à nota; as tags que ainda não existem são criadas.
async function guardarTags(ligacao, notaId, tags) {
  for (const nome of tags) {
    const [existentes] = await ligacao.query('select tag_id from tag where tag_nome = ?', [nome]);
    let tagId = existentes[0]?.tag_id;
    if (!tagId) {
      const [novaTag] = await ligacao.query('insert into tag (tag_nome) values (?)', [nome]);
      tagId = novaTag.insertId;
    }
    await ligacao.query('insert into nota_tag (ntg_nta_id, ntg_tag_id) values (?, ?)', [notaId, tagId]);
  }
}

// Atualiza a nota, troca as tags e, se mudou de projeto, os ficheiros vão com ela.
async function atualizar(id, nota) {
  const ligacao = await db.getConnection();
  try {
    await ligacao.beginTransaction();
    await ligacao.query(
      `update nota
          set nta_prj_id = ?, nta_titulo = ?, nta_texto = ?, nta_latitude = ?, nta_longitude = ?,
              nta_local = ?, nta_visibilidade = ?
        where nta_id = ?`,
      [nota.projetoId, nota.titulo, nota.texto, nota.latitude, nota.longitude, nota.local, nota.visibilidade, id],
    );
    await ligacao.query('update ficheiro set fic_prj_id = ? where fic_nta_id = ?', [nota.projetoId, id]);
    await ligacao.query('delete from nota_tag where ntg_nta_id = ?', [id]);
    await guardarTags(ligacao, id, nota.tags);
    await ligacao.commit();
    return obter(id);
  } catch (error) {
    await ligacao.rollback();
    throw error;
  } finally {
    ligacao.release();
  }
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
    await ligacao.query('delete from ficheiro where fic_nta_id = ?', [id]);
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

// Liga um ficheiro (foto, vídeo ou áudio) a uma nota. O ficheiro também fica
// ligado ao projeto da nota (fic_prj_id), como pede a tabela ficheiro.
async function guardarFicheiro({ notaId, projetoId, tipo, caminho, tamanho }) {
  await db.query(
    `insert into ficheiro (fic_prj_id, fic_nta_id, fic_tipo, fic_caminho, fic_tamanho, fic_dt_envio)
     values (?, ?, ?, ?, ?, now())`,
    [projetoId, notaId, tipo, caminho, tamanho],
  );
}

// Apaga os ficheiros de um tipo (ex.: a foto antiga, quando se escolhe outra)
// e devolve os caminhos, para o controlador os tirar também do disco.
async function apagarFicheiros(notaId, tipo) {
  const [linhas] = await db.query('select fic_caminho from ficheiro where fic_nta_id = ? and fic_tipo = ?', [notaId, tipo]);
  await db.query('delete from ficheiro where fic_nta_id = ? and fic_tipo = ?', [notaId, tipo]);
  return linhas.map((linha) => linha.fic_caminho);
}

// Número de fotos da nota (cada nota tem no máximo 5).
async function contarFotos(notaId) {
  const [rows] = await db.query("select count(*) as total from ficheiro where fic_nta_id = ? and fic_tipo = 'foto'", [notaId]);
  return rows[0].total;
}

// Apaga uma foto da nota e devolve o caminho (ou null se não existir).
async function apagarFoto(notaId, ficheiroId) {
  const [rows] = await db.query(
    "select fic_caminho from ficheiro where fic_id = ? and fic_nta_id = ? and fic_tipo = 'foto'",
    [ficheiroId, notaId],
  );
  if (rows.length === 0) return null;
  await db.query('delete from ficheiro where fic_id = ?', [ficheiroId]);
  return rows[0].fic_caminho;
}

module.exports = {
  apagarFicheiros,
  apagarFoto,
  contarFotos,
  guardarFicheiro,
  listar,
  obter,
  comunidade,
  comentarios,
  comentario,
  apagarComentario,
  comentar,
  favoritar,
  desfavoritar,
  criar,
  atualizar,
  apagar,
};
