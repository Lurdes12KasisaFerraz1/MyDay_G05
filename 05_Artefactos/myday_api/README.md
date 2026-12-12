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

Os scripts da base de dados estão em `04_Documentacao_Tecnica/sql/`: `01_create.sql` (tabelas e chaves estrangeiras) e `02_inserts.sql` (os dados oficiais: 15 utilizadores, 2 administradores, projetos, notas, grupos, mensagens e desafios). Os inserts incluem registos privados em dias seguidos, para mostrar a sequência e as recompensas: Lurdes com 8 dias e Catarina com 15 dias, até 9 de dezembro; Rita com uma melhor sequência de 31 dias (5 de novembro a 5 de dezembro) e 3 dias até 9 de dezembro.

## Como correr

1. **Base de dados.** No MySQL Workbench, abre e executa `01_create.sql` e depois `02_inserts.sql`. Para voltar aos dados iniciais, corre `drop database myday;` e volta a executar os dois.
2. **Instalar as dependências**, só na primeira vez:
   ```
   cd 05_Artefactos/myday_api
   npm install
   ```
3. **Configurar a ligação.** Copia `.env.example` para `.env`, põe a palavra-passe do teu MySQL e, em `JWT_SECRET`, uma frase longa só tua (serve para assinar as sessões):
   ```
   copy .env.example .env
   ```
   O `.env` não vai para o GitHub. Se não puseres `JWT_SECRET`, a API funciona na mesma com um segredo temporário, mas ao reiniciá-la é preciso entrar outra vez na app.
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
- **Permissões:** criar projetos e criar, editar ou apagar notas exige sessão; as notas só podem ser alteradas pelo dono do projeto (ou por um administrador), senão a resposta é 403.
- **Quem vê o quê:** sem sessão (convidado) só se veem notas e projetos públicos. Com sessão vêem-se os próprios, os públicos, os "só amigos" de quem se segue e os projetos partilhados contigo (tabela `partilha`). O administrador vê tudo.
- **Comentários:** na base de dados um comentário pertence a uma partilha (`com_par_id`). Quem comenta um registo sem ter partilha nesse projeto recebe uma partilha "ver" automaticamente.
- **Mensagens de grupo:** a tabela `mensagem` tem a coluna `msg_gru_id`. Uma mensagem privada tem `msg_destinatario_id`; uma mensagem de grupo tem `msg_gru_id` e fica sem destinatário.
- **Ficheiros dos registos:** a tabela `ficheiro` tem a coluna `fic_nta_id`, que liga cada foto à nota (e `fic_prj_id` ao projeto). Os ficheiros enviados ficam em `uploads/notas/<id>/` (fora do Git) e saem do disco quando a nota ou a conta é apagada.
- **Fotos:** `uti_foto` guarda o caminho (`uploads/fotos/diogomartins.jpg`). A API serve a pasta `uploads/` e só devolve o endereço se o ficheiro existir; sem ficheiro, a app mostra as iniciais.

Todas as contas de exemplo entram com a palavra-passe `myday123`, por exemplo `lurdesferraz@myday.pt` (estudante) e `carlasebastiao@myday.pt` (administradora). Os administradores são a Carla Sebastião e o Cristiano Zanzala (`cristianoz@myday.pt`).

## Rotas

🔒 = precisa de sessão (`Authorization: Bearer <token>`).

