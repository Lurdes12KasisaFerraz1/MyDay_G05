const router = require('express').Router();
const { autenticar, autenticacaoOpcional } = require('../middleware/autenticacao');
const projetos = require('../controllers/projetoController');

router.get('/', autenticacaoOpcional, projetos.listar);
router.post('/', autenticar, projetos.criar);

module.exports = router;
