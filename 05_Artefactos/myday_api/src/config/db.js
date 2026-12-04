const mysql = require('mysql2/promise');

// Pool de ligações: reutiliza ligações ao MySQL em vez de abrir uma por pedido.
const pool = mysql.createPool({
  host: process.env.DB_HOST,
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  connectionLimit: 10,
  // Acentos e cedilhas (Química, Observação…) guardados e lidos corretamente.
  charset: 'utf8mb4',
  // Datas como texto ("2026-11-03 10:15:00"), sem conversões de fuso horário.
  dateStrings: true,
  // Decimal(9,6) da latitude/longitude chega como número e não como texto.
  decimalNumbers: true,
});

module.exports = pool;
