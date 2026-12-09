const grupoModel = require('../models/grupoModel');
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

module.exports = { listar, entrar, sair, lembrete, mensagens, enviarMensagem };
