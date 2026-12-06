const router = require('express').Router();
const { autenticar } = require('../middleware/autenticacao');
const projetos = require('../controllers/projetoController');

router.get('/', projetos.listar);
router.post('/', autenticar, projetos.criar);

module.exports = router;
