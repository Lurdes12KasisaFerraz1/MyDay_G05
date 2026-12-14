// Volta a ligar à base de dados as fotos, vídeos e áudios que estão na pasta
// uploads. Serve para depois de correr outra vez o 01_create.sql e o
// 02_inserts.sql: os ficheiros continuam na pasta, mas a tabela ficheiro e a
// coluna uti_foto voltam aos dados de exemplo.
//
// Corre-se uma vez, com a API parada:  npm run recuperar
//
// - uploads/notas/<id>/  -> fotos, vídeo e áudio da nota <id>
// - uploads/capas/<id>/  -> capa do projeto <id> (conta a mais recente)
// - uploads/perfis/<id>/ -> foto de perfil do utilizador <id>
// Se a nota, o projeto ou o utilizador já não existir, a pasta é ignorada.
require('dotenv').config();
const fs = require('fs');
const path = require('path');
const db = require('./config/db');

const RAIZ = path.join(__dirname, '..');
const TIPOS = {
  foto: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
  video: ['mp4', 'mov'],
  audio: ['m4a', 'mp3', 'aac', 'wav'],
};
const MAXIMO_FOTOS = 5;

// Tipo do ficheiro pela extensão (foto, video ou audio).
function tipoDe(nome) {
  const extensao = path.extname(nome).slice(1).toLowerCase();
  return Object.keys(TIPOS).find((tipo) => TIPOS[tipo].includes(extensao));
}

// Pastas uploads/<pasta>/<id>/ e os ficheiros de cada uma, do mais antigo para
// o mais recente (o nome do ficheiro é a hora em que foi enviado).
function pastas(pasta) {
  const raiz = path.join(RAIZ, 'uploads', pasta);
  if (!fs.existsSync(raiz)) return [];
  return fs.readdirSync(raiz)
    .filter((id) => /^\d+$/.test(id))
    .map((id) => ({ id: Number(id), ficheiros: fs.readdirSync(path.join(raiz, id)).sort() }))
    .filter((item) => item.ficheiros.length > 0);
}

// Data de envio a partir do nome (ex.: 1733912345678.jpg).
function dataDe(nome) {
  const ms = Number(path.parse(nome).name);
  const data = Number.isFinite(ms) && ms > 0 ? new Date(ms) : new Date();
  return data.toISOString().slice(0, 19).replace('T', ' ');
}

function tamanhoDe(caminho) {
  return fs.statSync(path.join(RAIZ, caminho)).size;
}

async function recuperarNotas() {
  let total = 0;
  for (const { id, ficheiros } of pastas('notas')) {
    const [notas] = await db.query('select nta_prj_id from nota where nta_id = ?', [id]);
    if (notas.length === 0) {
      console.log(`Nota ${id}: já não existe, ignorada.`);
      continue;
    }
    const projetoId = notas[0].nta_prj_id;

    // Fotos: as últimas 5; vídeo e áudio: só o mais recente.
    const fotos = ficheiros.filter((nome) => tipoDe(nome) === 'foto').slice(-MAXIMO_FOTOS);
    const video = ficheiros.filter((nome) => tipoDe(nome) === 'video').slice(-1);
    const audio = ficheiros.filter((nome) => tipoDe(nome) === 'audio').slice(-1);

    // As fotos enviadas substituem as imagens de exemplo da nota.
    if (fotos.length > 0) {
      await db.query(
        "delete from ficheiro where fic_nta_id = ? and fic_tipo = 'foto' and fic_caminho like 'assets/images/%'",
        [id],
      );
    }
    for (const nome of [...fotos, ...video, ...audio]) {
      const caminho = `uploads/notas/${id}/${nome}`;
      const tipo = tipoDe(nome);
      const [existe] = await db.query('select fic_id from ficheiro where fic_caminho = ?', [caminho]);
      if (existe.length > 0) continue;
      if (tipo !== 'foto') {
        await db.query('delete from ficheiro where fic_nta_id = ? and fic_tipo = ?', [id, tipo]);
      }
      await db.query(
        `insert into ficheiro (fic_prj_id, fic_nta_id, fic_tipo, fic_caminho, fic_tamanho, fic_dt_envio)
         values (?, ?, ?, ?, ?, ?)`,
        [projetoId, id, tipo, caminho, tamanhoDe(caminho), dataDe(nome)],
      );
      total++;
    }
  }
  console.log(`Notas: ${total} ficheiros ligados outra vez.`);
}

async function recuperarCapas() {
  let total = 0;
  for (const { id, ficheiros } of pastas('capas')) {
    const [projetos] = await db.query('select prj_id from projeto where prj_id = ?', [id]);
    if (projetos.length === 0) {
      console.log(`Projeto ${id}: já não existe, ignorado.`);
      continue;
    }
    const nome = ficheiros[ficheiros.length - 1];
    const caminho = `uploads/capas/${id}/${nome}`;
    const [existe] = await db.query('select fic_id from ficheiro where fic_caminho = ?', [caminho]);
    if (existe.length > 0) continue;
    await db.query(
      `insert into ficheiro (fic_prj_id, fic_tipo, fic_caminho, fic_tamanho, fic_dt_envio)
       values (?, 'capa', ?, ?, now())`,
      [id, caminho, tamanhoDe(caminho)],
    );
    total++;
  }
  console.log(`Capas: ${total} projetos com a capa outra vez.`);
}

async function recuperarPerfis() {
  let total = 0;
  for (const { id, ficheiros } of pastas('perfis')) {
    const caminho = `uploads/perfis/${id}/${ficheiros[ficheiros.length - 1]}`;
    const [result] = await db.query('update utilizador set uti_foto = ? where uti_id = ?', [caminho, id]);
    if (result.affectedRows > 0) total++;
    else console.log(`Utilizador ${id}: já não existe, ignorado.`);
  }
  console.log(`Perfis: ${total} fotos de perfil outra vez.`);
}

async function main() {
  try {
    await recuperarNotas();
    await recuperarCapas();
    await recuperarPerfis();
  } catch (error) {
    console.error('Erro:', error.message);
    process.exitCode = 1;
  } finally {
    await db.end();
  }
}

main();
