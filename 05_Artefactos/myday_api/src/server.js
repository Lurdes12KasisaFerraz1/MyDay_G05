require('dotenv').config();

const app = require('./app');

const porta = Number(process.env.PORT) || 3000;

app.listen(porta, () => {
  console.log(`API do MyDay a correr em http://localhost:${porta}`);
  console.log(`Teste rápido: http://localhost:${porta}/health`);
});
