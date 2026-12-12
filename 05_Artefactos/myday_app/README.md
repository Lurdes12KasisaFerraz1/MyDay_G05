# MyDay – app

Aplicação móvel em Flutter do projeto MyDay (Grupo G05, IADE). É um diário de aprendizagem: o estudante regista o que aprendeu, organiza os registos por disciplina e projeto e partilha-os, se quiser, com a comunidade.

## Ecrãs

| Ecrã | Ficheiro |
| --- | --- |
| Abertura | `lib/screens/splash_screen.dart` |
| Boas-vindas | `lib/screens/welcome_screen.dart` |
| Entrar | `lib/screens/login_screen.dart` |
| Criar conta | `lib/screens/signup_screen.dart` |
| Diário | `lib/screens/diary_screen.dart` |
| Novo registo | `lib/screens/new_entry_screen.dart` |
| Detalhe do registo | `lib/screens/entry_detail_screen.dart` |
| Recuperar palavra-passe | `lib/screens/forgot_password_screen.dart` |
| Detalhe do projeto | `lib/screens/project_detail_screen.dart` |
| Mapa | `lib/screens/map_screen.dart` |
| Calendário e recompensas | `lib/screens/calendar_screen.dart` |
| Grupos de estudo e detalhe do grupo | `lib/screens/groups_screen.dart`, `group_detail_screen.dart` |
| Novo projeto | `lib/screens/new_project_screen.dart` |
| Pesquisa | `lib/screens/search_screen.dart` |
| Notificações | `lib/screens/notifications_screen.dart` |
| Mensagens (lista de conversas) | `lib/screens/messages_screen.dart` |
| Chat | `lib/screens/chat_screen.dart` |
| Projetos | `lib/screens/projects_screen.dart` |
| Comunidade (para o convidado: *Explorar*) | `lib/screens/community_screen.dart` |
| Perfil | `lib/screens/profile_screen.dart` |
| Língua | `lib/screens/language_screen.dart` |
| Administração (o ecrã principal do administrador) | `lib/screens/admin_screen.dart` |

## Segurança e validação

- **Login na base de dados:** o email e a palavra-passe são confirmados pela API na tabela `utilizador` (palavras-passe com bcrypt). A API devolve um token de sessão, que a app envia em todos os pedidos.
- **Bloqueio da conta:** à 3.ª palavra-passe errada a conta fica bloqueada na base de dados (`uti_tentativas`). O administrador desbloqueia-a no painel dele.
- **Entrar e criar conta:** sem código de confirmação — com a palavra-passe certa (ou a conta criada) a sessão começa logo. O administrador vai diretamente para o painel de administração; os estudantes para o Diário.
- **Recuperar palavra-passe:** email da conta e nova palavra-passe, sem código de confirmação (também desbloqueia a conta).
- Os erros aparecem num popup e os campos em falta ou inválidos ficam a vermelho, com a mensagem e um ícone de aviso por baixo (como no mockup). No Criar conta, o nome bem preenchido mostra um visto verde.
- No Entrar, os botões *Convidado* e *Administradora* (mockup 03) entram como convidado ou preenchem o email da administradora.

## Ligação à API (CRUD dos registos)

Todos os dados vêm da base de dados `myday` através da API Node.js em `05_Artefactos/myday_api` (`lib/data/myday_api.dart`, pacote `http`): contas, projetos, disciplinas, registos, comunidade, comentários, favoritos, grupos, mensagens, desafios e fotos das pessoas.

