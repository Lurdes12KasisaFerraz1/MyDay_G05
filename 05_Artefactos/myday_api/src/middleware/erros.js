/// Erro previsto, com o código HTTP a devolver (400, 404...).
class ErroApi extends Error {
  constructor(status, mensagem) {
    super(mensagem);
    this.status = status;
  }
}

function rotaNaoEncontrada(req, res) {
  res.status(404).json({ erro: `Rota não encontrada: ${req.method} ${req.originalUrl}` });
}

// Último middleware: transforma qualquer erro numa resposta JSON.
// eslint-disable-next-line no-unused-vars
function tratarErros(error, req, res, next) {
  if (error instanceof ErroApi) {
    return res.status(error.status).json({ erro: error.message });
  }
  if (error.type === 'entity.parse.failed') {
    return res.status(400).json({ erro: 'O corpo do pedido não é JSON válido.' });
  }
  if (error.code === 'ECONNREFUSED' || error.code === 'ER_ACCESS_DENIED_ERROR' || error.code === 'ER_BAD_DB_ERROR') {
    console.error('Sem ligação à base de dados:', error.code);
    return res.status(503).json({ erro: 'A base de dados não está disponível.' });
  }
  console.error(error);
  return res.status(500).json({ erro: 'Erro interno do servidor.' });
}

module.exports = { ErroApi, rotaNaoEncontrada, tratarErros };
