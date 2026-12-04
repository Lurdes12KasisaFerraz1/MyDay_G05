const notaModel = require('../models/notaModel');
const projetoModel = require('../models/projetoModel');
const { ErroApi } = require('../middleware/erros');

const VISIBILIDADES = ['privado', 'amigos', 'publico'];

// Converte uma linha da tabela nota no JSON que a app recebe.
function paraJson(linha) {
  return {
    id: linha.nta_id,
    projetoId: linha.nta_prj_id,
    titulo: linha.nta_titulo,
    texto: linha.nta_texto ?? '',
    latitude: linha.nta_latitude,
    longitude: linha.nta_longitude,
    local: linha.nta_local,
    visibilidade: linha.nta_visibilidade,
    data: linha.nta_dt_nota,
    projeto: linha.projeto,
    disciplina: linha.disciplina,
    tags: linha.tags ? linha.tags.split(',') : [],
  };
}

function lerId(req) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
  return id;
}

// Valida o corpo do pedido e devolve só os campos que a tabela aceita.
function validar(body) {
  const titulo = typeof body.titulo === 'string' ? body.titulo.trim() : '';
  if (!titulo) throw new ErroApi(400, 'O título é obrigatório.');
  if (titulo.length > 150) throw new ErroApi(400, 'O título tem no máximo 150 caracteres.');

  const visibilidade = body.visibilidade ?? 'privado';
  if (!VISIBILIDADES.includes(visibilidade)) {
    throw new ErroApi(400, `A visibilidade tem de ser: ${VISIBILIDADES.join(', ')}.`);
  }

  const local = typeof body.local === 'string' && body.local.trim() ? body.local.trim() : null;
  if (local && local.length > 150) throw new ErroApi(400, 'O local tem no máximo 150 caracteres.');

  // Tags sem "#", sem repetidas e com no máximo 50 caracteres (tag_nome).
  const tags = Array.isArray(body.tags)
    ? [...new Set(body.tags.map((tag) => String(tag).replace(/#/g, '').trim().toLowerCase()).filter(Boolean))]
    : [];
  if (tags.some((tag) => tag.length > 50)) throw new ErroApi(400, 'Cada tag tem no máximo 50 caracteres.');

  return {
    titulo,
    tags,
    texto: typeof body.texto === 'string' ? body.texto.trim() : '',
    local,
    visibilidade,
    latitude: typeof body.latitude === 'number' ? body.latitude : null,
    longitude: typeof body.longitude === 'number' ? body.longitude : null,
  };
}

async function listar(req, res, next) {
  try {
    const projetoId = req.query.projeto ? Number(req.query.projeto) : null;
    const notas = await notaModel.listar(projetoId);
    res.json(notas.map(paraJson));
  } catch (error) {
    next(error);
  }
}

async function obter(req, res, next) {
  try {
    const id = lerId(req);
    const nota = await notaModel.obter(id);
    if (!nota) throw new ErroApi(404, 'Nota não encontrada.');

    const comentarios = await notaModel.comentarios(id);
    res.json({
      ...paraJson(nota),
      comentarios: comentarios.map((c) => ({
        id: c.com_id,
        texto: c.com_texto,
        data: c.com_dt_criacao,
        autor: c.autor,
        autorFoto: c.autor_foto,
      })),
    });
  } catch (error) {
    next(error);
  }
}

async function criar(req, res, next) {
  try {
    const dados = validar(req.body);
    const projetoId = Number(req.body.projetoId);
    if (!Number.isInteger(projetoId) || !(await projetoModel.existe(projetoId))) {
      throw new ErroApi(400, 'O projeto indicado não existe.');
    }

    const nota = await notaModel.criar({ ...dados, projetoId });
    res.status(201).json(paraJson(nota));
  } catch (error) {
    next(error);
  }
}

async function atualizar(req, res, next) {
  try {
    const id = lerId(req);
    const nota = await notaModel.atualizar(id, validar(req.body));
    if (!nota) throw new ErroApi(404, 'Nota não encontrada.');
    res.json(paraJson(nota));
  } catch (error) {
    next(error);
  }
}

async function apagar(req, res, next) {
  try {
    const apagada = await notaModel.apagar(lerId(req));
    if (!apagada) throw new ErroApi(404, 'Nota não encontrada.');
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = { listar, obter, criar, atualizar, apagar };
