const router = require('express').Router();
const projetos = require('../controllers/projetoController');

router.get('/', projetos.listar);

module.exports = router;
