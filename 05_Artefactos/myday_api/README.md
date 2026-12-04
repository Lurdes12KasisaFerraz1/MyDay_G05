# MyDay – API

API REST do MyDay em **Node.js + Express**, ligada à base de dados **MySQL `myday`**.
Segue o padrão MVC, como a app:

```
src/
├── server.js          arranque (lê o .env e abre a porta)
├── app.js             Express, rotas e tratamento de erros
├── config/db.js       ligação ao MySQL (pool do mysql2)
├── models/            consultas SQL (junções feitas no WHERE)
├── controllers/       validação e respostas JSON
├── routes/            ligação entre URL e controller
└── middleware/erros.js
```

Os scripts da base de dados estão em `04_Documentacao_Tecnica/sql/` (`01_create.sql` e `02_inserts.sql`).

## Como correr

1. **Base de dados.** No MySQL Workbench, abre e executa `01_create.sql` e depois `02_inserts.sql`.
2. **Instalar as dependências**, só na primeira vez:
   ```
   cd 05_Artefactos/myday_api
   npm install
   ```
3. **Configurar a ligação.** Copia `.env.example` para `.env` e põe a palavra-passe do teu MySQL:
   ```
   copy .env.example .env
   ```
   O `.env` não vai para o GitHub.
4. **Arrancar a API:**
   ```
   npm run dev
   ```
5. **Testar no browser:** http://localhost:3000/health deve mostrar
   `{"estado":"ok","baseDeDados":"myday","utilizadores":15}`.

## Rotas

| Método | Rota | O que faz | Respostas |
| --- | --- | --- | --- |
| GET | `/health` | Confirma a ligação à BD | 200, 503 |
| GET | `/projetos` | Lista os projetos, com dono e disciplina | 200 |
| POST | `/projetos` | Cria um projeto (`nome`, `descricao`, `visibilidade`, `donoId`, `disciplinaId` opcional) | 201, 400 |
| GET | `/disciplinas` | Lista as disciplinas (para escolher ao criar um projeto) | 200 |
| GET | `/notas` | Lista as notas (`?projeto=2` filtra por projeto) | 200 |
| GET | `/notas/:id` | Uma nota, com tags e comentários | 200, 404 |
| POST | `/notas` | Cria uma nota | 201, 400 |
| PUT | `/notas/:id` | Edita título, texto, local e visibilidade | 200, 400, 404 |
| DELETE | `/notas/:id` | Apaga a nota (e os seus comentários, favoritos e tags) | 204, 404 |

Exemplo de corpo para `POST /notas`:
```json
{
  "projetoId": 1,
  "titulo": "Normalização até à 3FN",
  "texto": "Revi as dependências funcionais.",
  "visibilidade": "publico",
  "local": "IADE",
  "latitude": 38.7069,
  "longitude": -9.1526
}
```
Para `PUT`, envia `titulo`, `texto`, `local` e `visibilidade`.

As regras validadas são as da tabela `nota`: o título é obrigatório (até 150 caracteres), a visibilidade é `privado`, `amigos` ou `publico`, e o projeto tem de existir. Os erros vêm sempre em JSON, por exemplo `{"erro": "O título é obrigatório."}`.

O ficheiro `testes.http` tem todos os pedidos prontos a correr no VS Code com a extensão **REST Client**.

## Problemas comuns

| Mensagem | Causa |
| --- | --- |
| `A base de dados não está disponível.` (503) | MySQL desligado, palavra-passe errada no `.env` ou BD `myday` não criada |
| `EADDRINUSE` ao arrancar | A porta 3000 já está ocupada: muda `PORT` no `.env` |
| Acentos trocados (`QuÃ­mica`) | Os scripts foram executados sem UTF-8: no Workbench volta a executá-los |
