const disciplinaModel = require('../models/disciplinaModel');

async function listar(req, res, next) {
  try {
    const disciplinas = await disciplinaModel.listar();
    res.json(disciplinas.map((d) => ({ id: d.dis_id, nome: d.dis_nome, area: d.dis_area })));
  } catch (error) {
    next(error);
  }
}

module.exports = { listar };
