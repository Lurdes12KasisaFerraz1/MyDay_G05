const fs = require('fs');
const path = require('path');

// Pasta da API (as fotos ficam em uploads/fotos, como em uti_foto).
const RAIZ = path.join(__dirname, '..', '..');

// uti_foto guarda o caminho do ficheiro (ex.: uploads/fotos/diogomartins.jpg).
// Só devolvemos o endereço se o ficheiro existir; senão a app mostra as iniciais.
function fotoUrl(caminho) {
  if (!caminho) return null;
  const relativo = path.normalize(caminho).replace(/^([/\\])+/, '');
  if (relativo.startsWith('..') || !relativo.startsWith('uploads')) return null;
  return fs.existsSync(path.join(RAIZ, relativo)) ? `/${relativo.split(path.sep).join('/')}` : null;
}

// Dados públicos de uma pessoa. "prefixo" serve para consultas com várias
// pessoas na mesma linha (ex.: autor_nome, autor_foto).
function pessoaJson(linha, prefixo = '') {
  const campo = (nome) => linha[`${prefixo}${nome}`];
  return {
    id: campo('uti_id'),
    nome: campo('uti_name'),
    foto: fotoUrl(campo('uti_foto')),
    curso: campo('uti_curso') ?? null,
    instituicao: campo('uti_instituicao') ?? null,
  };
}

module.exports = { RAIZ, fotoUrl, pessoaJson };
