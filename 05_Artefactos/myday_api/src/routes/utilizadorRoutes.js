const router = require('express').Router();
const utilizadores = require('../controllers/utilizadorController');
const { autenticar } = require('../middleware/autenticacao');

// Só para administradores (confirmado no controller).
router.get('/', autenticar, utilizadores.listar);
router.patch('/:id/desbloquear', autenticar, utilizadores.desbloquear);

module.exports = router;
