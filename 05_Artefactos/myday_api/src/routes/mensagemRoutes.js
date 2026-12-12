const router = require('express').Router();
const mensagens = require('../controllers/mensagemController');
const { autenticar } = require('../middleware/autenticacao');

router.get('/', autenticar, mensagens.listar);
router.post('/', autenticar, mensagens.enviar);
router.patch('/lidas/:contactoId', autenticar, mensagens.marcarLidas);
router.delete('/:id', autenticar, mensagens.apagar);

module.exports = router;
