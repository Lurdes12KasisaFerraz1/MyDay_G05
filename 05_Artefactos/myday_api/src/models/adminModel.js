const db = require('../config/db');

// Totais para o ecrã de administração.
async function resumo() {
  const [rows] = await db.query(
    `select (select count(*) from utilizador) as utilizadores,
            (select count(*) from projeto) as projetos,
            (select count(*) from nota) as notas`,
  );
  return rows[0];
}

// O criador do desafio é um admin (des_adm_id → admin → utilizador).
async function desafios() {
  const [rows] = await db.query(
    `select des_id, des_titulo, des_descricao, des_dt_inicio, des_dt_fim, uti_name as criador,
            case when curdate() < des_dt_inicio then 'agendado'
                 when curdate() > des_dt_fim then 'terminado'
                 else 'ativo' end as estado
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

module.exports = { resumo, desafios, adminIdDe, criarDesafio };
