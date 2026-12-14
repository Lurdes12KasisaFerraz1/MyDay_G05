const mensagemModel = require('../models/mensagemModel');
const utilizadorModel = require('../models/utilizadorModel');
const { ErroApi } = require('../middleware/erros');
const { pessoaJson } = require('../utils/pessoas');

function paraJson(m) {
  return {
    id: m.msg_id,
    remetenteId: m.msg_remetente_uti_id,
    destinatarioId: m.msg_destinatario_uti_id,
    texto: m.msg_texto,
    dataEnvio: m.msg_dt_envio,
    dataLeitura: m.msg_dt_leitura,
    contacto: pessoaJson(m),
  };
}

async function listar(req, res, next) {
  try {
    const mensagens = await mensagemModel.doUtilizador(req.utilizador.id);
    res.json(mensagens.map(paraJson));
  } catch (error) {
    next(error);
  }
}

async function enviar(req, res, next) {
  try {
    const destinatarioId = Number(req.body.destinatarioId);
    const texto = typeof req.body.texto === 'string' ? req.body.texto.trim() : '';
    if (!texto) throw new ErroApi(400, 'Escreve a mensagem.');
    if (texto.length > 1000) throw new ErroApi(400, 'A mensagem pode ter no máximo 1000 caracteres.');
    if (!Number.isInteger(destinatarioId) || destinatarioId === req.utilizador.id
        || !(await utilizadorModel.existe(destinatarioId))) {
      throw new ErroApi(400, 'Escolhe para quem é a mensagem.');
    }
    await mensagemModel.enviar(req.utilizador.id, destinatarioId, texto);
    const mensagens = await mensagemModel.doUtilizador(req.utilizador.id);
    res.status(201).json(mensagens.map(paraJson));
  } catch (error) {
    next(error);
  }
}

// Marca como lidas as mensagens recebidas de um contacto.
async function marcarLidas(req, res, next) {
  try {
    const contactoId = Number(req.params.contactoId);
    if (!Number.isInteger(contactoId)) throw new ErroApi(400, 'Contacto inválido.');
    await mensagemModel.marcarLidas(req.utilizador.id, contactoId);
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

// DELETE /mensagens/:id — quem enviou a mensagem apaga-a (sai para os dois).
// Devolve as conversas atualizadas.
async function apagar(req, res, next) {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
    const mensagem = await mensagemModel.obter(id);
    if (!mensagem) throw new ErroApi(404, 'Mensagem não encontrada.');
    if (mensagem.msg_remetente_uti_id !== req.utilizador.id) {
      throw new ErroApi(403, 'Só podes apagar as mensagens que enviaste.');
    }
    await mensagemModel.apagar(id);
    const mensagens = await mensagemModel.doUtilizador(req.utilizador.id);
    res.json(mensagens.map(paraJson));
  } catch (error) {
    next(error);
  }
}

module.exports = { listar, enviar, marcarLidas, apagar };
