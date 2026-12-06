const adminModel = require('../models/adminModel');
const { ErroApi } = require('../middleware/erros');

const DATA = /^\d{4}-\d{2}-\d{2}$/;

function exigirAdmin(req) {
  if (!req.utilizador.admin) throw new ErroApi(403, 'Só um administrador pode fazer isto.');
}

function desafioJson(d) {
  return {
    id: d.des_id,
    titulo: d.des_titulo,
    descricao: d.des_descricao ?? '',
    inicio: d.des_dt_inicio,
    fim: d.des_dt_fim,
    criador: d.criador,
    estado: d.estado,
    ...(d.participo === undefined ? {} : { participo: Boolean(d.participo) }),
  };
}

async function resumo(req, res, next) {
  try {
    exigirAdmin(req);
    res.json(await adminModel.resumo());
  } catch (error) {
    next(error);
  }
}

async function listarDesafios(req, res, next) {
  try {
    const lista = await adminModel.desafios();
    res.json(lista.map(desafioJson));
  } catch (error) {
    next(error);
  }
}

async function criarDesafio(req, res, next) {
  try {
    exigirAdmin(req);
    const titulo = typeof req.body.titulo === 'string' ? req.body.titulo.trim() : '';
    if (!titulo) throw new ErroApi(400, 'O título do desafio é obrigatório.');
    if (titulo.length > 150) throw new ErroApi(400, 'O título tem no máximo 150 caracteres.');
    const { inicio, fim } = req.body;
    if (!DATA.test(inicio ?? '') || !DATA.test(fim ?? '')) {
      throw new ErroApi(400, 'As datas têm de estar no formato AAAA-MM-DD.');
    }
    if (fim < inicio) throw new ErroApi(400, 'O fim tem de ser depois do início.');

    const adminId = await adminModel.adminIdDe(req.utilizador.id);
    const desafio = await adminModel.criarDesafio({
      adminId,
      titulo,
      inicio,
      fim,
      descricao: typeof req.body.descricao === 'string' ? req.body.descricao.trim() : '',
    });
    res.status(201).json(desafioJson(desafio));
  } catch (error) {
    next(error);
  }
}

async function desafioAtual(req, res, next) {
  try {
    const desafio = await adminModel.desafioAtual(req.utilizador.id);
    res.json(desafio ? desafioJson(desafio) : null);
  } catch (error) {
    next(error);
  }
}

async function participar(req, res, next) {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || !(await adminModel.desafioExiste(id))) {
      throw new ErroApi(404, 'Desafio não encontrado.');
    }
    await adminModel.participar(id, req.utilizador.id);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = { resumo, listarDesafios, criarDesafio, desafioAtual, participar };
