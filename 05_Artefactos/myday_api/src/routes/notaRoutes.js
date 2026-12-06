const router = require('express').Router();
const { autenticar } = require('../middleware/autenticacao');
const notas = require('../controllers/notaController');

router.get('/', notas.listar);
router.get('/:id', notas.obter);
// Ler é livre; escrever exige sessão iniciada.
router.post('/', autenticar, notas.criar);
router.put('/:id', autenticar, notas.atualizar);
router.delete('/:id', autenticar, notas.apagar);

module.exports = router;
