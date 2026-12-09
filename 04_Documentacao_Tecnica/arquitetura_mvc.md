# Arquitetura da app MyDay

A app segue o padrão MVC, com a organização de pastas da aula 13–14 de Programação de Dispositivos Móveis (`models/`, `data/`, `controllers/`, `screens/`, `widgets/`). Cada camada tem uma responsabilidade e só conhece a camada abaixo.

## Model – `lib/models`

Classes simples que descrevem os dados, sem lógica de ecrã.

- `User` – nome, email, curso, foto (`photoUrl`, da API) e contadores (registos, seguidores, a seguir).
- `Entry` – um registo do diário: título, texto, disciplina, projeto, visibilidade, local, tags, anexo e comentários.
- `Comment`, `Project`, `StudyGroup`, `Post` (publicação da Comunidade), `Message`, `Challenge`.
- `enums.dart` – `Subject`, `EntryVisibility`, `AttachmentType` e `CommunityFeed`, cada um com a etiqueta que aparece na interface.

## Dados – `lib/data`

- `ApiConfig` – endereço da API (localhost, emulador Android ou o IP indicado com `--dart-define=API_URL`).
- `LocationService` – pede a permissão e lê a posição do GPS com o pacote `geolocator`.
- `MyDayApi` – o único sítio da app que fala com a API Node.js (`05_Artefactos/myday_api`): faz os pedidos HTTP, envia o token da sessão e converte o JSON nos modelos. Todos os dados (contas, registos, projetos, comunidade, comentários, favoritos, grupos, mensagens, desafios) vêm da base de dados.

Os erros previstos (palavra-passe errada, conta bloqueada, GPS desligado…) são lançados como `AppException` com título e mensagem, e os ecrãs mostram-nos num popup.

## Controller – `lib/controllers`

Cada controlador estende `ChangeNotifier` e chama `notifyListeners()` quando o estado muda.

| Controlador | Responsabilidade |
| --- | --- |
| `AuthController` | login (palavra-passe confirmada na API), bloqueio ao fim de 3 tentativas, registo, recuperação da palavra-passe, sessão e contadores do perfil |
| `DiaryController` | registos de hoje e de ontem, estatísticas da semana, criar registo, localização atual, favoritos e comentários |
| `ProjectController` | projetos (criar, filtrar, pesquisar) e grupos de estudo (entrar, sair, lembrete) |
| `CommunityController` | feed escolhido, pesquisa, favoritos e desafio da semana |
| `MessageController` | conversas, mensagens por ler, enviar e marcar como lidas |
| `NotificationController` | junta as notificações (mensagens, comentários, lembretes, desafio, sequência) e guarda as lidas |
| `AdminController` | totais da base de dados, contas (pesquisar, bloquear, desbloquear), desafios e moderação das publicações |
| `SettingsController` | permissões de localização e microfone, lembretes |

As operações que podem falhar lançam uma `AppException`; o ecrã apanha-a e decide como a mostrar.

## View – `lib/screens` e `lib/widgets`

- `screens/` – um ficheiro por ecrã. Os ecrãs recebem os controladores no construtor e redesenham-se com `ListenableBuilder`.
- `widgets/` – componentes partilhados (botão em gradiente, cartões, chips, barra de navegação…).

As cores, o tema e o tipo de letra estão centralizados em `lib/utils/app_colors.dart` e `lib/utils/app_theme.dart`.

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
- Os botões de funcionalidades que ainda não existem (mapa, notificações, exportar PDF…) mostram uma mensagem a avisar que ficam para uma próxima versão.
