# Arquitetura da app MyDay

A app segue o padrão MVC, com a organização de pastas da aula 13–14 de Programação de Dispositivos Móveis (`models/`, `data/`, `controllers/`, `screens/`, `widgets/`). Cada camada tem uma responsabilidade e só conhece a camada abaixo.

## Estrutura de pastas

```
lib/
├── main.dart, app.dart   arranque, controladores e rotas
├── models/               dados, com fromJson (User, Entry, Project, Post…)
├── data/                 MyDayApi (pedidos HTTP), ApiConfig, LocationService
├── controllers/          estado e ações (ChangeNotifier)
├── screens/              um ficheiro por ecrã (24)
├── widgets/              partes reutilizadas e partes dos ecrãs grandes (30)
└── utils/                cores, tema, rotas, validações, datas
```

## Correspondência com a aula 13–14

| Aula 13–14 (lista de tarefas) | MyDay |
| --- | --- |
| `models/tarefa.dart` | `models/entry.dart`, `project.dart`, `user.dart`… |
| `data/tarefas_demo.dart` (dados em memória) | `data/myday_api.dart` (dados da API e da base de dados) |
| `controllers/tarefa_controller.dart` | `controllers/diary_controller.dart`, `project_controller.dart`… |
| `screens/tarefas_page.dart` | `screens/diary_screen.dart`, `projects_screen.dart`… |
| `widgets/tarefa_tile.dart` | `widgets/entry_card.dart`, `project_card.dart`, `post_card.dart`… |
| `alternar(id)` + `notifyListeners()` | `toggleFavorite(post)` + `notifyListeners()` |
| `addListener` + `setState` | `ListenableBuilder` (faz o mesmo: redesenha o ecrã quando o controlador avisa) |

A diferença principal é que os dados do MyDay não estão em memória: vêm da API Node.js e da base de dados MySQL. Por isso existe a pasta `data/` com a `MyDayApi`, e os modelos têm `fromJson`.

## Model – `lib/models`

Classes simples que descrevem os dados. Não importam o Flutter (`material.dart`) e não desenham nada.

- `User` – nome, email, curso, foto (`photoUrl`, da API) e contadores (registos, seguidores, a seguir), com o enum `UserRole`.
- `Entry` – um registo do diário: título, texto, disciplina, projeto, visibilidade, local, tags, anexo (`AttachmentType`) e comentários.
- `Comment`, `Project`, `StudyGroup` (com `GroupMember`, `GroupReminder` e `GroupRole`), `Post` (publicação da Comunidade, com o enum `CommunityFeed`), `Message`, `Challenge`, `Discipline`, `AdminSummary` e `AuthSession`.
- `subject.dart` e `entry_visibility.dart` – os enums `Subject` e `EntryVisibility`, partilhados por registos, projetos e publicações.

Cada modelo que vem da API tem um construtor `fromJson`, que converte o JSON da resposta no objeto. Assim cada modelo sabe ler os seus próprios dados e a `MyDayApi` não repete essa conversão.

```dart
factory Discipline.fromJson(Map<String, dynamic> json) {
  return Discipline(id: json['id'] as int, name: json['nome'] as String, area: json['area'] as String?);
}
```

## Dados – `lib/data`

- `ApiConfig` – endereço da API (localhost, emulador Android ou o IP indicado com `--dart-define=API_URL`).
- `LocationService` – pede a permissão e lê a posição do GPS com o pacote `geolocator`.
- `MyDayApi` – o único sítio da app que fala com a API Node.js (`05_Artefactos/myday_api`): faz os pedidos HTTP e envia o token da sessão; o JSON de cada resposta é convertido pelo `fromJson` do modelo. Todos os dados (contas, registos, projetos, comunidade, comentários, favoritos, grupos, mensagens, desafios) vêm da base de dados.

Os erros previstos (palavra-passe errada, conta bloqueada, GPS desligado…) são lançados como `AppException` com título e mensagem, e os ecrãs mostram-nos num popup.

## Controller – `lib/controllers`

Cada controlador estende `ChangeNotifier` e chama `notifyListeners()` quando o estado muda. O enum `LoadStatus` (a carregar, sucesso, erro) está em `controllers/load_status.dart`, porque é estado dos ecrãs e não um dado.

