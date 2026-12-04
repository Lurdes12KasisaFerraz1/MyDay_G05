const projetoModel = require('../models/projetoModel');

function paraJson(linha) {
  return {
    id: linha.prj_id,
    nome: linha.prj_name,
    descricao: linha.prj_descricao,
    visibilidade: linha.prj_visibilidade,
    dataCriacao: linha.prj_dt_criacao,
    dono: linha.dono,
    disciplina: linha.disciplina,
  };
}

async function listar(req, res, next) {
  try {
    const projetos = await projetoModel.listar();
    res.json(projetos.map(paraJson));
  } catch (error) {
    next(error);
  }
}

module.exports = { listar };
