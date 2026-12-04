const router = require('express').Router();
const notas = require('../controllers/notaController');

router.get('/', notas.listar);
router.get('/:id', notas.obter);
router.post('/', notas.criar);
router.put('/:id', notas.atualizar);
router.delete('/:id', notas.apagar);

module.exports = router;
