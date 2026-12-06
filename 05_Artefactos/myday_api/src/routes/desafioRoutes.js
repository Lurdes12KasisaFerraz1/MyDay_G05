const router = require('express').Router();
const admin = require('../controllers/adminController');
const { autenticar } = require('../middleware/autenticacao');

// Ver é livre; criar só para administradores.
router.get('/', admin.listarDesafios);
router.post('/', autenticar, admin.criarDesafio);

module.exports = router;
