const router = require('express').Router();
const { autenticar, autenticacaoOpcional } = require('../middleware/autenticacao');
const projetos = require('../controllers/projetoController');

router.get('/', autenticacaoOpcional, projetos.listar);
router.post('/', autenticar, projetos.criar);
router.get('/:id', autenticacaoOpcional, projetos.obter);
router.put('/:id', autenticar, projetos.atualizar);
router.delete('/:id', autenticar, projetos.apagar);
router.put('/:id/capa', autenticar, projetos.mudarCapa);

module.exports = router;
