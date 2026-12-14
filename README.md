
# MyDay_G05

O **MyDay** é um diário de aprendizagem para estudantes universitários. Permite registar aprendizagens através de texto, fotografias, vídeos e áudio, associando cada registo a uma disciplina, projeto e localização.

## Tecnologias utilizadas

- Aplicação: Flutter (Dart), arquitetura MVC.
- API: Node.js + Express.
- Base de dados: MySQL.
- Design: [Figma — MyDay](https://www.figma.com/design/Z10SqibLprkXmmXoTZuEwg/G05_MyDay_D01?node-id=154-808).

## Estrutura do repositório

- `00_Identificacao/` - Identificação do grupo e projeto.
- `01_Memoria_Descritiva/` - Memória descritiva.
- `02_Imagens/` - Mockups da aplicação.
- `03_Videos/` - Demonstração e apresentação.
- `04_Documentacao_Tecnica/` - Arquitetura, SQL e relatórios.
- `05_Artefactos/` - Aplicação Flutter e API.
- `06_Dados_Investigacao/` - Resultados do questionário.
- `07_Autorizacoes/` - Consentimentos e autorizações.

## Funcionalidades principais

- Registo, login e recuperação de palavra-passe.
- Criação e gestão de projetos e registos de aprendizagem.
- Adição de fotografias, vídeos, áudio e localização GPS.
- Diário com calendário e recompensas.
- Comunidade, seguidores e publicações.
- Grupos de estudo e mensagens.
- Pesquisa e notificações.
- Perfil de utilizador e painel de administração.

## Como executar o projeto

### Requisitos

- Flutter 3.29 ou superior.
- Node.js.
- MySQL 5.7 ou superior.

### 1. Base de dados

No MySQL Workbench, executar os seguintes ficheiros:

1. `04_Documentacao_Tecnica/sql/01_create.sql`
2. `04_Documentacao_Tecnica/sql/02_inserts.sql`

### 2. API

```
cd 05_Artefactos/myday_api
npm install
```

Configurar o ficheiro `.env` com os dados de ligação ao MySQL.

Iniciar a API:

```
npm run dev
```

Verificar em: `http://localhost:3000/health`

Se a base de dados for criada de novo (`01_create.sql` e `02_inserts.sql`), as fotos, vídeos e áudios enviados pela app continuam na pasta `uploads`, mas deixam de estar ligados aos registos. Para os ligar outra vez, com a API parada:

```
npm run recuperar
```

### 3. Aplicação Flutter

```
cd 05_Artefactos/myday_app
flutter pub get
flutter run -d chrome
```

## Arquitetura MVC

A aplicação segue o padrão MVC:

- `models/` - Representação dos dados.
- `data/` - Comunicação com a API.
- `controllers/` - Lógica e gestão do estado.
- `screens/` - Ecrãs da aplicação.
- `widgets/` - Componentes reutilizáveis.
- `utils/` - Funções auxiliares.

## Contas de demonstração

Todas as contas utilizam a palavra-passe `myday123`.

| Perfil         | Email                                                     |
| -------------- | --------------------------------------------------------- |
| Estudante      | [lurdesferraz@myday.pt](email:lurdesferraz@myday.pt)     |
| Estudante      | [catarinalopes@myday.pt](email:catarinalopes@myday.pt)   |
| Estudante      | [ritaalmeida@myday.pt](email:ritaalmeida@myday.pt)       |
| Administradora | [carlasebastiao@myday.pt](email:carlasebastiao@myday.pt) |
| Administrador  | [cristianoz@myday.pt](email:cristianoz@myday.pt)         |

## Testes

Na pasta `myday_app`, executar:

```
flutter analyze
flutter test
```

A API pode ser testada através da coleção Postman disponível em `myday_api/postman/`.

## Créditos

Projeto desenvolvido pelo grupo G05, IADE — Universidade Europeia.