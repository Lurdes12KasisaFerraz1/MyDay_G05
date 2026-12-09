const router = require('express').Router();
const grupos = require('../controllers/grupoController');
const { autenticar } = require('../middleware/autenticacao');

router.get('/', autenticar, grupos.listar);
router.post('/:id/membros', autenticar, grupos.entrar);
router.delete('/:id/membros', autenticar, grupos.sair);
router.patch('/:id/lembrete', autenticar, grupos.lembrete);
router.get('/:id/mensagens', autenticar, grupos.mensagens);
router.post('/:id/mensagens', autenticar, grupos.enviarMensagem);

module.exports = router;