| Método | Rota | O que faz | Respostas |
| --- | --- | --- | --- |
| GET | `/health` | Confirma a ligação à BD | 200, 503 |
| POST | `/auth/login` | Entra (`email`, `password`); devolve `token` e `utilizador` | 200, 400, 401, 423 |
| POST | `/auth/registo` | Cria conta (`nome`, `email`, `password` com 8+ caracteres, `curso` e `instituicao` opcionais) | 201, 400, 409 |
| GET | `/auth/eu` 🔒 | Dados de quem tem a sessão | 200, 401 |
| DELETE | `/auth/eu` 🔒 | Apaga a conta de quem tem a sessão e todos os dados dela (projetos, notas, grupos criados, mensagens, seguidores…), numa transação. Os administradores não podem apagar a conta | 204, 401, 403 |
| GET | `/utilizadores` 🔒 | Lista das contas com `bloqueado` (só administradores) | 200, 401, 403 |
| PATCH | `/utilizadores/:id/desbloquear` 🔒 | Põe `uti_tentativas` a 0 (só administradores) | 204, 403, 404 |
| PATCH | `/utilizadores/:id/bloquear` 🔒 | Bloqueia a conta (`uti_tentativas` = 3); um administrador não pode ser bloqueado | 204, 400, 403, 404 |
| GET | `/admin/estatisticas/seguidores` 🔒 | Estatística do número de seguidores por estudante: tabela de frequências, média, mediana, moda, variância, desvio-padrão, quartis e valores atípicos (só administradores) | 200, 403 |
| GET | `/admin/publicacoes` 🔒 | As 20 publicações mais recentes (públicas e "só amigos") para moderar; remover com `DELETE /notas/:id` | 200, 403 |
| GET | `/admin/resumo` 🔒 | Totais de utilizadores, projetos, notas, contas bloqueadas e desafios a decorrer (só administradores) | 200, 401, 403 |
| GET | `/desafios` | Lista os desafios, com o criador, o estado (`agendado`, `ativo`, `terminado`) e o número de participantes | 200 |
| POST | `/desafios` 🔒 | Cria um desafio (`titulo`, `descricao`, `inicio` e `fim` em AAAA-MM-DD; só administradores) | 201, 400, 401, 403 |
| GET | `/comunidade` | Feed: `?feed=seguir` (quem sigo), `descobrir` (públicas de quem não sigo) ou `grupos`, e `&q=` para pesquisar. Sem sessão, só públicas | 200 |
| POST | `/notas/:id/comentarios` 🔒 | Comenta (`texto`); devolve os comentários da nota | 201, 400, 401, 404 |
| PUT / DELETE | `/notas/:id/favorito` 🔒 | Marca / tira dos favoritos; devolve a nota com `favoritos` e `favorito` | 200, 401, 404 |
| GET | `/desafios/atual` | Desafio da semana (o mais curto dos que estão a decorrer), com `participo` | 200 |
| POST | `/desafios/:id/participar` 🔒 | Inscreve no desafio (`utilizador_desafio`) | 204, 401, 404 |
| PATCH | `/desafios/:id/estado` 🔒 | O administrador muda o estado (`ativo` ou `terminado`). Como o estado é calculado pelas datas, `ativo` começa o desafio hoje (e reabre-o por 7 dias se já tinha terminado) e `terminado` acaba-o ontem | 200, 400, 403, 404 |
| GET | `/grupos` 🔒 | Grupos com membros, lembrete e número de projetos partilhados entre membros | 200, 401 |
| POST / DELETE | `/grupos/:id/membros` 🔒 | Entrar / sair do grupo (o dono não sai) | 200, 400, 401, 404 |
| PATCH | `/grupos/:id/lembrete` 🔒 | Liga ou desliga o lembrete (`ativo`), só membros | 200, 403 |
| POST | `/grupos` 🔒 | Cria um grupo (`nome`, `descricao`); quem o cria fica como dono | 201, 400, 401 |
| POST | `/grupos/:id/membros/:utilizadorId` 🔒 | O dono adiciona uma pessoa ao grupo | 201, 403, 404, 409 |
| DELETE | `/grupos/:id/membros/:utilizadorId` 🔒 | O dono remove uma pessoa do grupo (não se pode remover o dono) | 200, 400, 403, 404 |
| GET | `/grupos/:id/mensagens` 🔒 | Conversa do grupo, com o autor de cada mensagem (só membros) | 200, 403, 404 |
| POST | `/grupos/:id/mensagens` 🔒 | Escreve na conversa do grupo (`texto`); devolve a conversa | 201, 400, 403, 404 |
| GET | `/mensagens` 🔒 | Mensagens de quem tem a sessão, com o contacto | 200, 401 |
| POST | `/mensagens` 🔒 | Envia (`destinatarioId`, `texto`) | 201, 400, 401 |
| PATCH | `/mensagens/lidas/:contactoId` 🔒 | Marca como lidas as mensagens recebidas desse contacto | 204, 401 |
| GET | `/pessoas` 🔒 | Pessoas (sem administradores) com registos, seguidores, a seguir, se as segues (`sigo`) e se te seguem (`segueMe`) | 200, 401 |
| GET | `/pessoas/:id` 🔒 | Perfil de uma pessoa com os contadores | 200, 404 |
| PUT / DELETE | `/pessoas/:id/seguir` 🔒 | Seguir / deixar de seguir | 200, 400, 404 |
| POST | `/auth/recuperar` | Muda a palavra-passe (`email`, `password`) e desbloqueia a conta, sem código de confirmação | 204, 400, 404 |
| GET | `/uploads/fotos/:ficheiro` | Fotos dos utilizadores | 200, 404 |
| GET | `/uploads/notas/:id/:ficheiro` | Fotos enviadas para os registos | 200, 404 |
| GET | `/projetos` | Lista os projetos que podes ver, com dono, disciplina e `capa` | 200 |
| POST | `/projetos` 🔒 | Cria um projeto de quem tem a sessão (`nome`, `descricao`, `visibilidade`, `disciplinaId` e `capa` opcionais). A capa é uma imagem da app (`assets/images/...`) e fica na tabela `ficheiro` com `fic_tipo = 'capa'` | 201, 400, 401 |
| GET | `/disciplinas` | Lista as disciplinas (para escolher ao criar um projeto) | 200 |
| GET | `/notas` | Lista as notas que podes ver, com autor, favoritos e número de comentários (`?projeto=2` filtra por projeto) | 200 |
| GET | `/notas/:id` | Uma nota, com tags e comentários (404 se não a podes ver) | 200, 404 |
| POST | `/notas` 🔒 | Cria uma nota num projeto teu | 201, 400, 401, 403 |
| PUT | `/notas/:id` 🔒 | Edita título, texto, local, posição, visibilidade, tags e projeto (`projetoId`, tem de ser teu). O que não vem no pedido fica como estava | 200, 400, 401, 403, 404 |
| POST | `/notas/:id/ficheiros` 🔒 | Junta uma foto (ou vídeo/áudio) à nota: `{ tipo: 'foto', caminho: 'assets/images/…' }` para uma imagem da app, ou `{ tipo, extensao, conteudo }` com o ficheiro em base64 (máx. 20 MB), guardado em `uploads/notas/<id>/`. Cada nota tem até 5 fotos; um vídeo ou áudio novo substitui o anterior. Devolve a nota com `fotos` (lista com `id` e `caminho`), `video` e `audio` | 201, 400, 401, 403, 404 |
| DELETE | `/notas/:id/fotos/:fotoId` 🔒 | Tira uma foto da nota e apaga o ficheiro | 200, 401, 403, 404 |
| DELETE | `/notas/:id/ficheiros/:tipo` 🔒 | Tira da nota a foto, o vídeo ou o áudio (`tipo` = foto, video ou audio) e apaga o ficheiro | 200, 400, 401, 403, 404 |
| DELETE | `/notas/:id` 🔒 | Apaga a nota (e os seus comentários, favoritos, tags e ficheiros) | 204, 401, 403, 404 |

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

