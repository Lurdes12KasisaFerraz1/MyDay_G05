const router = require('express').Router();
const { autenticar } = require('../middleware/autenticacao');
const disciplinas = require('../controllers/disciplinaController');

router.get('/', disciplinas.listar);
router.post('/', autenticar, disciplinas.criar);
router.delete('/:id', autenticar, disciplinas.apagar);

module.exports = router;
