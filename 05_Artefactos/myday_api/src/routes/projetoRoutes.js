const router = require('express').Router();
const projetos = require('../controllers/projetoController');

router.get('/', projetos.listar);
router.post('/', projetos.criar);

module.exports = router;
