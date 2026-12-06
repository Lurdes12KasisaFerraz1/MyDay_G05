const utilizadorModel = require('../models/utilizadorModel');
const { MAX_TENTATIVAS, paraJson } = require('./authController');
const { ErroApi } = require('../middleware/erros');

function exigirAdmin(req) {
  if (!req.utilizador.admin) throw new ErroApi(403, 'Só um administrador pode gerir contas.');
}

// Lista das contas para o ecrã de administração, com o estado de bloqueio.
async function listar(req, res, next) {
  try {
    exigirAdmin(req);
    const lista = await utilizadorModel.listar();
    res.json(lista.map((u) => ({ ...paraJson(u), bloqueado: u.uti_tentativas >= MAX_TENTATIVAS })));
  } catch (error) {
    next(error);
  }
}

async function desbloquear(req, res, next) {
  try {
    exigirAdmin(req);
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || !(await utilizadorModel.existe(id))) {
      throw new ErroApi(404, 'Utilizador não encontrado.');
    }
    await utilizadorModel.limparTentativas(id);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

// Bloqueia a conta (como se tivesse errado a palavra-passe 3 vezes).
// Um administrador não pode ser bloqueado.
async function bloquear(req, res, next) {
  try {
    exigirAdmin(req);
    const id = Number(req.params.id);
    const utilizador = Number.isInteger(id) ? await utilizadorModel.obter(id) : null;
    if (!utilizador) throw new ErroApi(404, 'Utilizador não encontrado.');
    if (utilizador.admin > 0) throw new ErroApi(400, 'Não é possível bloquear um administrador.');
    await utilizadorModel.bloquear(id, MAX_TENTATIVAS);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = { listar, desbloquear, bloquear };
