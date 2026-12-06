const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const { ErroApi } = require('./erros');

// A sessão dura 8 horas; depois a app pede para entrar outra vez.
const DURACAO = '8h';

// Sem JWT_SECRET no .env, a API gera um segredo aleatório ao arrancar.
// Funciona na mesma; só que, ao reiniciar a API, é preciso entrar outra vez.
let segredoGerado = null;

function segredo() {
  if (process.env.JWT_SECRET) return process.env.JWT_SECRET;
  if (!segredoGerado) {
    segredoGerado = crypto.randomBytes(32).toString('hex');
    console.warn('Aviso: não há JWT_SECRET no .env. Usei um segredo temporário (as sessões acabam ao reiniciar a API).');
  }
  return segredoGerado;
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
    return next(new ErroApi(401, 'A sessão expirou. Entra outra vez.'));
  }
}

// Rotas que também servem o convidado: com token válido fica em
// req.utilizador quem é; sem token (ou com um token inválido) fica id 0,
// que só vê o que é público.
function autenticacaoOpcional(req, res, next) {
  const [tipo, token] = (req.headers.authorization ?? '').split(' ');
  req.utilizador = { id: 0, admin: false };
  if (tipo === 'Bearer' && token) {
    try {
      const dados = jwt.verify(token, segredo());
      req.utilizador = { id: dados.id, admin: dados.admin === true };
    } catch (error) {
      // Sessão expirada: continua como convidado.
    }
  }
  next();
}

module.exports = { criarToken, autenticar, autenticacaoOpcional };
