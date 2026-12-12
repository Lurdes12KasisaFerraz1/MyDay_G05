const router = require('express').Router();
const grupos = require('../controllers/grupoController');
const { autenticar } = require('../middleware/autenticacao');

router.get('/', autenticar, grupos.listar);
router.post('/', autenticar, grupos.criar);
router.put('/:id', autenticar, grupos.atualizar);
router.delete('/:id', autenticar, grupos.apagar);
router.post('/:id/membros', autenticar, grupos.entrar);
router.delete('/:id/membros', autenticar, grupos.sair);
router.post('/:id/membros/:utilizadorId', autenticar, grupos.adicionarMembro);
router.delete('/:id/membros/:utilizadorId', autenticar, grupos.removerMembro);
router.patch('/:id/lembrete', autenticar, grupos.lembrete);
router.get('/:id/mensagens', autenticar, grupos.mensagens);
router.post('/:id/mensagens', autenticar, grupos.enviarMensagem);
router.delete('/:id/mensagens/:mensagemId', autenticar, grupos.apagarMensagem);

module.exports = router;