## Testar no Postman

A coleção `postman/MyDay_API.postman_collection.json` tem 68 pedidos, organizados em pastas: Estado, Contas, Projetos, Notas (CRUD), Comunidade, Desafios, Pessoas, Grupos, Mensagens e Administração.

1. No Postman: **Import** → escolher o ficheiro.
2. Com a API a correr, abrir **1. Contas** e enviar **Entrar como estudante** e **Entrar como administradora**. Os tokens ficam nas variáveis `token` e `tokenAdmin` e os outros pedidos usam-nos sozinhos.
3. Para testar tudo de uma vez: botão direito na coleção → **Run collection**. Cada pedido confirma o código de resposta esperado (200, 201, 204, 400, 401, 403, 404, 409).

O CRUD das notas usa um projeto criado na pasta 2, por isso não estraga os dados de exemplo. Se a porta no `.env` não for a 3000, muda a variável `baseUrl` da coleção.

## Problemas comuns

| Mensagem | Causa |
| --- | --- |
| `A base de dados não está disponível.` (503) | MySQL desligado, palavra-passe errada no `.env` ou BD `myday` não criada |
| `EADDRINUSE` ao arrancar | A porta 3000 já está ocupada: muda `PORT` no `.env` |
| Acentos trocados (`QuÃ­mica`) | Os scripts foram executados sem UTF-8: no Workbench volta a executá-los |
| Aviso "não há JWT_SECRET no .env" ao arrancar | A API funciona; para as sessões não acabarem quando a reinicias, acrescenta `JWT_SECRET=uma frase só tua` ao `.env` |
| Conta bloqueada (423) e sem administrador à mão | No Workbench: `update utilizador set uti_tentativas = 0 where uti_email = '...';` |
