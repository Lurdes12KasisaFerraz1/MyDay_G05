const fs = require('fs');
const path = require('path');
const notaModel = require('../models/notaModel');
const projetoModel = require('../models/projetoModel');
const { ErroApi } = require('../middleware/erros');
const { pessoaJson, RAIZ } = require('../utils/pessoas');

const VISIBILIDADES = ['privado', 'amigos', 'publico'];

// Converte uma linha da tabela nota no JSON que a app recebe.
function paraJson(linha) {
  return {
    id: linha.nta_id,
    projetoId: linha.nta_prj_id,
    titulo: linha.nta_titulo,
    texto: linha.nta_texto ?? '',
    latitude: linha.nta_latitude,
    longitude: linha.nta_longitude,
    local: linha.nta_local,
    visibilidade: linha.nta_visibilidade,
    data: linha.nta_dt_nota,
    projeto: linha.projeto,
    disciplina: linha.disciplina,
    tags: linha.tags ? linha.tags.split(',') : [],
    autor: pessoaJson(linha),
    favoritos: Number(linha.favoritos ?? 0),
    numComentarios: Number(linha.num_comentarios ?? 0),
    favorito: Boolean(linha.favorito),
    fotos: fotosDaNota(linha.fotos),
    video: linha.video ? `/${linha.video}` : null,
    audio: linha.audio ? `/${linha.audio}` : null,
  };
}

// Uma imagem da app (assets/...) vai tal como está; um ficheiro enviado vai
// como endereço da API (/uploads/notas/...).
function fotoDaNota(caminho) {
  return caminho.startsWith('assets/') ? caminho : `/${caminho}`;
}

// As fotos vêm da base de dados como "12|uploads/...,15|assets/...".
function fotosDaNota(texto) {
  if (!texto) return [];
  return texto.split(',').map((parte) => {
    const [id, caminho] = parte.split('|');
    return { id: Number(id), caminho: fotoDaNota(caminho) };
  });
}

const MAXIMO_FOTOS = 5;

// Tipos de ficheiro aceites e as extensões de cada um.
const EXTENSOES = {
  foto: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
  video: ['mp4', 'mov'],
  audio: ['m4a', 'mp3', 'aac', 'wav'],
};
const TAMANHO_MAXIMO = 20 * 1024 * 1024; // 20 MB (um vídeo curto)

function comentarioJson(c) {
  return { id: c.com_id, texto: c.com_texto, data: c.com_dt_criacao, autor: pessoaJson(c) };
}

// Só o dono do projeto (ou um administrador) escreve nas notas desse projeto.
async function exigirDono(req, projetoId) {
  const projeto = await projetoModel.obter(projetoId);
  if (!projeto) throw new ErroApi(400, 'O projeto indicado não existe.');
  if (projeto.prj_uti_id !== req.utilizador.id && !req.utilizador.admin) {
    throw new ErroApi(403, 'Só podes alterar registos dos teus projetos.');
  }
}

function lerId(req) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new ErroApi(400, 'O id tem de ser um número inteiro positivo.');
  return id;
}

