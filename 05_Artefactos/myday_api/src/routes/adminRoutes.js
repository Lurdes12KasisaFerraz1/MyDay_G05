const router = require('express').Router();
const admin = require('../controllers/adminController');
const { autenticar } = require('../middleware/autenticacao');

router.get('/resumo', autenticar, admin.resumo);
router.get('/publicacoes', autenticar, admin.publicacoes);

module.exports = router;
