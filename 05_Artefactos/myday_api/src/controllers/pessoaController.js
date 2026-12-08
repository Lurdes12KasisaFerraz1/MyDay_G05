const pessoaModel = require('../models/pessoaModel');
const { ErroApi } = require('../middleware/erros');
const { pessoaJson } = require('../utils/pessoas');

function paraJson(p) {
  return {
    ...pessoaJson(p),
    registos: Number(p.registos),
    seguidores: Number(p.seguidores),
    aSeguir: Number(p.a_seguir),
    sigo: Boolean(p.sigo),
    segueMe: Boolean(p.segue_me),
  };
}

function lerId(req) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
  return id;
}

async function listar(req, res, next) {
  try {
    const pessoas = await pessoaModel.listar(req.utilizador.id);
    res.json(pessoas.map(paraJson));
  } catch (error) {
    next(error);
  }
}

// Perfil de qualquer conta (incluindo a própria), com os contadores.
async function perfil(req, res, next) {
  try {
    const pessoa = await pessoaModel.perfil(lerId(req), req.utilizador.id);
    if (!pessoa) throw new ErroApi(404, 'Pessoa não encontrada.');
    res.json(paraJson(pessoa));
  } catch (error) {
    next(error);
  }
}

function seguir(marcar) {
  return async (req, res, next) => {
    try {
      const id = lerId(req);
      if (id === req.utilizador.id) throw new ErroApi(400, 'Não te podes seguir a ti próprio.');
      if (!(await pessoaModel.perfil(id, req.utilizador.id))) throw new ErroApi(404, 'Pessoa não encontrada.');
      if (marcar) await pessoaModel.seguir(req.utilizador.id, id);
      else await pessoaModel.deixarDeSeguir(req.utilizador.id, id);
      res.json(paraJson(await pessoaModel.perfil(id, req.utilizador.id)));
    } catch (error) {
      next(error);
    }
  };
}

module.exports = { listar, perfil, seguir: seguir(true), deixarDeSeguir: seguir(false) };
