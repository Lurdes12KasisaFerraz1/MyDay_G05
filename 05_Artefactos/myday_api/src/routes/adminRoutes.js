const router = require('express').Router();
const admin = require('../controllers/adminController');
const { autenticar } = require('../middleware/autenticacao');

router.get('/resumo', autenticar, admin.resumo);
router.get('/publicacoes', autenticar, admin.publicacoes);
router.get('/estatisticas/seguidores', autenticar, admin.estatisticaSeguidores);

module.exports = router;
