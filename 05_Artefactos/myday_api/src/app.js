const express = require('express');
const cors = require('cors');

const db = require('./config/db');
const adminRoutes = require('./routes/adminRoutes');
const desafioRoutes = require('./routes/desafioRoutes');
const authRoutes = require('./routes/authRoutes');
const disciplinaRoutes = require('./routes/disciplinaRoutes');
const notaRoutes = require('./routes/notaRoutes');
const utilizadorRoutes = require('./routes/utilizadorRoutes');
const projetoRoutes = require('./routes/projetoRoutes');
const { rotaNaoEncontrada, tratarErros } = require('./middleware/erros');

const app = express();

// CORS: a app Flutter no Chrome corre noutra porta e precisa desta permissão.
app.use(cors());
app.use(express.json());

// Confirma que a API está a correr e que chega à base de dados.
app.get('/health', async (req, res, next) => {
  try {
    const [rows] = await db.query('select count(*) as total from utilizador');
    res.json({ estado: 'ok', baseDeDados: process.env.DB_NAME, utilizadores: rows[0].total });
  } catch (error) {
    next(error);
  }
});

app.use('/auth', authRoutes);
app.use('/disciplinas', disciplinaRoutes);
app.use('/projetos', projetoRoutes);
app.use('/notas', notaRoutes);
app.use('/utilizadores', utilizadorRoutes);
app.use('/admin', adminRoutes);
app.use('/desafios', desafioRoutes);

app.use(rotaNaoEncontrada);
app.use(tratarErros);

module.exports = app;
