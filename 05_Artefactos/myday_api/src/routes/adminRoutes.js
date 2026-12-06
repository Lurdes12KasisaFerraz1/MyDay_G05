const router = require('express').Router();
const admin = require('../controllers/adminController');
const { autenticar } = require('../middleware/autenticacao');

router.get('/resumo', autenticar, admin.resumo);

module.exports = router;
