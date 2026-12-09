const bcrypt = require('bcryptjs');

const utilizadorModel = require('../models/utilizadorModel');
const { criarToken } = require('../middleware/autenticacao');
const { ErroApi } = require('../middleware/erros');
const { fotoUrl } = require('../utils/pessoas');

// Igual à app: à 3.ª palavra-passe errada seguida a conta fica bloqueada.
const MAX_TENTATIVAS = 3;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

// Dados que a app recebe (nunca a palavra-passe).
function paraJson(u) {
  return {
    id: u.uti_id,
    nome: u.uti_name,
    nomeUtilizador: u.uti_nome_utilizador,
    email: u.uti_email,
    foto: fotoUrl(u.uti_foto),
    instituicao: u.uti_instituicao,
    curso: u.uti_curso,
    admin: u.admin > 0,
    dataCriacao: u.uti_dt_criacao,
  };
}

// Os dados de exemplo (02_inserts.sql) têm a palavra-passe em texto simples.
// Aceitamos esse caso e, no primeiro login certo, guardamos já o hash bcrypt.
async function passwordCerta(utilizador, password) {
  const guardada = utilizador.uti_password;
  if (/^\$2[aby]\$/.test(guardada)) return bcrypt.compare(password, guardada);
  if (guardada !== password) return false;
  await utilizadorModel.mudarPassword(utilizador.uti_id, await bcrypt.hash(password, 10));
  return true;
}

function texto(valor) {
  return typeof valor === 'string' ? valor.trim() : '';
}

const erroBloqueada = () =>
  new ErroApi(423, `Falhaste ${MAX_TENTATIVAS} tentativas seguidas. A conta está bloqueada: pede ajuda a um administrador.`);

async function login(req, res, next) {
  try {
    const email = texto(req.body.email).toLowerCase();
    const password = typeof req.body.password === 'string' ? req.body.password : '';
    if (!email || !password) throw new ErroApi(400, 'Escreve o email e a palavra-passe.');

    const utilizador = await utilizadorModel.porEmail(email);
    if (!utilizador) throw new ErroApi(401, 'Email ou palavra-passe incorretos.');
    if (utilizador.uti_tentativas >= MAX_TENTATIVAS) throw erroBloqueada();

    if (!(await passwordCerta(utilizador, password))) {
      const tentativas = await utilizadorModel.registarFalha(utilizador.uti_id);
      const faltam = MAX_TENTATIVAS - tentativas;
      if (faltam <= 0) throw erroBloqueada();
      throw new ErroApi(401, faltam === 1
        ? 'Palavra-passe incorreta. Tens mais 1 tentativa.'
        : `Palavra-passe incorreta. Tens mais ${faltam} tentativas.`);
    }

    await utilizadorModel.limparTentativas(utilizador.uti_id);
    res.json({ token: criarToken(utilizador), utilizador: paraJson(utilizador) });
  } catch (error) {
    next(error);
  }
}

async function registo(req, res, next) {
  try {
    const nome = texto(req.body.nome);
    const email = texto(req.body.email).toLowerCase();
    const password = typeof req.body.password === 'string' ? req.body.password : '';

    if (!nome) throw new ErroApi(400, 'O nome é obrigatório.');
    if (nome.length > 40) throw new ErroApi(400, 'O nome tem no máximo 40 caracteres.');
    if (!EMAIL.test(email) || email.length > 255) throw new ErroApi(400, 'O email não é válido.');
    if (password.length < 8) throw new ErroApi(400, 'A palavra-passe tem de ter pelo menos 8 caracteres.');
    if (await utilizadorModel.porEmail(email)) throw new ErroApi(409, 'Já existe uma conta com este email.');

    // Nome de utilizador a partir do email (ana.lopes@... → analopes), sem repetir.
    const base = email.split('@')[0].replace(/[^a-z0-9]/g, '').slice(0, 36) || 'utilizador';
    let nomeUtilizador = base;
    for (let n = 2; await utilizadorModel.nomeUtilizadorExiste(nomeUtilizador); n++) nomeUtilizador = `${base}${n}`;

    const utilizador = await utilizadorModel.criar({
      nome,
      email,
      nomeUtilizador,
      hash: await bcrypt.hash(password, 10),
      instituicao: texto(req.body.instituicao).slice(0, 150) || null,
      curso: texto(req.body.curso).slice(0, 150) || null,
    });
    res.status(201).json({ token: criarToken(utilizador), utilizador: paraJson(utilizador) });
  } catch (error) {
    next(error);
  }
}

// Quem é o dono do token (para a app confirmar que a sessão ainda vale).
async function eu(req, res, next) {
  try {
    const utilizador = await utilizadorModel.obter(req.utilizador.id);
    if (!utilizador) throw new ErroApi(401, 'A conta já não existe.');
    res.json(paraJson(utilizador));
  } catch (error) {
    next(error);
  }
}

// Apaga a conta de quem tem a sessão e todos os dados dela. Um administrador
// não pode apagar a conta, porque os desafios ficam ligados a ele (tabela admin).
async function apagarConta(req, res, next) {
  try {
    if (req.utilizador.admin) {
      throw new ErroApi(403, 'Uma conta de administrador não pode ser apagada na app.');
    }
    await utilizadorModel.apagar(req.utilizador.id);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

// ---------- Recuperar a palavra-passe ----------
// Ainda não há envio de emails: o código fica em memória 10 minutos e, em
// modo demonstração, vai na resposta para a app o mostrar (como no 2.º fator).
const codigos = new Map();
const VALIDADE_MS = 10 * 60 * 1000;

async function pedirRecuperacao(req, res, next) {
  try {
    const email = texto(req.body.email).toLowerCase();
    const utilizador = await utilizadorModel.porEmail(email);
    if (!utilizador) throw new ErroApi(404, 'Não existe nenhuma conta com este email.');
    const codigo = String(Math.floor(100000 + Math.random() * 900000));
    codigos.set(email, { codigo, expira: Date.now() + VALIDADE_MS });
    res.json({ enviado: true, codigoDemo: codigo });
  } catch (error) {
    next(error);
  }
}

async function confirmarRecuperacao(req, res, next) {
  try {
    const email = texto(req.body.email).toLowerCase();
    const password = typeof req.body.password === 'string' ? req.body.password : '';
    const pedido = codigos.get(email);
    if (!pedido || pedido.expira < Date.now() || pedido.codigo !== texto(req.body.codigo)) {
      throw new ErroApi(400, 'O código está errado ou já expirou.');
    }
    if (password.length < 8) throw new ErroApi(400, 'A palavra-passe tem de ter pelo menos 8 caracteres.');
    const utilizador = await utilizadorModel.porEmail(email);
    await utilizadorModel.mudarPassword(utilizador.uti_id, await bcrypt.hash(password, 10));
    // Mudar a palavra-passe também desbloqueia a conta.
    await utilizadorModel.limparTentativas(utilizador.uti_id);
    codigos.delete(email);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = {
  apagarConta,
  login,
  registo,
  eu,
  pedirRecuperacao,
  confirmarRecuperacao,
  paraJson,
  MAX_TENTATIVAS,
};
