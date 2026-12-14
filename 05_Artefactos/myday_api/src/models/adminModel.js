const db = require('../config/db');

// Totais para o ecrã de administração.
async function resumo() {
  const [rows] = await db.query(
    `select (select count(*) from utilizador) as utilizadores,
            (select count(*) from projeto) as projetos,
            (select count(*) from nota) as notas,
            (select count(*) from utilizador where uti_tentativas >= 3) as bloqueadas,
            (select count(*) from desafio where curdate() between des_dt_inicio and des_dt_fim) as desafios_ativos`,
  );
  return rows[0];
}

// O criador do desafio é um admin (des_adm_id → admin → utilizador).
async function desafios() {
  const [rows] = await db.query(
    `select des_id, des_titulo, des_descricao, des_dt_inicio, des_dt_fim, uti_name as criador,
            case when curdate() < des_dt_inicio then 'agendado'
                 when curdate() > des_dt_fim then 'terminado'
                 else 'ativo' end as estado,
            (select count(*) from utilizador_desafio where ude_des_id = des_id) as participantes
       from desafio, admin, utilizador
      where des_adm_id = adm_id and adm_uti_id = uti_id
      order by des_dt_inicio desc`,
  );
  return rows;
}

async function adminIdDe(utilizadorId) {
  const [rows] = await db.query('select adm_id from admin where adm_uti_id = ?', [utilizadorId]);
  return rows[0]?.adm_id ?? null;
}

async function criarDesafio(d) {
  const [result] = await db.query(
    `insert into desafio (des_adm_id, des_titulo, des_descricao, des_dt_inicio, des_dt_fim)
     values (?, ?, ?, ?, ?)`,
    [d.adminId, d.titulo, d.descricao, d.inicio, d.fim],
  );
  const lista = await desafios();
  return lista.find((x) => x.des_id === result.insertId);
}

// "Desafio da semana" da Comunidade: dos desafios em curso, o mais curto.
async function desafioAtual(utilizadorId) {
  const [rows] = await db.query(
    `select des_id, des_titulo, des_descricao, des_dt_inicio, des_dt_fim, uti_name as criador, 'ativo' as estado,
            exists (select 1 from utilizador_desafio where ude_des_id = des_id and ude_uti_id = ?) as participo
       from desafio, admin, utilizador
      where des_adm_id = adm_id and adm_uti_id = uti_id
        and curdate() between des_dt_inicio and des_dt_fim
      order by datediff(des_dt_fim, des_dt_inicio), des_dt_inicio desc
      limit 1`,
    [utilizadorId],
  );
  return rows[0] ?? null;
}

// O estado de um desafio é calculado pelas datas, por isso mudar o estado é
// mudar as datas:
// - 'ativo': começa hoje (se ainda não tinha começado) e, se já tinha
//   terminado, fica aberto mais 7 dias (até daqui a 6 dias);
// - 'terminado': acaba ontem.
async function mudarEstado(desafioId, estado) {
  if (estado === 'ativo') {
    await db.query(
      `update desafio
          set des_dt_inicio = least(des_dt_inicio, curdate()),
              des_dt_fim = case when des_dt_fim < curdate()
                                then date_add(curdate(), interval 6 day)
                                else des_dt_fim end
        where des_id = ?`,
      [desafioId],
    );
  } else {
    await db.query(
      `update desafio
          set des_dt_fim = date_sub(curdate(), interval 1 day),
              des_dt_inicio = least(des_dt_inicio, date_sub(curdate(), interval 1 day))
        where des_id = ?`,
      [desafioId],
    );
  }
  const lista = await desafios();
  return lista.find((desafio) => desafio.des_id === desafioId);
}

async function desafioExiste(id) {
  const [rows] = await db.query('select des_id from desafio where des_id = ?', [id]);
  return rows.length > 0;
}

async function participar(desafioId, utilizadorId) {
  await db.query(
    `insert into utilizador_desafio (ude_uti_id, ude_des_id, ude_dt_inscricao, ude_concluido)
     select ?, ?, now(), false from dual
      where not exists (select 1 from utilizador_desafio where ude_uti_id = ? and ude_des_id = ?)`,
    [utilizadorId, desafioId, utilizadorId, desafioId],
  );
}

// Publicações mais recentes de toda a app (para o administrador moderar).
async function publicacoesRecentes() {
  const [rows] = await db.query(
    `select nta_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota, prj_name as projeto,
            uti_id, uti_name, uti_foto, uti_curso, uti_instituicao,
            (select count(*) from comentario where com_nta_id = nta_id) as num_comentarios
       from nota, projeto, utilizador
      where nta_prj_id = prj_id and prj_uti_id = uti_id and nta_visibilidade <> 'privado'
      order by nta_dt_nota desc
      limit 20`,
  );
  return rows;
}

// Número de seguidores de cada estudante (os administradores ficam de fora).
// A subconsulta dá 0 a quem não tem seguidores.
async function seguidoresPorEstudante() {
  const [rows] = await db.query(
    `select uti_id, uti_name, uti_foto,
            (select count(*) from seguidor where seg_seguido_uti_id = uti_id) as seguidores
       from utilizador
      where uti_id not in (select adm_uti_id from admin)
      order by seguidores desc`,
  );
  return rows;
}

module.exports = {
  publicacoesRecentes,
  resumo,
  desafios,
  adminIdDe,
  criarDesafio,
  desafioAtual,
  desafioExiste,
  participar,
  mudarEstado,
  seguidoresPorEstudante,
};
