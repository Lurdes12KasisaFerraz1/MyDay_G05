const projetoModel = require('../models/projetoModel');
const disciplinaModel = require('../models/disciplinaModel');
const { ErroApi } = require('../middleware/erros');
const { guardarImagem } = require('../utils/imagens');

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
    capa: enderecoDaCapa(linha.capa),
  };
}

// Uma imagem da app (assets/...) vai tal como está; uma foto enviada vai como
// endereço da API (/uploads/capas/...).
function enderecoDaCapa(caminho) {
  if (!caminho) return null;
  return caminho.startsWith('assets/') ? caminho : `/${caminho}`;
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

// Muda a capa de um projeto (só o dono). O corpo traz uma imagem da app
// ({ caminho: 'assets/images/...' }) ou uma foto em base64 ({ extensao, conteudo }).
async function mudarCapa(req, res, next) {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
    const projeto = await projetoModel.obter(id);
    if (!projeto) throw new ErroApi(404, 'Projeto não encontrado.');
    if (projeto.prj_uti_id !== req.utilizador.id) throw new ErroApi(403, 'Só o dono pode mudar a capa do projeto.');

    if (typeof req.body.caminho === 'string') {
      const caminho = req.body.caminho;
      if (!caminho.startsWith('assets/images/') || caminho.length > 500) {
        throw new ErroApi(400, 'A capa tem de ser uma das imagens da app.');
      }
      await projetoModel.guardarCapa(id, caminho);
    } else {
      const imagem = guardarImagem(`capas/${id}`, req.body.extensao, req.body.conteudo);
      await projetoModel.guardarCapa(id, imagem.caminho, imagem.tamanho);
    }
    res.json(paraJson(await projetoModel.obter(id)));
  } catch (error) {
    next(error);
  }
}

function lerId(req) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
  return id;
}

// Só o dono do projeto (ou um administrador) o edita ou apaga.
async function exigirDono(req, id) {
  const projeto = await projetoModel.obter(id);
  if (!projeto) throw new ErroApi(404, 'Projeto não encontrado.');
  if (projeto.prj_uti_id !== req.utilizador.id && !req.utilizador.admin) {
    throw new ErroApi(403, 'Só o dono pode alterar este projeto.');
  }
  return projeto;
}

// GET /projetos/:id — um projeto, se quem pede o puder ver.
async function obter(req, res, next) {
  try {
    const id = lerId(req);
    const projeto = await projetoModel.obterVisivel(id, req.utilizador);
    if (!projeto) throw new ErroApi(404, 'Projeto não encontrado.');
    res.json(paraJson(projeto));
  } catch (error) {
    next(error);
  }
}

// PUT /projetos/:id — muda o nome, a descrição, a disciplina e a visibilidade.
// Os campos que não vêm no pedido ficam como estavam.
async function atualizar(req, res, next) {
  try {
    const id = lerId(req);
    const atual = await exigirDono(req, id);
    const body = req.body;

    const nome = body.nome === undefined ? atual.prj_name : (typeof body.nome === 'string' ? body.nome.trim() : '');
    if (!nome) throw new ErroApi(400, 'O nome do projeto é obrigatório.');
    if (nome.length > 40) throw new ErroApi(400, 'O nome tem no máximo 40 caracteres.');
    if (await projetoModel.nomeExiste(nome, id)) throw new ErroApi(400, 'Já existe um projeto com este nome.');

    const visibilidade = body.visibilidade ?? atual.prj_visibilidade;
    if (!VISIBILIDADES.includes(visibilidade)) {
      throw new ErroApi(400, `A visibilidade tem de ser: ${VISIBILIDADES.join(', ')}.`);
    }

    // disciplinaId: null tira a disciplina; se não vier, fica a que estava.
    let disciplinaId = atual.prj_dis_id;
    if (body.disciplinaId === null) {
      disciplinaId = null;
    } else if (body.disciplinaId !== undefined) {
      disciplinaId = Number(body.disciplinaId);
      if (!Number.isInteger(disciplinaId) || !(await disciplinaModel.existe(disciplinaId))) {
        throw new ErroApi(400, 'A disciplina indicada não existe.');
      }
    }

    const descricao = typeof body.descricao === 'string' ? body.descricao.trim() : (atual.prj_descricao ?? '');

    const projeto = await projetoModel.atualizar(id, { nome, disciplinaId, descricao, visibilidade });
    res.json(paraJson(projeto));
  } catch (error) {
    next(error);
  }
}

// DELETE /projetos/:id — apaga o projeto com os registos, comentários,
// favoritos, ficheiros e partilhas.
async function apagar(req, res, next) {
  try {
    const id = lerId(req);
    await exigirDono(req, id);
    await projetoModel.apagar(id);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = { listar, obter, criar, atualizar, apagar, mudarCapa };