| Controlador | Responsabilidade |
| --- | --- |
| `AuthController` | login (palavra-passe confirmada na API), bloqueio ao fim de 3 tentativas, registo, recuperação da palavra-passe, sessão e contadores do perfil |
| `DiaryController` | registos de hoje e de ontem, estatísticas da semana, criar registo, localização atual, favoritos e comentários |
| `ProjectController` | projetos (criar, filtrar, pesquisar) e grupos de estudo (entrar, sair, lembrete) |
| `CommunityController` | feed escolhido (A seguir, Descobrir, Grupos), pesquisa, favoritos, "Seguem-te" e desafio (participar só uma vez) |
| `MessageController` | conversas privadas, mensagens por ler, enviar e marcar como lidas, e a conversa dos grupos |
| `NotificationController` | junta as notificações (mensagens, comentários, lembretes, desafio, sequência) e guarda as lidas |
| `AdminController` | totais da base de dados, contas (pesquisar, bloquear, desbloquear), desafios e moderação das publicações |
| `SettingsController` | permissões de localização e microfone, lembretes |

As operações que podem falhar lançam uma `AppException`; o ecrã apanha-a e decide como a mostrar.

## View – `lib/screens` e `lib/widgets`

- `screens/` – um ficheiro por ecrã. Os ecrãs recebem os controladores no construtor e redesenham-se com `ListenableBuilder`.
- `widgets/` – componentes usados por vários ecrãs, para não repetir código: botão em gradiente (`GradientButton`), campo de texto (`AppTextField`), campo de pesquisa (`SearchField`), faixa do convidado (`GuestBanner`), cartões de registo, projeto e publicação, chips, barra de navegação…

O aspeto dos cartões (fundo, cantos e contorno) está num só sítio, `AppTheme.card()`, em `lib/utils/app_theme.dart`.

Os ecrãs maiores têm as suas partes num ficheiro próprio em `widgets/`, para cada ecrã ficar curto e fácil de ler: `admin_widgets.dart` e `new_challenge_sheet.dart` (Administração), `new_entry_widgets.dart` (Novo registo), `entry_detail_widgets.dart` (Detalhe do registo), `profile_widgets.dart` (Perfil), `community_widgets.dart` (Comunidade) e `calendar_widgets.dart` (Calendário). O ecrã fica só com o estado, as ações e a montagem das partes.

Regras seguidas (aula 13–14): os modelos não importam `material.dart`; os controladores não desenham widgets nem navegam; a lógica (por exemplo converter uma publicação num registo com `Post.toEntry()`, ou não inscrever duas vezes no mesmo desafio) fica nos modelos e controladores, não nos ecrãs.

As cores, o tema e o tipo de letra estão centralizados em `lib/utils/app_colors.dart` e `lib/utils/app_theme.dart`.

## Fluxo de um evento: favoritar uma publicação

1. O utilizador toca em *Favoritar* no `PostCard` (`widgets/post_card.dart`).
2. O callback do ecrã (`community_screen.dart`) chama `communityController.toggleFavorite(post)`.
3. O controlador pede à `MyDayApi` o `PUT /notas/:id/favorito`, que grava na tabela `favorito`.
4. Com a resposta, atualiza `post.isFavorite` e `post.favoritesCount` e chama `notifyListeners()`.
5. O `ListenableBuilder` do ecrã redesenha a lista e o coração fica vermelho.

Se a API falhar, o controlador lança uma `AppException` e o ecrã mostra-a num popup. O ecrã não sabe como se fala com o servidor e o controlador não sabe como se desenha o botão.

## Navegação

As rotas estão em `lib/utils/app_routes.dart` e são resolvidas em `app.dart` (`onGenerateRoute`).

```
Abertura ──► Boas-vindas ──► Criar conta ◄──► Entrar ──► Recuperar palavra-passe
                  │                │              │
                  │                └──────┬───────┤
                  ▼                       ▼       ▼ (administrador)
        Explorar (convidado)   MainScreen    Administração ──► Língua
                                (barra inferior)       └──► Terminar sessão ► Boas-vindas
          Diário │ Projetos │ Comunidade │ Perfil
             │                   │           │
             ├─ + ─► Novo registo ◄─ Participar
             │            │
             └──► Detalhe do registo ──► Projetos
                                           Perfil ──► Língua / Terminar sessão
```

- A `MainScreen` usa um `IndexedStack`, por isso cada separador mantém o seu estado (scroll, filtros) ao trocar.
- O botão `+` aparece em todos os separadores.
- Depois de guardar, o novo registo abre logo no ecrã de detalhe.
- Os botões de funcionalidades que ainda não existem (entrar com Google ou Apple) mostram uma mensagem a avisar que ficam para uma próxima versão.
