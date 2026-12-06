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
└── middleware/        erros.js (respostas de erro) e autenticacao.js (token da sessão)
```

Os scripts da base de dados estão em `04_Documentacao_Tecnica/sql/` (`01_create.sql` e `02_inserts.sql`).

## Como correr

1. **Base de dados.** No MySQL Workbench, abre e executa `01_create.sql` e depois `02_inserts.sql`.
2. **Instalar as dependências**, só na primeira vez:
   ```
   cd 05_Artefactos/myday_api
   npm install
   ```
3. **Configurar a ligação.** Copia `.env.example` para `.env`, põe a palavra-passe do teu MySQL e, em `JWT_SECRET`, uma frase longa só tua (serve para assinar as sessões):
   ```
   copy .env.example .env
   ```
   O `.env` não vai para o GitHub. Se já tinhas um `.env`, acrescenta-lhe a linha `JWT_SECRET=...`.
4. **Arrancar a API:**
   ```
   npm run dev
   ```
5. **Testar no browser:** http://localhost:3000/health deve mostrar
   `{"estado":"ok","baseDeDados":"myday","utilizadores":15}`.

## Login e sessão

`POST /auth/login` confirma o email e a palavra-passe na tabela `utilizador` e devolve um **token** (JWT, válido 8 horas) e os dados da conta. A app envia esse token em todos os pedidos, no cabeçalho `Authorization: Bearer <token>`.

- **Palavras-passe:** são guardadas com **bcrypt**. Os dados de exemplo (`02_inserts.sql`) têm `myday123` em texto simples; no primeiro login certo de cada conta, a API substitui-a pelo hash.
- **Bloqueio:** cada palavra-passe errada soma 1 a `uti_tentativas`. À 3.ª seguida a conta fica bloqueada (423) até um administrador a desbloquear. Um login certo volta a pôr 0.
- **Administrador:** é quem está na tabela `admin` (Lurdes Ferraz e Rodrigo Rodrigues).
- **Permissões:** ler é livre. Criar projetos e criar, editar ou apagar notas exige sessão; as notas só podem ser alteradas pelo dono do projeto (ou por um administrador), senão a resposta é 403.

Todas as contas de exemplo entram com a palavra-passe `myday123`, por exemplo `diogomartins@myday.pt` (estudante) e `lurdesferraz@myday.pt` (administradora).

## Rotas

🔒 = precisa de sessão (`Authorization: Bearer <token>`).

| Método | Rota | O que faz | Respostas |
| --- | --- | --- | --- |
| GET | `/health` | Confirma a ligação à BD | 200, 503 |
| POST | `/auth/login` | Entra (`email`, `password`); devolve `token` e `utilizador` | 200, 400, 401, 423 |
| POST | `/auth/registo` | Cria conta (`nome`, `email`, `password` com 8+ caracteres, `curso` e `instituicao` opcionais) | 201, 400, 409 |
| GET | `/auth/eu` 🔒 | Dados de quem tem a sessão | 200, 401 |
| GET | `/utilizadores` 🔒 | Lista das contas com `bloqueado` (só administradores) | 200, 401, 403 |
| PATCH | `/utilizadores/:id/desbloquear` 🔒 | Põe `uti_tentativas` a 0 (só administradores) | 204, 403, 404 |
| GET | `/admin/resumo` 🔒 | Totais de utilizadores, projetos e notas (só administradores) | 200, 401, 403 |
| GET | `/desafios` | Lista os desafios, com o criador e o estado (`agendado`, `ativo`, `terminado`) | 200 |
| POST | `/desafios` 🔒 | Cria um desafio (`titulo`, `descricao`, `inicio` e `fim` em AAAA-MM-DD; só administradores) | 201, 400, 401, 403 |
| GET | `/projetos` | Lista os projetos, com dono e disciplina | 200 |
| POST | `/projetos` 🔒 | Cria um projeto de quem tem a sessão (`nome`, `descricao`, `visibilidade`, `disciplinaId` opcional) | 201, 400, 401 |
| GET | `/disciplinas` | Lista as disciplinas (para escolher ao criar um projeto) | 200 |
| GET | `/notas` | Lista as notas (`?projeto=2` filtra por projeto) | 200 |
| GET | `/notas/:id` | Uma nota, com tags e comentários | 200, 404 |
| POST | `/notas` 🔒 | Cria uma nota num projeto teu | 201, 400, 401, 403 |
| PUT | `/notas/:id` 🔒 | Edita título, texto, local e visibilidade | 200, 400, 401, 403, 404 |
| DELETE | `/notas/:id` 🔒 | Apaga a nota (e os seus comentários, favoritos e tags) | 204, 401, 403, 404 |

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
| `Falta o JWT_SECRET no ficheiro .env da API.` (500) | Acrescenta `JWT_SECRET=uma frase só tua` ao `.env` e reinicia a API |
| Conta bloqueada (423) e sem administrador à mão | No Workbench: `update utilizador set uti_tentativas = 0 where uti_email = '...';` |
