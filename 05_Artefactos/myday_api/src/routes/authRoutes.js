const router = require('express').Router();
const auth = require('../controllers/authController');
const { autenticar } = require('../middleware/autenticacao');

router.post('/login', auth.login);
router.post('/registo', auth.registo);
router.get('/eu', autenticar, auth.eu);
router.delete('/eu', autenticar, auth.apagarConta);
router.post('/recuperar', auth.pedirRecuperacao);
router.post('/recuperar/confirmar', auth.confirmarRecuperacao);

module.exports = router;
