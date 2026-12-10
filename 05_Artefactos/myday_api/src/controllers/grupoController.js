const grupoModel = require('../models/grupoModel');
const utilizadorModel = require('../models/utilizadorModel');
const { ErroApi } = require('../middleware/erros');
const { pessoaJson } = require('../utils/pessoas');

// lem_dias_semana é uma máscara: segunda = 1, terça = 2, quarta = 4, quinta = 8,
// sexta = 16, sábado = 32, domingo = 64.
const DIAS = ['Segundas', 'Terças', 'Quartas', 'Quintas', 'Sextas', 'Sábados', 'Domingos'];

function diasTexto(mascara) {
  if (mascara === 31) return 'Dias úteis';
  if (mascara === 127) return 'Todos os dias';
  if (mascara === 96) return 'Fins de semana';
  const dias = DIAS.filter((_, i) => mascara & (1 << i));
  return dias.length ? dias.join(', ') : 'Sem dias';
}

function lembreteJson(l) {
  if (!l) return null;
  return {
    titulo: l.lem_titulo,
    horario: `${diasTexto(l.lem_dias_semana)} · ${String(l.lem_hora).slice(0, 5)}`,
    ativo: Boolean(l.lem_ativo),
  };
}

async function todos() {
  const [grupos, membros, lembretes] = await Promise.all([
    grupoModel.listar(),
    grupoModel.membros(),
    grupoModel.lembretes(),
  ]);
  return grupos.map((g) => ({
    id: g.gru_id,
    nome: g.gru_nome,
    descricao: g.gru_descricao ?? '',
    dataCriacao: g.gru_dt_criacao,
    projetosPartilhados: Number(g.projetos_partilhados),
    membros: membros
      .filter((m) => m.ugr_gru_id === g.gru_id)
      .map((m) => ({ ...pessoaJson(m), papel: m.ugr_papel, dataEntrada: m.ugr_dt_entrada })),
    lembrete: lembreteJson(lembretes.find((l) => l.lem_gru_id === g.gru_id)),
  }));
}

function lerId(req) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
  return id;
}

async function grupoAtualizado(id) {
  return (await todos()).find((g) => g.id === id);
}

async function listar(req, res, next) {
  try {
    res.json(await todos());
  } catch (error) {
    next(error);
  }
}

// Qualquer utilizador pode criar um grupo; fica como dono.
async function criar(req, res, next) {
  try {
    const nome = typeof req.body.nome === 'string' ? req.body.nome.trim() : '';
    const descricao = typeof req.body.descricao === 'string' ? req.body.descricao.trim() : '';
    if (!nome) throw new ErroApi(400, 'O grupo precisa de um nome.');
    if (nome.length > 100) throw new ErroApi(400, 'O nome tem no máximo 100 caracteres.');
    if (descricao.length > 500) throw new ErroApi(400, 'A descrição tem no máximo 500 caracteres.');
    const id = await grupoModel.criar(req.utilizador.id, nome, descricao || null);
    res.status(201).json(await grupoAtualizado(id));
  } catch (error) {
    next(error);
  }
}

// Só o dono do grupo adiciona ou remove outras pessoas.
async function exigirDono(req, id) {
  if (!(await grupoModel.existe(id))) throw new ErroApi(404, 'Grupo não encontrado.');
  if ((await grupoModel.papel(id, req.utilizador.id)) !== 'dono') {
    throw new ErroApi(403, 'Só o dono do grupo pode mudar os membros.');
  }
}

function lerUtilizadorId(req) {
  const id = Number(req.params.utilizadorId);
  if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id da pessoa tem de ser um número inteiro positivo.');
  return id;
}

async function adicionarMembro(req, res, next) {
  try {
    const id = lerId(req);
    await exigirDono(req, id);
    const pessoaId = lerUtilizadorId(req);
    if (!(await utilizadorModel.existe(pessoaId))) throw new ErroApi(404, 'Pessoa não encontrada.');
    if (await grupoModel.papel(id, pessoaId)) throw new ErroApi(409, 'Essa pessoa já está no grupo.');
    await grupoModel.entrar(id, pessoaId);
    res.status(201).json(await grupoAtualizado(id));
  } catch (error) {
    next(error);
  }
}

async function removerMembro(req, res, next) {
  try {
    const id = lerId(req);
    await exigirDono(req, id);
    const pessoaId = lerUtilizadorId(req);
    const papel = await grupoModel.papel(id, pessoaId);
    if (!papel) throw new ErroApi(404, 'Essa pessoa não está no grupo.');
    if (papel === 'dono') throw new ErroApi(400, 'O dono não pode ser removido do grupo.');
    await grupoModel.sair(id, pessoaId);
    res.json(await grupoAtualizado(id));
  } catch (error) {
    next(error);
  }
}

async function entrar(req, res, next) {
  try {
    const id = lerId(req);
    if (!(await grupoModel.existe(id))) throw new ErroApi(404, 'Grupo não encontrado.');
    if (!(await grupoModel.papel(id, req.utilizador.id))) await grupoModel.entrar(id, req.utilizador.id);
    res.json(await grupoAtualizado(id));
  } catch (error) {
    next(error);
  }
}

async function sair(req, res, next) {
  try {
    const id = lerId(req);
    const papel = await grupoModel.papel(id, req.utilizador.id);
    if (!papel) throw new ErroApi(404, 'Não estás neste grupo.');
    if (papel === 'dono') throw new ErroApi(400, 'O dono não pode sair do grupo.');
    await grupoModel.sair(id, req.utilizador.id);
    res.json(await grupoAtualizado(id));
  } catch (error) {
    next(error);
  }
}

// Só os membros ligam ou desligam o lembrete do grupo.
async function lembrete(req, res, next) {
  try {
    const id = lerId(req);
    if (!(await grupoModel.papel(id, req.utilizador.id))) throw new ErroApi(403, 'Só os membros mudam o lembrete.');
    await grupoModel.ativarLembrete(id, req.body.ativo === true);
    res.json(await grupoAtualizado(id));
  } catch (error) {
    next(error);
  }
}

function mensagemJson(m) {
  return { id: m.msg_id, texto: m.msg_texto, dataEnvio: m.msg_dt_envio, autor: pessoaJson(m) };
}

// Só os membros do grupo leem e escrevem na conversa do grupo.
async function exigirMembro(req, id) {
  if (!(await grupoModel.existe(id))) throw new ErroApi(404, 'Grupo não encontrado.');
  if (!(await grupoModel.papel(id, req.utilizador.id))) {
    throw new ErroApi(403, 'Só os membros do grupo veem a conversa.');
  }
}

async function mensagens(req, res, next) {
  try {
    const id = lerId(req);
    await exigirMembro(req, id);
    const linhas = await grupoModel.mensagens(id);
    res.json(linhas.map(mensagemJson));
  } catch (error) {
    next(error);
  }
}

async function enviarMensagem(req, res, next) {
  try {
    const id = lerId(req);
    await exigirMembro(req, id);
    const texto = typeof req.body.texto === 'string' ? req.body.texto.trim() : '';
    if (!texto) throw new ErroApi(400, 'Escreve a mensagem.');
    if (texto.length > 1000) throw new ErroApi(400, 'A mensagem pode ter no máximo 1000 caracteres.');
    await grupoModel.enviarMensagem(id, req.utilizador.id, texto);
    const linhas = await grupoModel.mensagens(id);
    res.status(201).json(linhas.map(mensagemJson));
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listar,
  criar,
  entrar,
  sair,
  adicionarMembro,
  removerMembro,
  lembrete,
  mensagens,
  enviarMensagem,
};
