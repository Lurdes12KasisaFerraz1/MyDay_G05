const router = require('express').Router();
const admin = require('../controllers/adminController');
const { autenticar, autenticacaoOpcional } = require('../middleware/autenticacao');

// Ver é livre; criar só para administradores.
router.get('/', admin.listarDesafios);
router.post('/', autenticar, admin.criarDesafio);
router.get('/atual', autenticacaoOpcional, admin.desafioAtual);
router.post('/:id/participar', autenticar, admin.participar);

module.exports = router;
