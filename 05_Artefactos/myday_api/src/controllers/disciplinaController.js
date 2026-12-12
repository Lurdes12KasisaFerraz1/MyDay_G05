const disciplinaModel = require('../models/disciplinaModel');
const { ErroApi } = require('../middleware/erros');

function paraJson(d) {
  return { id: d.dis_id, nome: d.dis_nome, area: d.dis_area, projetos: Number(d.projetos ?? 0) };
}

function exigirAdmin(req) {
  if (!req.utilizador.admin) throw new ErroApi(403, 'Só um administrador pode gerir as disciplinas.');
}

async function listar(req, res, next) {
  try {
    const disciplinas = await disciplinaModel.listar();
    res.json(disciplinas.map(paraJson));
  } catch (error) {
    next(error);
  }
}

// Cria uma disciplina nova (só o administrador): { nome, area }.
async function criar(req, res, next) {
  try {
    exigirAdmin(req);
    const nome = typeof req.body.nome === 'string' ? req.body.nome.trim() : '';
    const area = typeof req.body.area === 'string' && req.body.area.trim() ? req.body.area.trim() : null;
    if (!nome) throw new ErroApi(400, 'O nome da disciplina é obrigatório.');
    if (nome.length > 100) throw new ErroApi(400, 'O nome tem no máximo 100 caracteres.');
    if (area && area.length > 60) throw new ErroApi(400, 'A área tem no máximo 60 caracteres.');
    if (await disciplinaModel.nomeExiste(nome)) throw new ErroApi(400, 'Já existe uma disciplina com este nome.');

    const disciplina = await disciplinaModel.criar(nome, area);
    res.status(201).json(paraJson(disciplina));
  } catch (error) {
    next(error);
  }
}

// Apaga uma disciplina (só o administrador). Não se apaga uma disciplina que
// ainda está a ser usada por projetos ou estudantes.
async function apagar(req, res, next) {
  try {
    exigirAdmin(req);
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
    if (!(await disciplinaModel.existe(id))) throw new ErroApi(404, 'Disciplina não encontrada.');
    if ((await disciplinaModel.vezesUsada(id)) > 0) {
      throw new ErroApi(400, 'Esta disciplina está a ser usada em projetos ou por estudantes, por isso não pode ser apagada.');
    }
    await disciplinaModel.apagar(id);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = { listar, criar, apagar };