| Ação na app | Pedido |
| --- | --- |
| Abrir o Diário / puxar para atualizar | `GET /projetos`, `GET /disciplinas`, `GET /notas` |
| Abrir um registo (comentários) | `GET /notas/:id` |
| Guardar um registo novo | `POST /notas` |
| Editar (lápis no detalhe do registo) | `PUT /notas/:id` |
| Apagar (caixote no detalhe, com confirmação) | `DELETE /notas/:id` |
| Criar projeto | `POST /projetos` |
| Entrar / criar conta | `POST /auth/login`, `POST /auth/registo` |
| Administração | `GET /admin/resumo`, `GET /utilizadores`, `PATCH /utilizadores/:id/bloquear` e `/desbloquear`, `GET` e `POST /desafios`, `PATCH /desafios/:id/estado`, `GET /admin/estatisticas/seguidores`, `GET /admin/publicacoes`, `DELETE /notas/:id` |
| Comunidade (A seguir, Descobrir, pesquisa) | `GET /comunidade?feed=…&q=…` |
| Descobrir: *Seguem-te* e *Seguir* | `GET /pessoas` (campos `sigo` e `segueMe`), `PUT /pessoas/:id/seguir` |
| Comunidade › Grupos | `GET /grupos` |
| Desafio (do mês ou da semana), *Participar* / *A participar* | `GET /desafios/atual` (campo `participo`), `POST /desafios/:id/participar` |
| Comentar / favoritar um registo | `POST /notas/:id/comentarios`, `PUT` e `DELETE /notas/:id/favorito` |
| Grupos de estudo (entrar, sair, lembrete) | `GET /grupos`, `POST` e `DELETE /grupos/:id/membros`, `PATCH /grupos/:id/lembrete` |
| Conversa do grupo | `GET` e `POST /grupos/:id/mensagens` |
| Criar grupo, adicionar e remover membros | `POST /grupos`, `POST` e `DELETE /grupos/:id/membros/:utilizadorId` |
| Mensagens | `GET /mensagens`, `POST /mensagens`, `PATCH /mensagens/lidas/:contactoId` |
| Perfil (contadores) e pessoas | `GET /pessoas/:id`, `GET /pessoas` |
| Recuperar a palavra-passe | `POST /auth/recuperar` |
| Fotos das pessoas | `GET /uploads/fotos/…` (sem foto, a app mostra as iniciais) |
| Fotografia de um registo (app, câmara ou galeria) | `POST /notas/:id/ficheiros`; aparece com `GET /uploads/notas/…` |

O **Diário** mostra só os registos dos projetos de quem entrou, e só nesses projetos se podem criar, editar ou apagar registos (o administrador pode alterar todos). Os projetos dos outros continuam visíveis em *Projetos*.

Estados da interface: **a carregar** (indicador), **vazio** (mensagem e botão para criar), **erro** (mensagem e *Tentar novamente*) e **sucesso** (lista e mensagem de confirmação). Os botões *Guardar* e *Criar projeto* mostram um indicador enquanto o pedido decorre e não deixam carregar duas vezes; os erros da API aparecem num aviso.

Endereço da API: `http://localhost:3000` no browser e no Windows, `http://10.0.2.2:3000` no emulador Android. Para outro endereço (por exemplo um telemóvel real na mesma rede): `flutter run --dart-define=API_URL=http://192.168.1.50:3000`.

A fotografia, o vídeo e o áudio de cada registo são guardados na tabela `ficheiro` (coluna `fic_nta_id`) e os ficheiros na pasta `uploads/notas/` da API. A capa escolhida do projeto já é guardada (tabela `ficheiro`, com `fic_tipo = 'capa'`).

## Registos

