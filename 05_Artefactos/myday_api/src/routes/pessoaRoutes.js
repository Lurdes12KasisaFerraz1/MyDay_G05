const router = require('express').Router();
const pessoas = require('../controllers/pessoaController');
const { autenticar } = require('../middleware/autenticacao');

router.get('/', autenticar, pessoas.listar);
router.get('/:id', autenticar, pessoas.perfil);
router.put('/:id/seguir', autenticar, pessoas.seguir);
router.delete('/:id/seguir', autenticar, pessoas.deixarDeSeguir);

module.exports = router;