// Valida o corpo do pedido e devolve só os campos que a tabela aceita.
function validar(body) {
  const titulo = typeof body.titulo === 'string' ? body.titulo.trim() : '';
  if (!titulo) throw new ErroApi(400, 'O título é obrigatório.');
  if (titulo.length > 150) throw new ErroApi(400, 'O título tem no máximo 150 caracteres.');

  const visibilidade = body.visibilidade ?? 'privado';
  if (!VISIBILIDADES.includes(visibilidade)) {
    throw new ErroApi(400, `A visibilidade tem de ser: ${VISIBILIDADES.join(', ')}.`);
  }

  const local = typeof body.local === 'string' && body.local.trim() ? body.local.trim() : null;
  if (local && local.length > 150) throw new ErroApi(400, 'O local tem no máximo 150 caracteres.');

  // Tags sem "#", sem repetidas e com no máximo 50 caracteres (tag_nome).
  const tags = Array.isArray(body.tags)
    ? [...new Set(body.tags.map((tag) => String(tag).replace(/#/g, '').trim().toLowerCase()).filter(Boolean))]
    : [];
  if (tags.some((tag) => tag.length > 50)) throw new ErroApi(400, 'Cada tag tem no máximo 50 caracteres.');

  return {
    titulo,
    tags,
    texto: typeof body.texto === 'string' ? body.texto.trim() : '',
    local,
    visibilidade,
    latitude: typeof body.latitude === 'number' ? body.latitude : null,
    longitude: typeof body.longitude === 'number' ? body.longitude : null,
  };
}

async function listar(req, res, next) {
  try {
    const projetoId = req.query.projeto ? Number(req.query.projeto) : null;
    const notas = await notaModel.listar({ projetoId, quem: req.utilizador });
    res.json(notas.map(paraJson));
  } catch (error) {
    next(error);
  }
}

// Só se vê uma nota que se pode ver (senão é como se não existisse).
async function notaVisivel(req) {
  const id = lerId(req);
  const nota = await notaModel.obter(id, req.utilizador);
  if (!nota) throw new ErroApi(404, 'Nota não encontrada.');
  return nota;
}

async function obter(req, res, next) {
  try {
    const nota = await notaVisivel(req);
    const comentarios = await notaModel.comentarios(nota.nta_id);
    res.json({ ...paraJson(nota), comentarios: comentarios.map(comentarioJson) });
  } catch (error) {
    next(error);
  }
}

const FEEDS = ['seguir', 'descobrir', 'grupos'];

async function comunidade(req, res, next) {
  try {
    const feed = FEEDS.includes(req.query.feed) ? req.query.feed : 'seguir';
    const pesquisa = typeof req.query.q === 'string' ? req.query.q.trim().slice(0, 100) : '';
    const notas = await notaModel.comunidade({ quem: req.utilizador, feed, pesquisa });
    res.json(notas.map(paraJson));
  } catch (error) {
    next(error);
  }
}

async function comentar(req, res, next) {
  try {
    const nota = await notaVisivel(req);
    const texto = typeof req.body.texto === 'string' ? req.body.texto.trim() : '';
    if (!texto) throw new ErroApi(400, 'Escreve o comentário.');
    if (texto.length > 1000) throw new ErroApi(400, 'O comentário tem no máximo 1000 caracteres.');

    await notaModel.comentar({
      notaId: nota.nta_id,
      projetoId: nota.nta_prj_id,
      utilizadorId: req.utilizador.id,
      texto,
    });
    const comentarios = await notaModel.comentarios(nota.nta_id);
    res.status(201).json(comentarios.map(comentarioJson));
  } catch (error) {
    next(error);
  }
}

// DELETE /notas/:id/comentarios/:comentarioId — apaga um comentário. Pode
// apagá-lo quem o escreveu, o dono do projeto da nota ou um administrador.
// Devolve os comentários que ficam.
async function apagarComentario(req, res, next) {
  try {
    const nota = await notaVisivel(req);
    const comentarioId = Number(req.params.comentarioId);
    if (!Number.isInteger(comentarioId) || comentarioId <= 0) {
      throw new ErroApi(400, 'O id do comentário tem de ser um número inteiro positivo.');
    }
    const comentario = await notaModel.comentario(nota.nta_id, comentarioId);
    if (!comentario) throw new ErroApi(404, 'Comentário não encontrado.');
    const projeto = await projetoModel.obter(nota.nta_prj_id);
    const podeApagar = comentario.autor_id === req.utilizador.id
      || projeto.prj_uti_id === req.utilizador.id
      || req.utilizador.admin;
    if (!podeApagar) throw new ErroApi(403, 'Só quem escreveu o comentário ou o dono do registo o pode apagar.');
    await notaModel.apagarComentario(comentarioId);
    const comentarios = await notaModel.comentarios(nota.nta_id);
    res.json(comentarios.map(comentarioJson));
  } catch (error) {
    next(error);
  }
}

// PUT marca como favorito e DELETE tira; ambos devolvem a nota atualizada.
function favorito(marcar) {
  return async (req, res, next) => {
    try {
      const nota = await notaVisivel(req);
      if (marcar) await notaModel.favoritar(nota.nta_id, req.utilizador.id);
      else await notaModel.desfavoritar(nota.nta_id, req.utilizador.id);
      res.json(paraJson(await notaModel.obter(nota.nta_id, req.utilizador)));
    } catch (error) {
      next(error);
    }
  };
}

// Junta um ficheiro a uma nota. Pode ser uma das imagens da app
// ({ tipo: 'foto', caminho: 'assets/images/...' }) ou um ficheiro enviado em
// base64 ({ tipo, extensao, conteudo }), que fica em uploads/notas/<id>/.
async function adicionarFicheiro(req, res, next) {
  try {
    const id = lerId(req);
    const nota = await notaModel.obter(id);
    if (!nota) throw new ErroApi(404, 'Nota não encontrada.');
    await exigirDono(req, nota.nta_prj_id);

    const tipo = req.body.tipo;
    if (!EXTENSOES[tipo]) throw new ErroApi(400, 'O tipo tem de ser: foto, video ou audio.');
    if (tipo === 'foto' && (await notaModel.contarFotos(id)) >= MAXIMO_FOTOS) {
      throw new ErroApi(400, `Cada registo tem no máximo ${MAXIMO_FOTOS} fotografias.`);
    }

    let caminho;
    let tamanho = 0;
    if (typeof req.body.caminho === 'string') {
      if (tipo !== 'foto' || !req.body.caminho.startsWith('assets/images/')) {
        throw new ErroApi(400, 'O caminho tem de ser uma das imagens da app.');
      }
      caminho = req.body.caminho;
    } else {
      const extensao = String(req.body.extensao ?? '').toLowerCase();
      if (!EXTENSOES[tipo].includes(extensao)) {
        throw new ErroApi(400, `Para ${tipo}, a extensão tem de ser: ${EXTENSOES[tipo].join(', ')}.`);
      }
      const conteudo = Buffer.from(String(req.body.conteudo ?? ''), 'base64');
      if (conteudo.length === 0) throw new ErroApi(400, 'O ficheiro está vazio.');
      if (conteudo.length > TAMANHO_MAXIMO) throw new ErroApi(400, 'O ficheiro tem no máximo 20 MB.');

      const pasta = path.join('uploads', 'notas', String(id));
      fs.mkdirSync(path.join(RAIZ, pasta), { recursive: true });
      const nome = `${Date.now()}.${extensao}`;
      fs.writeFileSync(path.join(RAIZ, pasta, nome), conteudo);
      caminho = `uploads/notas/${id}/${nome}`;
      tamanho = conteudo.length;
    }

    // Fotos juntam-se (até 5); o vídeo e o áudio novos substituem os antigos.
    if (tipo !== 'foto') {
      const antigos = await notaModel.apagarFicheiros(id, tipo);
      for (const antigo of antigos) {
        if (antigo.startsWith('uploads/')) fs.rmSync(path.join(RAIZ, antigo), { force: true });
      }
    }
    await notaModel.guardarFicheiro({ notaId: id, projetoId: nota.nta_prj_id, tipo, caminho, tamanho });
    res.status(201).json(paraJson(await notaModel.obter(id, req.utilizador)));
  } catch (error) {
    next(error);
  }
}

// Tira um ficheiro da nota (ex.: DELETE /notas/7/ficheiros/audio).
async function apagarFicheiro(req, res, next) {
  try {
    const id = lerId(req);
    const nota = await notaModel.obter(id);
    if (!nota) throw new ErroApi(404, 'Nota não encontrada.');
    await exigirDono(req, nota.nta_prj_id);
    if (!EXTENSOES[req.params.tipo]) throw new ErroApi(400, 'O tipo tem de ser: foto, video ou audio.');

    const caminhos = await notaModel.apagarFicheiros(id, req.params.tipo);
    for (const caminho of caminhos) {
      if (caminho.startsWith('uploads/')) fs.rmSync(path.join(RAIZ, caminho), { force: true });
    }
    res.json(paraJson(await notaModel.obter(id, req.utilizador)));
  } catch (error) {
    next(error);
  }
}

// Tira uma foto da nota (DELETE /notas/:id/fotos/:fotoId).
async function apagarFoto(req, res, next) {
  try {
    const id = lerId(req);
    const nota = await notaModel.obter(id);
    if (!nota) throw new ErroApi(404, 'Nota não encontrada.');
    await exigirDono(req, nota.nta_prj_id);

    const caminho = await notaModel.apagarFoto(id, Number(req.params.fotoId));
    if (!caminho) throw new ErroApi(404, 'Foto não encontrada.');
    if (caminho.startsWith('uploads/')) fs.rmSync(path.join(RAIZ, caminho), { force: true });
    res.json(paraJson(await notaModel.obter(id, req.utilizador)));
  } catch (error) {
    next(error);
  }
}

async function criar(req, res, next) {
  try {
    const dados = validar(req.body);
    const projetoId = Number(req.body.projetoId);
    if (!Number.isInteger(projetoId)) throw new ErroApi(400, 'O projeto indicado não existe.');
    await exigirDono(req, projetoId);

    const nota = await notaModel.criar({ ...dados, projetoId });
    res.status(201).json(paraJson(nota));
  } catch (error) {
    next(error);
  }
}

async function atualizar(req, res, next) {
  try {
    const id = lerId(req);
    const atual = await notaModel.obter(id);
    if (!atual) throw new ErroApi(404, 'Nota não encontrada.');
    await exigirDono(req, atual.nta_prj_id);
    const dados = validar(req.body);

    // O que não vem no pedido fica como estava (projeto, tags e posição GPS).
    const projetoId = req.body.projetoId === undefined ? atual.nta_prj_id : Number(req.body.projetoId);
    if (projetoId !== atual.nta_prj_id) await exigirDono(req, projetoId);
    if (!Array.isArray(req.body.tags)) dados.tags = atual.tags ? atual.tags.split(',') : [];
    if (req.body.latitude === undefined) {
      dados.latitude = atual.nta_latitude;
      dados.longitude = atual.nta_longitude;
    }

    const nota = await notaModel.atualizar(id, { ...dados, projetoId });
    res.json(paraJson(nota));
  } catch (error) {
    next(error);
  }
}

async function apagar(req, res, next) {
  try {
    const id = lerId(req);
    const atual = await notaModel.obter(id);
    if (!atual) throw new ErroApi(404, 'Nota não encontrada.');
    await exigirDono(req, atual.nta_prj_id);
    await notaModel.apagar(id);
    // Os ficheiros enviados para esta nota também saem do disco.
    fs.rmSync(path.join(RAIZ, 'uploads', 'notas', String(id)), { recursive: true, force: true });
    res.status(204).end();
  } catch (error) {
    next(error);
  }
}

module.exports = {
  adicionarFicheiro,
  apagarFicheiro,
  apagarFoto,
  listar,
  obter,
  comunidade,
  comentar,
  apagarComentario,
  favoritar: favorito(true),
  desfavoritar: favorito(false),
  criar,
  atualizar,
  apagar,
};
