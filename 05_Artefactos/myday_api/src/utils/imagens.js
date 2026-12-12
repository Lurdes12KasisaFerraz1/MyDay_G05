const fs = require('fs');
const path = require('path');
const { ErroApi } = require('../middleware/erros');
const { RAIZ } = require('./pessoas');

const EXTENSOES_IMAGEM = ['jpg', 'jpeg', 'png', 'webp', 'heic'];
const TAMANHO_MAXIMO = 5 * 1024 * 1024; // 5 MB

// Guarda uma imagem enviada pela app em base64 na pasta uploads/<pasta>/.
// Devolve o caminho (ex.: uploads/capas/3/1733912345678.jpg) e o tamanho.
function guardarImagem(pasta, extensao, conteudoBase64) {
  const tipo = String(extensao ?? '').toLowerCase();
  if (!EXTENSOES_IMAGEM.includes(tipo)) {
    throw new ErroApi(400, `A imagem tem de ser: ${EXTENSOES_IMAGEM.join(', ')}.`);
  }
  const conteudo = Buffer.from(String(conteudoBase64 ?? ''), 'base64');
  if (conteudo.length === 0) throw new ErroApi(400, 'O ficheiro está vazio.');
  if (conteudo.length > TAMANHO_MAXIMO) throw new ErroApi(400, 'A imagem tem no máximo 5 MB.');

  const caminhoPasta = path.join(RAIZ, 'uploads', pasta);
  fs.mkdirSync(caminhoPasta, { recursive: true });
  const nome = `${Date.now()}.${tipo}`;
  fs.writeFileSync(path.join(caminhoPasta, nome), conteudo);
  return { caminho: `uploads/${pasta}/${nome}`, tamanho: conteudo.length };
}

module.exports = { guardarImagem };
