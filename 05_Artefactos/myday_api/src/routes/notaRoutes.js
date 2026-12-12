const router = require('express').Router();
const { autenticar, autenticacaoOpcional } = require('../middleware/autenticacao');
const notas = require('../controllers/notaController');

// Ler serve também o convidado (só vê o que é público); escrever exige sessão.
router.get('/', autenticacaoOpcional, notas.listar);
router.get('/:id', autenticacaoOpcional, notas.obter);
router.post('/', autenticar, notas.criar);
router.put('/:id', autenticar, notas.atualizar);
router.delete('/:id', autenticar, notas.apagar);

router.post('/:id/ficheiros', autenticar, notas.adicionarFicheiro);
router.delete('/:id/ficheiros/:tipo', autenticar, notas.apagarFicheiro);
router.delete('/:id/fotos/:fotoId', autenticar, notas.apagarFoto);
router.post('/:id/comentarios', autenticar, notas.comentar);
router.delete('/:id/comentarios/:comentarioId', autenticar, notas.apagarComentario);
router.put('/:id/favorito', autenticar, notas.favoritar);
router.delete('/:id/favorito', autenticar, notas.desfavoritar);

module.exports = router;