- **GPS:** o botão *Local* do novo registo vai buscar a posição atual do telemóvel (é preciso a permissão de localização e o interruptor *Localização* ativo no Perfil).
- **Fotografias:** o botão *Foto* deixa tirar uma foto (*Câmara*), escolher da *Galeria* (pacote `image_picker`) ou usar uma das fotografias da app, organizadas em Matemática, Bases de Dados, Programação, Química e Estudo. Cada registo pode ter até 5 fotografias, que aparecem lado a lado no formulário (com um X para tirar cada uma) e, no detalhe, a passar para o lado com a indicação 1/3. As fotos são enviadas para a API depois de o registo ser criado; a primeira é a que aparece no diário e no mapa. Ao editar um registo dá para mudar tudo: título, texto, projeto, tags, local, visibilidade, foto, vídeo e áudio. Um registo sem fotografia não mostra imagem (aparece o ícone de nota), para os registos da mesma disciplina não ficarem todos iguais.
- **Detalhe do projeto:** toca num projeto (ou no chip do projeto num registo) para ver a descrição, os números, as disciplinas e os registos, e criar um registo já associado a esse projeto.
- **Mapa:** em Diário → *Mapa*, ou *Ver no mapa* num registo. Mostra os registos com posição GPS sobre o OpenStreetMap; tocar num marcador mostra o registo.
- **Calendário com recompensas:** em Diário → *Calendário*, ou no cartão dos dias seguidos. Mostra o mês com os dias com registo, a sequência atual e a melhor, a barra de progresso até à próxima recompensa e as medalhas (3, 7, 14, 30, 60 e 100 dias seguidos). Tocar num dia mostra os registos desse dia.
- **Apagar conta:** no Perfil, *Apagar conta* pede confirmação e apaga a conta na base de dados com todos os dados dela (`DELETE /auth/eu`). A conta de administrador não pode ser apagada.
- **Novo projeto:** em Projetos → *Novo*: nome (obrigatório, até 40 caracteres e sem repetir), descrição, disciplina, visibilidade e capa escolhida por categoria (guardada na base de dados). Ao criar abre o detalhe do projeto, onde *Novo registo neste projeto* adiciona registos. O número de registos e a última atividade de cada projeto são calculados a partir dos registos, e um registo novo herda a disciplina do projeto.
- **Pesquisa:** lupa no Diário. Procura em registos (título, texto, tags, projeto, disciplina), projetos, grupos e pessoas, sem ligar a maiúsculas nem acentos.
- **Notificações:** sino no Diário, com ponto azul quando há notificações por ler. Mostra mensagens por ler, comentários nos registos, lembretes dos grupos, o desafio da semana e a sequência de dias. Tocar abre o ecrã certo; *Marcar todas como lidas* limpa o ponto.
- **Grupos de estudo:** em Projetos → *Ver todos* (os meus grupos e outros grupos) ou tocando num grupo. O detalhe mostra a descrição, o dono, os números, o lembrete do grupo (só o dono o liga/desliga) e os membros com o papel *Dono* ou *Membro*; dá para entrar ou sair do grupo e enviar mensagem a qualquer membro. No separador *Grupos*, o botão *Novo grupo* cria um grupo (nome e descrição) e quem o cria fica como dono. Só o dono vê *Adicionar membros*, que abre a lista de pessoas, e o botão para remover cada membro. Os membros têm o botão *Conversa do grupo*, onde todos leem e escrevem (cada mensagem mostra quem a escreveu e as novas aparecem de 5 em 5 segundos). Quando há mensagens novas, o botão mostra quantas são (*Conversa do grupo · 2 novas*) e aparece uma notificação. A app guarda no telemóvel a última mensagem vista em cada grupo e procura mensagens novas de 30 em 30 segundos.
- **Vídeo e áudio:** no novo registo, *Vídeo* grava com a câmara (até 30 segundos) ou escolhe da galeria, e *Áudio* abre um gravador (até 2 minutos). Um registo pode ter um vídeo e um áudio (até 20 MB cada), enviados para a API depois de o registo ser criado. Carregar outra vez no botão tira-o. No detalhe, *Ver vídeo* ou *Ouvir* abre-o no leitor do telemóvel. Com o *Microfone* desligado no Perfil, estes botões mostram um aviso.
- **Exportar em PDF:** no detalhe de um registo, o botão de exportar cria um PDF com a foto, o texto, o local, as tags e os comentários. No Perfil, *Exportar os meus dados* cria um PDF com a conta e todos os registos do diário. Nos dois casos abre a folha de partilha do telemóvel (guardar nos ficheiros, enviar por email…).
- **Estado dos desafios (Administração):** cada desafio tem um botão com a ação para o seu estado: *Começar agora* (agendado), *Terminar agora* (ativo) ou *Reabrir* (terminado), com confirmação. O estado é calculado pelas datas, por isso a API muda as datas: começar põe o início em hoje, terminar põe o fim em ontem e reabrir deixa-o ativo mais 7 dias.
- **Estatística dos seguidores (Administração):** o ecrã de Administração mostra a tabela de frequências do número de seguidores por estudante (x, nᵢ, fᵢ, Nᵢ) e as medidas: média, mediana, moda, variância, desvio-padrão, quartis e valores atípicos. Os cálculos são feitos na API (`src/utils/estatistica.js`).
- **Definições do Perfil:** ficam guardadas no telemóvel. Com a *Localização* desligada o registo não pede a posição; com o *Microfone* desligado não se junta vídeo nem áudio; com os *Lembretes* desligados saem das notificações os lembretes dos grupos e da sequência de dias.
- **Mensagens:** botão de mensagens na Comunidade (com um ponto azul quando há mensagens por ler). Mostra as conversas da mais recente para a mais antiga, com o número de mensagens por ler; o lápis inicia uma conversa nova. No chat as mensagens ficam agrupadas por dia e a última enviada mostra se já foi *Lida*. O convidado é convidado a criar conta. As mensagens novas aparecem sem sair da app: com a conversa aberta a app procura-as de 5 em 5 segundos, na lista de 10 em 10 (ou ao puxar a lista para baixo) e no resto da app de 30 em 30.
- **Código QR do perfil:** o botão pequeno de QR no Perfil mostra o código e permite partilhá-lo (imagem + link) pelas apps do telemóvel.
- Todos os ecrãs secundários têm botão de voltar; nos separadores, o voltar regressa ao Diário.

