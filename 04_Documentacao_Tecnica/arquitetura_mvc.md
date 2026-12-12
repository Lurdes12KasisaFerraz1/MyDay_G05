# Arquitetura MVC da Aplicação MyDay

## 1. Organização MVC

A aplicação MyDay utiliza o padrão MVC (Model–View–Controller), seguindo a estrutura abordada nas aulas 13–14 de Programação de Dispositivos Móveis.

A arquitetura está organizada em três camadas principais: Model, View e Controller. A pasta `data/` complementa esta estrutura, sendo responsável pela comunicação com a API.

### Estrutura de pastas

```text
lib/
├── main.dart
├── app.dart
├── models/
├── data/
├── controllers/
├── screens/
├── widgets/
└── utils/
```

## 2. Model — `lib/models/`

Responsável por representar os dados da aplicação através de classes Dart.

Principais modelos:
- `User`: dados dos utilizadores.
- `Entry`: registos do diário.
- `Project`: projetos.
- `StudyGroup`: grupos de estudo.
- `Post`: publicações da comunidade.
- `Comment`: comentários.
- `Message`: mensagens.
- `Challenge`: desafios.

Os modelos utilizam `fromJson()` para converter os dados recebidos da API em objetos Dart.

## 3. Data — `lib/data/`

Responsável pela comunicação com serviços externos e pelo acesso aos dados.

- `MyDayApi`: realiza os pedidos HTTP à API Node.js.
- `ApiConfig`: configura o endereço da API.
- `LocationService`: gere a permissão e a obtenção da localização GPS.

Os dados são obtidos através da API e armazenados na base de dados MySQL.

## 4. Controller — `lib/controllers/`

Responsável pela lógica da aplicação e pela gestão do estado.

Os controladores utilizam `ChangeNotifier` e `notifyListeners()` para notificar os ecrãs sempre que o estado é alterado.

Principais controladores:

- `AuthController`: autenticação e gestão de sessões.
- `DiaryController`: registos e estatísticas do diário.
- `ProjectController`: projetos e grupos de estudo.
- `CommunityController`: publicações, favoritos e desafios.
- `MessageController`: conversas e mensagens.
- `NotificationController`: notificações.
- `AdminController`: gestão e moderação.
- `SettingsController`: definições e permissões.

## 5. View — `lib/screens/` e `lib/widgets/`

Responsável pela interface apresentada ao utilizador.

- `screens/`: contém os ecrãs da aplicação.
- `widgets/`: contém componentes reutilizáveis, como cartões, botões e campos de texto.

Os ecrãs utilizam `ListenableBuilder` para atualizar a interface quando os controladores notificam alterações.

As cores e os estilos visuais estão centralizados em `lib/utils/app_colors.dart` e `lib/utils/app_theme.dart`.

## 6. Exemplo de funcionamento: Favoritar uma publicação

1. O utilizador toca no botão de favorito no `PostCard`.
2. O ecrã chama `communityController.toggleFavorite(post)`.
3. O controlador solicita à `MyDayApi` a atualização do favorito.
4. A API atualiza os dados na base de dados MySQL.
5. O controlador atualiza o estado e chama `notifyListeners()`.
6. O `ListenableBuilder` atualiza a interface.

## 7. Navegação

As rotas estão definidas em `lib/utils/app_routes.dart` e são geridas em `app.dart`, através de `onGenerateRoute`.

A navegação principal é feita através da `MainScreen`, que utiliza `IndexedStack` para manter o estado dos separadores.

```text
Abertura
   |
   v
Boas-vindas
   |
   |----> Entrar
   |----> Criar conta
   |----> Explorar como convidado
   |
   v
MainScreen
   |
   |----> Diário
   |----> Projetos
   |----> Comunidade
   |----> Perfil
   |
   |----> Novo registo
   |
   v
Detalhe do registo
```

## 8. Regras do MVC

- Os modelos representam apenas os dados.
- Os controladores gerem a lógica e o estado.
- Os ecrãs são responsáveis pela interface.
- A comunicação com a API é centralizada na `MyDayApi`.
- Os widgets reutilizáveis ficam na pasta `widgets/`.

Esta organização facilita a leitura, manutenção e evolução do código.