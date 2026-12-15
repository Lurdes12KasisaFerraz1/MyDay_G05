// Regras de quem vê o quê, como condições SQL para usar no WHERE.
// "quem" é { id, admin } (id 0 = convidado). Os ids são números inteiros
// convertidos com Number(), por isso podem ir diretamente no SQL.

function idDe(quem) {
  return Number.isInteger(quem?.id) ? quem.id : 0;
}

// segue(v, x): o utilizador v segue x.
function segue(v, coluna) {
  return `exists (select 1 from seguidor where seg_seguidor_uti_id = ${v} and seg_seguido_uti_id = ${coluna})`;
}

// Uma nota vê-se se for do próprio, pública, "só amigos" de alguém que
// segue, ou de um projeto partilhado com ele. Uma nota privada só a vê o
// dono, mesmo que o projeto esteja partilhado. O administrador vê tudo.
function podeVerNota(quem) {
  if (quem?.admin) return '1 = 1';
  const v = idDe(quem);
  return `(prj_uti_id = ${v}
           or nta_visibilidade = 'publico'
           or (nta_visibilidade = 'amigos' and ${segue(v, 'prj_uti_id')})
           or (nta_visibilidade <> 'privado'
               and exists (select 1 from utilizador_partilha where par_prj_id = prj_id and par_uti_id = ${v})))`;
}

// A mesma regra para os projetos, com prj_visibilidade.
function podeVerProjeto(quem) {
  if (quem?.admin) return '1 = 1';
  const v = idDe(quem);
  return `(prj_uti_id = ${v}
           or prj_visibilidade = 'publico'
           or (prj_visibilidade = 'amigos' and ${segue(v, 'prj_uti_id')})
           or exists (select 1 from utilizador_partilha where par_prj_id = prj_id and par_uti_id = ${v}))`;
}

module.exports = { idDe, segue, podeVerNota, podeVerProjeto };
