const jwt = require('jsonwebtoken');
const { ErroApi } = require('./erros');

// A sessão dura 8 horas; depois a app pede para entrar outra vez.
const DURACAO = '8h';

function segredo() {
  const valor = process.env.JWT_SECRET;
  if (!valor) throw new ErroApi(500, 'Falta o JWT_SECRET no ficheiro .env da API.');
  return valor;
}

function criarToken(utilizador) {
  return jwt.sign({ id: utilizador.uti_id, admin: utilizador.admin > 0 }, segredo(), { expiresIn: DURACAO });
}

// Rotas protegidas: exige "Authorization: Bearer <token>" e guarda em
// req.utilizador o id e se é administrador.
function autenticar(req, res, next) {
  const cabecalho = req.headers.authorization ?? '';
  const [tipo, token] = cabecalho.split(' ');
  if (tipo !== 'Bearer' || !token) {
    return next(new ErroApi(401, 'Tens de entrar na tua conta.'));
  }
  try {
    const dados = jwt.verify(token, segredo());
    req.utilizador = { id: dados.id, admin: dados.admin === true };
    return next();
  } catch (error) {
    if (error instanceof ErroApi) return next(error);
    return next(new ErroApi(401, 'A sessão expirou. Entra outra vez.'));
  }
}

// Rotas que também servem o convidado: com token válido fica em
// req.utilizador quem é; sem token (ou com um token inválido) fica id 0,
// que só vê o que é público.
function autenticacaoOpcional(req, res, next) {
  const [tipo, token] = (req.headers.authorization ?? '').split(' ');
  req.utilizador = { id: 0, admin: false };
  if (tipo === 'Bearer' && token && process.env.JWT_SECRET) {
    try {
      const dados = jwt.verify(token, process.env.JWT_SECRET);
      req.utilizador = { id: dados.id, admin: dados.admin === true };
    } catch (error) {
      // Sessão expirada: continua como convidado.
    }
  }
  next();
}

module.exports = { criarToken, autenticar, autenticacaoOpcional };