## Estrutura (MVC)

```
lib/
├── main.dart, app.dart   arranque, controladores e rotas
├── models/               dados (User, Entry, Project, Post, …) com fromJson, sem Flutter
├── data/                 MyDayApi (pedidos HTTP à API), endereço da API e GPS
├── controllers/          estado e ações (ChangeNotifier), sem widgets nem navegação
├── screens/              um ficheiro por ecrã
├── widgets/              componentes reutilizados por vários ecrãs
└── utils/                cores, tema, rotas, validações, datas
```

Segue a organização da aula 13–14 de Programação de Dispositivos Móveis (models, data, controllers, screens, widgets).

A explicação completa está em `04_Documentacao_Tecnica/arquitetura_mvc.md`.

## Como correr

É preciso o Flutter 3.24 ou superior, e a API a correr (ver `05_Artefactos/myday_api/README.md`).

Terminal 1 – API:

```bash
cd 05_Artefactos/myday_api
npm run dev
```

Terminal 2 – app:

```bash
cd 05_Artefactos/myday_app
flutter create .        # só na primeira vez: gera as pastas android/ e ios/
flutter pub get
flutter run -d chrome   # ou flutter run para o emulador
```

Sem a API a correr, o Diário e os Projetos mostram o erro *Servidor indisponível* com o botão *Tentar novamente*.

### Android: permitir HTTP (depois do `flutter create .`)

A API local usa `http://` e não `https://`. Em `android/app/src/main/AndroidManifest.xml`, junta ao `<manifest>` a permissão de internet e ao `<application>` o atributo `usesCleartextTraffic`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<application
    android:usesCleartextTraffic="true"
    ...>
```

### Permissões de localização (depois do `flutter create .`)

Android – em `android/app/src/main/AndroidManifest.xml`, dentro de `<manifest>`:

```xml
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

iOS – em `ios/Runner/Info.plist`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>O MyDay usa a localização para guardar onde fizeste cada registo.</string>
```

### Câmara e galeria (depois do `flutter create .`)

Android – não é preciso mudar nada (o `image_picker` usa a app da câmara e a galeria do telemóvel).

iOS – em `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>O MyDay usa a câmara para tirares fotos dos teus registos.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>O MyDay usa a galeria para juntares fotos aos teus registos.</string>
```

### Microfone, para gravar áudio (depois do `flutter create .`)

Android – em `android/app/src/main/AndroidManifest.xml`, dentro de `<manifest>`, ao lado das permissões de localização:

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

Se o `flutter run` disser que o `minSdk` é baixo demais, muda em `android/app/build.gradle.kts` a linha `minSdk = flutter.minSdkVersion` para `minSdk = 24`.

iOS – em `ios/Runner/Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>O MyDay usa o microfone para gravares áudio e vídeo nos teus registos.</string>
```

### No telemóvel Android

O `git pull` faz-se sempre no computador; o telemóvel recebe a app pelo Flutter.

1. No telemóvel: *Definições › Acerca do telefone* e tocar 7 vezes em *Número de compilação* para ativar as *Opções de programador*. Depois, em *Opções de programador*, ligar a *Depuração USB*.
2. Ligar o telemóvel ao PC por cabo USB e aceitar o aviso *Permitir depuração USB*. `flutter devices` deve mostrar o telemóvel.
3. O telemóvel e o PC têm de estar na mesma rede Wi-Fi. Ver o IP do PC com `ipconfig` (*Endereço IPv4*, por exemplo `192.168.1.50`).
4. Com a API a correr (`npm run dev`), na pasta `myday_app`:

```bash
flutter run --dart-define=API_URL=http://192.168.1.50:3000
```

Para instalar sem cabo (por exemplo, para mostrar a outras pessoas), gerar o APK com o mesmo endereço e passar o ficheiro `build/app/outputs/flutter-apk/app-release.apk` para o telemóvel:

```bash
flutter build apk --dart-define=API_URL=http://192.168.1.50:3000
```

Se a app no telemóvel mostrar *Servidor indisponível*: abrir `http://192.168.1.50:3000/health` no browser do telemóvel. Se não abrir, a Firewall do Windows está a bloquear a porta 3000 (permitir o Node.js nas redes privadas) ou o telemóvel não está na mesma rede.

