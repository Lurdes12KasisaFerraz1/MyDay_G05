const projetoModel = require('../models/projetoModel');
const disciplinaModel = require('../models/disciplinaModel');
const { ErroApi } = require('../middleware/erros');

const VISIBILIDADES = ['privado', 'amigos', 'publico'];

function paraJson(linha) {
  return {
    id: linha.prj_id,
    nome: linha.prj_name,
    descricao: linha.prj_descricao ?? '',
    visibilidade: linha.prj_visibilidade,
    dataCriacao: linha.prj_dt_criacao,
    donoId: linha.prj_uti_id,
    dono: linha.dono,
    disciplinaId: linha.prj_dis_id,
    disciplina: linha.disciplina,
    capa: linha.capa ?? null,
  };
}

async function listar(req, res, next) {
  try {
    const projetos = await projetoModel.listar(req.utilizador);
    res.json(projetos.map(paraJson));
  } catch (error) {
    next(error);
  }
}

async function criar(req, res, next) {
  try {
    const body = req.body;
    const nome = typeof body.nome === 'string' ? body.nome.trim() : '';
    if (!nome) throw new ErroApi(400, 'O nome do projeto é obrigatório.');
    if (nome.length > 40) throw new ErroApi(400, 'O nome tem no máximo 40 caracteres.');
    if (await projetoModel.nomeExiste(nome)) throw new ErroApi(400, 'Já existe um projeto com este nome.');

    const visibilidade = body.visibilidade ?? 'privado';
    if (!VISIBILIDADES.includes(visibilidade)) {
      throw new ErroApi(400, `A visibilidade tem de ser: ${VISIBILIDADES.join(', ')}.`);
    }

    // O dono é sempre quem tem a sessão iniciada (vem do token).
    const donoId = req.utilizador.id;

    // A disciplina é opcional (prj_dis_id pode ser nulo).
    let disciplinaId = null;
    if (body.disciplinaId != null) {
      disciplinaId = Number(body.disciplinaId);
      if (!Number.isInteger(disciplinaId) || !(await disciplinaModel.existe(disciplinaId))) {
        throw new ErroApi(400, 'A disciplina indicada não existe.');
      }
    }

    // A capa é opcional: o caminho de uma das imagens da app (assets/images/...).
    let capa = null;
    if (body.capa != null) {
      if (typeof body.capa !== 'string' || !body.capa.startsWith('assets/images/') || body.capa.length > 500) {
        throw new ErroApi(400, 'A capa tem de ser uma das imagens da app.');
      }
      capa = body.capa;
    }

    const projeto = await projetoModel.criar({
      nome,
      donoId,
      disciplinaId,
      visibilidade,
      descricao: typeof body.descricao === 'string' ? body.descricao.trim() : '',
      capa,
    });
    res.status(201).json(paraJson(projeto));
  } catch (error) {
    next(error);
  }
}

module.exports = { listar, criar };
