const bcrypt = require('bcryptjs');

const utilizadorModel = require('../models/utilizadorModel');
const { criarToken } = require('../middleware/autenticacao');
const { ErroApi } = require('../middleware/erros');
const { fotoUrl } = require('../utils/pessoas');
const { guardarImagem } = require('../utils/imagens');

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

// PUT /auth/eu — muda o nome, o curso e a instituição de quem tem a sessão.
// Os campos que não vêm no pedido ficam como estavam; um texto vazio no curso
// ou na instituição apaga-os. O email não muda (é o que se usa para entrar).
async function atualizarPerfil(req, res, next) {
  try {
    const id = req.utilizador.id;
    const atual = await utilizadorModel.obter(id);
    if (!atual) throw new ErroApi(401, 'A conta já não existe.');

    const nome = req.body.nome === undefined ? atual.uti_name : texto(req.body.nome);
    if (!nome) throw new ErroApi(400, 'O nome é obrigatório.');
    if (nome.length > 40) throw new ErroApi(400, 'O nome tem no máximo 40 caracteres.');

    const curso = req.body.curso === undefined ? atual.uti_curso : texto(req.body.curso) || null;
    const instituicao = req.body.instituicao === undefined ? atual.uti_instituicao : texto(req.body.instituicao) || null;
    if (curso && curso.length > 150) throw new ErroApi(400, 'O curso tem no máximo 150 caracteres.');
    if (instituicao && instituicao.length > 150) throw new ErroApi(400, 'A instituição tem no máximo 150 caracteres.');

    await utilizadorModel.atualizarPerfil(id, { nome, curso, instituicao });
    res.json(paraJson(await utilizadorModel.obter(id)));
  } catch (error) {
    next(error);
  }
}

// PUT /auth/eu/password — muda a palavra-passe com a sessão iniciada.
// Pede a palavra-passe atual, para ninguém a mudar só por ter o telemóvel
// desbloqueado. A atual errada dá 400 (e não 401, que a app usa para
// "sessão terminada").
async function mudarPassword(req, res, next) {
  try {
    const id = req.utilizador.id;
    const atual = typeof req.body.atual === 'string' ? req.body.atual : '';
    const nova = typeof req.body.nova === 'string' ? req.body.nova : '';
    if (!atual || !nova) throw new ErroApi(400, 'Escreve a palavra-passe atual e a nova.');

    const utilizador = await utilizadorModel.obter(id);
    if (!utilizador) throw new ErroApi(401, 'A conta já não existe.');
    if (!(await passwordCerta(utilizador, atual))) throw new ErroApi(400, 'A palavra-passe atual está errada.');
    if (nova.length < 8) throw new ErroApi(400, 'A nova palavra-passe tem de ter pelo menos 8 caracteres.');
    if (nova === atual) throw new ErroApi(400, 'A nova palavra-passe tem de ser diferente da atual.');

    await utilizadorModel.mudarPassword(id, await bcrypt.hash(nova, 10));
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

// Muda a foto de perfil de quem tem a sessão. A foto vem em base64
// ({ extensao, conteudo }) e fica em uploads/perfis/<id>/.
async function mudarFoto(req, res, next) {
  try {
    const id = req.utilizador.id;
    const imagem = guardarImagem(`perfis/${id}`, req.body.extensao, req.body.conteudo);
    await utilizadorModel.mudarFoto(id, imagem.caminho);
    res.json(paraJson(await utilizadorModel.obter(id)));
  } catch (error) {
    next(error);
  }
}

// Tira a foto de perfil: a app volta a mostrar as iniciais.
async function tirarFoto(req, res, next) {
  try {
    const id = req.utilizador.id;
    await utilizadorModel.mudarFoto(id, null);
    res.json(paraJson(await utilizadorModel.obter(id)));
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
// Sem código de confirmação: com o email da conta escolhe-se logo a nova
// palavra-passe (e a conta fica desbloqueada).
async function recuperar(req, res, next) {
  try {
    const email = texto(req.body.email).toLowerCase();
    const password = typeof req.body.password === 'string' ? req.body.password : '';
    const utilizador = await utilizadorModel.porEmail(email);
    if (!utilizador) throw new ErroApi(404, 'Não existe nenhuma conta com este email.');
    if (password.length < 8) throw new ErroApi(400, 'A palavra-passe tem de ter pelo menos 8 caracteres.');
    await utilizadorModel.mudarPassword(utilizador.uti_id, await bcrypt.hash(password, 10));
    await utilizadorModel.limparTentativas(utilizador.uti_id);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = {
  apagarConta,
  atualizarPerfil,
  mudarPassword,
  mudarFoto,
  tirarFoto,
  login,
  registo,
  eu,
  recuperar,
  paraJson,
  MAX_TENTATIVAS,
};