Verificação e testes:

```bash
flutter analyze
flutter test
```

Contas (da base de dados, com a API a correr e os dois scripts SQL executados: `01_create.sql` e `02_inserts.sql`). Todas usam a palavra-passe `myday123`:

| Perfil | Email | O que se vê |
| --- | --- | --- |
| Estudante | lurdesferraz@myday.pt | Projeto *Preparação para o teste de BD* com 3 registos, Catarina Lopes em *A seguir*, Mariana, Miguel e Sofia em *Seguem-te*, grupos *Estudo de Bases de Dados* e *Jantares de sexta* (criados por ela), desafio *Dezembro produtivo* (A participar), mensagens com o Rodrigo |
| Estudante | catarinalopes@myday.pt | Projeto *Síntese da aspirina no laboratório* com 5 registos e grupo *Laboratório de Química Orgânica* |
| Estudante | ritaalmeida@myday.pt | Projeto *Observação de células ao microscópio* (só amigos) |
| Administradora | carlasebastiao@myday.pt | Painel de administração. O botão *Administradora* do ecrã Entrar preenche este email |
| Administrador | cristianoz@myday.pt | Painel de administração |

- **Administrador:** não tem diário, projetos nem dias seguidos — só gere a app. Ao entrar vai diretamente para o painel com os totais da base de dados, as contas bloqueadas (*Desbloquear*), os desafios com o número de participantes (*Novo* para lançar um desafio), todas as contas com pesquisa (*Bloquear* / *Desbloquear*) e as publicações recentes (*Remover* para moderar). No topo tem a Língua e *Terminar sessão*.
- **Língua:** no Perfil (*Língua*) ou no globo das Boas-vindas. Por agora a app só está traduzida em português de Portugal; as outras línguas aparecem como *Em breve* e não se podem escolher.

Tudo o que se faz na app fica na base de dados: registos, projetos, comentários, favoritos, grupos, mensagens, seguidores e inscrições nos desafios.

## Dependências

- `http` – pedidos à API Node.js.
- `geolocator` – acesso ao GPS do telemóvel (não existe alternativa no SDK do Flutter).
- `flutter_map` e `latlong2` – mapa com o OpenStreetMap (gratuito, sem chave de API).
- `qr_flutter` – desenha o código QR do perfil.
- `share_plus` e `cross_file` – abrem a folha de partilha do telemóvel com a imagem do QR.
- `image_picker` – tira fotos com a câmara ou escolhe-as da galeria.
- `pdf` – cria os PDF do registo e dos dados da conta.
- `record` e `path_provider` – gravam o áudio do registo num ficheiro temporário.
- `url_launcher` – abre o vídeo ou o áudio do registo no leitor do telemóvel.
- `shared_preferences` – guarda no telemóvel as definições do Perfil (língua, localização, microfone, lembretes).
- `flutter_lints` – só em desenvolvimento.

O estado é gerido com `ChangeNotifier` e `ListenableBuilder`, sem pacotes de gestão de estado.

## Créditos

- Tipo de letra Plus Jakarta Sans, licença SIL Open Font License (`assets/fonts/OFL.txt`).
- Fotografias de templates open source com licença MIT (Themefisher, Creative Tim) e fotografias do grupo.
- Ícones: Material Icons, incluídos no Flutter.
- A pasta `web/` já vem com o título **MyDay**, o favicon e os ícones da app (gerados a partir de `assets/icons/logo_icon.png`).
