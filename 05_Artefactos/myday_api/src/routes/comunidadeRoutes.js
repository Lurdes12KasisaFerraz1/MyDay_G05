const router = require('express').Router();
const { autenticacaoOpcional } = require('../middleware/autenticacao');
const notas = require('../controllers/notaController');

// GET /comunidade?feed=seguir|descobrir|grupos&q=texto
router.get('/', autenticacaoOpcional, notas.comunidade);

module.exports = router;
