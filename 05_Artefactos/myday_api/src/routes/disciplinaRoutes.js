const router = require('express').Router();
const disciplinas = require('../controllers/disciplinaController');

router.get('/', disciplinas.listar);

module.exports = router;
