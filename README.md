# MyDay_G05

**MyDay** é um diário de aprendizagem para estudantes universitários. Todos os dias o estudante regista o que aprendeu (texto, fotografias, vídeo ou áudio), guarda o local onde estudou e associa o registo a uma disciplina e a um projeto. Cada registo pode ser privado, só para amigos ou público.

Projeto do grupo **G05** — IADE · Universidade Europeia.

- **App:** Flutter (Dart), arquitetura MVC — `05_Artefactos/myday_app/`
- **API:** Node.js + Express — `05_Artefactos/myday_api/`
- **Base de dados:** MySQL `myday` — `04_Documentacao_Tecnica/sql/`
- **Design:** [Figma — G05_MyDay_D01](https://www.figma.com/design/Z10SqibLprkXmmXoTZuEwg/G05_MyDay_D01?node-id=154-808)

## Índice

1. [Estrutura do repositório](#estrutura-do-repositório)
2. [Mockups (Figma)](#mockups-figma)
3. [Ecrãs](#ecrãs)
4. [Como correr](#como-correr)
5. [Contas de exemplo](#contas-de-exemplo)
6. [Funcionalidades](#funcionalidades)
7. [Segurança e validação](#segurança-e-validação)
8. [Arquitetura (MVC)](#arquitetura-mvc)
9. [API](#api)
10. [Testes](#testes)
11. [Dependências](#dependências)
12. [Créditos](#créditos)

## Estrutura do repositório

| Pasta | Conteúdo |
|---|---|
| `00_Identificacao/` | Identificação do grupo e do projeto (`info.md`) |
| `01_Memoria_Descritiva/` | Memória descritiva do projeto (`memoria.md`) |
| `02_Imagens/` | Ecrãs da aplicação (mockups do Figma), numerados pela ordem do percurso (`img_01.jpg`, `img_02.jpg`, …) |
| `03_Videos/` | `demonstracao.mp4` — demonstração da aplicação a funcionar; `apresentacao.mp4` — apresentação do projeto (a gravar pelo grupo) |
| `04_Documentacao_Tecnica/` | `arquitetura_mvc.md` (arquitetura da app), `sql/01_create.sql` e `sql/02_inserts.sql` (base de dados `myday` e dados de teste) e `relatorios/` (`MyDay_Relatorio_v1.pdf` da proposta e `MyDay_Relatorio_v2.pdf` da versão alfa) |
| `05_Artefactos/` | `myday_app/` (aplicação Flutter), `myday_api/` (API REST em Node.js + Express, ligada ao MySQL `myday`) e `Apresentacoes/` (`apresentacao-01.pptx` da proposta e `apresentacao-02.pptx` do protótipo e versão alfa) |
| `06_Dados_Investigacao/` | Resultados do questionário aos utilizadores (17 respostas anónimas, Google Forms): `questionario_resultados.md` (perguntas, contagens, respostas abertas e conclusões para o MyDay) e `grafico_01.png` a `grafico_11.png` (capturas dos gráficos do Google Forms) |
| `07_Autorizacoes/` | Consentimentos dos participantes e autorizações de uso de imagens |

## Mockups (Figma)

Ecrãs do [Figma — G05_MyDay_D01](https://www.figma.com/design/Z10SqibLprkXmmXoTZuEwg/G05_MyDay_D01?node-id=154-808), na versão com a **Lurdes Ferraz** como estudante. Estão em `02_Imagens/`, numerados pela ordem do percurso.

<table>
<tr>
<td align="center"><img src="02_Imagens/img_01.jpg" width="190" alt="Abertura"><br><sub>01 · Abertura</sub></td>
<td align="center"><img src="02_Imagens/img_02.jpg" width="190" alt="Boas-vindas"><br><sub>02 · Boas-vindas</sub></td>
<td align="center"><img src="02_Imagens/img_03.jpg" width="190" alt="Entrar"><br><sub>03 · Entrar</sub></td>
<td align="center"><img src="02_Imagens/img_04.jpg" width="190" alt="Criar conta"><br><sub>04 · Criar conta</sub></td>
</tr>
<tr>
<td align="center"><img src="02_Imagens/img_05.jpg" width="190" alt="Explorar (convidado)"><br><sub>05 · Explorar (convidado)</sub></td>
<td align="center"><img src="02_Imagens/img_06.jpg" width="190" alt="Diário"><br><sub>06 · Diário</sub></td>
<td align="center"><img src="02_Imagens/img_07.jpg" width="190" alt="Mapa"><br><sub>07 · Mapa</sub></td>
<td align="center"><img src="02_Imagens/img_08.jpg" width="190" alt="Projetos"><br><sub>08 · Projetos</sub></td>
</tr>
<tr>
<td align="center"><img src="02_Imagens/img_09.jpg" width="190" alt="Projetos depois dos testes"><br><sub>09 · Projetos depois dos testes</sub></td>
<td align="center"><img src="02_Imagens/img_10.jpg" width="190" alt="Comunidade · A seguir"><br><sub>10 · Comunidade · A seguir</sub></td>
<td align="center"><img src="02_Imagens/img_11.jpg" width="190" alt="Comunidade · Descobrir"><br><sub>11 · Comunidade · Descobrir</sub></td>
<td align="center"><img src="02_Imagens/img_12.jpg" width="190" alt="Comunidade · Grupos"><br><sub>12 · Comunidade · Grupos</sub></td>
</tr>
<tr>
<td align="center"><img src="02_Imagens/img_13.jpg" width="190" alt="Perfil"><br><sub>13 · Perfil</sub></td>
<td align="center"><img src="02_Imagens/img_14.jpg" width="190" alt="Língua"><br><sub>14 · Língua</sub></td>
</tr>
</table>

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
| Ler o código QR de um colega | `lib/screens/scan_qr_screen.dart` |
| Perfil de outra pessoa (depois de ler o QR) | `lib/screens/person_screen.dart` |
| Conversa do grupo | `lib/screens/group_chat_screen.dart` |
| Administração (o ecrã principal do administrador) | `lib/screens/admin_screen.dart` |

## Como correr

É preciso o **MySQL** (5.7 ou mais recente), o **Node.js** e o **Flutter 3.29** ou mais recente.

### 1. Base de dados e API

1. **Base de dados.** Os scripts estão em `04_Documentacao_Tecnica/sql/`: `01_create.sql` (tabelas e chaves estrangeiras) e `02_inserts.sql` (dados de exemplo: 15 utilizadores, 2 administradores, projetos, notas, grupos, mensagens e desafios). No MySQL Workbench, abre e executa `01_create.sql` e depois `02_inserts.sql`. Para voltar aos dados iniciais, corre `drop database myday;` e volta a executar os dois.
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

### 2. App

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

## Contas de exemplo

Contas (da base de dados, com a API a correr e os dois scripts SQL executados: `01_create.sql` e `02_inserts.sql`). Todas usam a palavra-passe `myday123`:

| Perfil | Email | O que se vê |
| --- | --- | --- |
| Estudante | lurdesferraz@myday.pt | Projeto *Preparação para o teste de BD*, **14 registos** (todos com fotografia) e **11 dias seguidos** até 12 de dezembro, com as recompensas de 3 e 7 dias, Catarina Lopes, Diogo Martins, Mariana Costa e Tiago Moreira em *A seguir* (IADE e FCUL), Miguel, Sofia, Ana, Rita e João em *Seguem-te*, grupos *Estudo de Bases de Dados* e *Jantares de sexta* (criados por ela; no segundo, a conversa sobre o jantar de fim de semestre), desafio *Dezembro produtivo* (A participar), mensagens com o Rodrigo |
| Estudante | catarinalopes@myday.pt | Projeto *Síntese da aspirina no laboratório* com 8 registos (5 públicos) e grupo *Laboratório de Química Orgânica* |
| Estudante | ritaalmeida@myday.pt | Projeto *Observação de células ao microscópio* (só amigos), com 4 registos privados |
| Administradora | carlasebastiao@myday.pt | Painel de administração. O botão *Administradora* do ecrã Entrar preenche este email |
| Administrador | cristianoz@myday.pt | Painel de administração |

- **Administrador:** não tem diário, projetos nem dias seguidos — só gere a app. Ao entrar vai diretamente para o painel com os totais da base de dados, as contas bloqueadas (*Desbloquear*), os desafios com o número de participantes (*Novo* para lançar um desafio), todas as contas com pesquisa (*Bloquear* / *Desbloquear*) as publicações recentes (*Remover* para moderar), a estatística dos seguidores e as disciplinas. No topo tem a foto (para a mudar), a Língua e *Terminar sessão*.

Os seguidores misturam instituições e cursos: os estudantes de Química e Biologia da FCUL seguem estudantes de Engenharia Informática do IADE e o contrário, por isso o *A seguir* e o *Descobrir* mostram registos públicos das duas instituições.

Os inserts têm 26 registos, todos com uma fotografia (imagens da app): Lurdes com 14 (3 públicos e 11 privados em dias seguidos até 12 de dezembro), Catarina com 8 (5 públicos e 3 privados de 7 a 9 de dezembro) e Rita com 4 privados (2 a 5 de dezembro). A sequência conta até hoje: noutro dia, só continua se houver um registo em cada dia.

**Registos no perfil:** no teu perfil contam todos os teus registos; no de outra pessoa só contam os que podes ver (públicos e, se a seguires, os "só amigos"). Por exemplo, a Catarina vê 3 registos no perfil da Lurdes. O administrador vê sempre o total.

Tudo o que se faz na app fica na base de dados: registos, projetos, comentários, favoritos, grupos, mensagens, seguidores e inscrições nos desafios.

## Funcionalidades

- **GPS e nome do local:** o botão *Local* do novo registo vai buscar a posição atual do telemóvel (é preciso a permissão de localização e o interruptor *Localização* ativo no Perfil). A app procura o nome do sítio no OpenStreetMap (por exemplo *IADE, Lisboa*) e é esse nome que aparece no registo; sem internet ficam as coordenadas. Tocar na linha *Local* (ou no botão *Local*) dá três escolhas: *Usar a minha localização (GPS)*, *Escrever o local* à mão (ex.: *Biblioteca do IADE*, sem coordenadas, por isso não aparece no mapa) ou *Tirar o local*.
- **Disciplina do registo:** vem do projeto (na base de dados a nota só tem `nta_prj_id`). Tocar na linha *Disciplina* explica isso e, nos projetos próprios, *Mudar a disciplina do projeto* abre o *Editar projeto*.
- **Fotografias:** o botão *Foto* deixa tirar uma foto (*Câmara*), escolher da *Galeria* (pacote `image_picker`) ou usar uma das fotografias da app, organizadas em Matemática, Bases de Dados, Programação, Química e Estudo. Cada registo pode ter até 5 fotografias, que aparecem lado a lado no formulário (com um X para tirar cada uma) e, no detalhe, a passar para o lado com a indicação 1/3. As fotos são enviadas para a API depois de o registo ser criado; a primeira é a que aparece no diário e no mapa. Ao editar um registo dá para mudar tudo: título, texto, projeto, tags, local, visibilidade, foto, vídeo e áudio. Um registo sem fotografia não mostra imagem (aparece o ícone de nota), para os registos da mesma disciplina não ficarem todos iguais.
- **Detalhe do projeto:** toca num projeto (ou no chip do projeto num registo) para ver a descrição, os números, as disciplinas e os registos, e criar um registo já associado a esse projeto.
- **Mapa:** em Diário → *Mapa*, ou *Ver no mapa* num registo. Mostra os registos com posição GPS sobre o OpenStreetMap; tocar num marcador mostra o registo.
- **Calendário com recompensas:** em Diário → *Calendário*, ou no cartão dos dias seguidos. Mostra o mês com os dias com registo, a sequência atual e a melhor, a barra de progresso até à próxima recompensa e as medalhas (3, 7, 14, 30, 60 e 100 dias seguidos). Tocar num dia mostra os registos desse dia.
- **Apagar conta:** no Perfil, *Apagar conta* pede confirmação e apaga a conta na base de dados com todos os dados dela (`DELETE /auth/eu`). A conta de administrador não pode ser apagada.
- **Novo projeto:** em Projetos → *Novo*: nome (obrigatório, até 40 caracteres e sem repetir), descrição, disciplina (ou *Sem disciplina*), visibilidade e capa: uma imagem da app ou uma foto da câmara ou da galeria. No detalhe de um projeto seu, o dono pode *Mudar capa*, *Editar* (nome, descrição, disciplina, visibilidade e capa) e *Apagar* (com confirmação; apaga também os registos, fotos e comentários). Dois projetos nunca mostram a mesma capa. Ao criar abre o detalhe do projeto, onde *Novo registo neste projeto* adiciona registos. O número de registos e a última atividade de cada projeto são calculados a partir dos registos, e um registo novo herda a disciplina do projeto.
- **Pesquisa:** lupa no Diário. Procura em registos (título, texto, tags, projeto, disciplina), projetos, grupos e pessoas, sem ligar a maiúsculas nem acentos.
- **Notificações:** sino no Diário, com ponto azul quando há notificações por ler. Mostra mensagens por ler, comentários nos registos, lembretes dos grupos, o desafio da semana e a sequência de dias. Tocar abre o ecrã certo; *Marcar todas como lidas* limpa o ponto.
- **Grupos de estudo:** em Projetos → *Ver todos* (os meus grupos e outros grupos) ou tocando num grupo. O detalhe mostra a descrição, o dono, os números, o lembrete do grupo (só o dono o liga/desliga) e os membros com o papel *Dono* ou *Membro*; dá para entrar ou sair do grupo e enviar mensagem a qualquer membro. No separador *Grupos*, o botão *Novo grupo* cria um grupo (nome e descrição) e quem o cria fica como dono. Só o dono vê *Adicionar membros*, que abre a lista de pessoas, o botão para remover cada membro e, no topo, os botões para *Editar* (nome e descrição) e *Apagar* o grupo (com confirmação). O lembrete do grupo também só o dono o liga e desliga; os outros membros deixam de o ver desligando os *Lembretes* no Perfil. Na conversa do grupo, um toque longo numa mensagem apaga-a (as próprias, ou qualquer uma se for o dono). Os membros têm o botão *Conversa do grupo*, onde todos leem e escrevem, como no WhatsApp: a foto de quem escreveu aparece ao lado do balão e o nome dentro dele, com uma cor por pessoa (sem números de telefone). As mensagens novas aparecem de 5 em 5 segundos. Quando há mensagens novas, o botão mostra quantas são (*Conversa do grupo · 2 novas*) e aparece uma notificação. A app guarda no telemóvel a última mensagem vista em cada grupo e procura mensagens novas de 30 em 30 segundos.
- **Mensagens com grupos:** o ecrã *Mensagens* mostra as conversas privadas e as conversas dos grupos de que fazes parte, todas juntas e da mais recente para a mais antiga, como no WhatsApp. Cada grupo mostra quem escreveu por último e as mensagens por ler, que também contam no ponto vermelho do botão *Mensagens*. Os grupos continuam em Projetos, com os membros e os projetos partilhados.
- **Vídeo e áudio:** no novo registo, *Vídeo* grava com a câmara (até 30 segundos) ou escolhe da galeria, e *Áudio* abre um gravador (até 2 minutos). Um registo pode ter um vídeo e um áudio (até 20 MB cada), enviados para a API depois de o registo ser criado. Carregar outra vez no botão tira-o. No detalhe, *Ver vídeo* ou *Ouvir* abre-o no leitor do telemóvel. Com o *Microfone* desligado no Perfil, estes botões mostram um aviso.
- **Exportar em PDF:** no detalhe de um registo, o botão de exportar cria um PDF com a foto, o texto, o local, as tags e os comentários. No Perfil, *Exportar os meus dados* cria um PDF com a conta e todos os registos do diário. Nos dois casos abre a folha de partilha do telemóvel (guardar nos ficheiros, enviar por email…).
- **Estado dos desafios (Administração):** cada desafio tem um botão com a ação para o seu estado: *Começar agora* (agendado), *Terminar agora* (ativo) ou *Reabrir* (terminado), com confirmação. O estado é calculado pelas datas, por isso a API muda as datas: começar põe o início em hoje, terminar põe o fim em ontem e reabrir deixa-o ativo mais 7 dias.
- **Estatística dos seguidores (Administração):** o ecrã de Administração mostra as medidas em destaque (média, mediana, moda, desvio-padrão e variância), um gráfico de barras das frequências, o diagrama dos quartis com o limite e os valores atípicos (com a foto de cada estudante) e a tabela de frequências (x, nᵢ, fᵢ, Nᵢ). Os cálculos são feitos na API (`src/utils/estatistica.js`).
- **Disciplinas (Administração):** o administrador cria disciplinas (nome e área) e apaga as que não são usadas por nenhum projeto.
- **Definições do Perfil:** ficam guardadas no telemóvel. Com a *Localização* desligada o registo não pede a posição; com o *Microfone* desligado não se junta vídeo nem áudio; com os *Lembretes* desligados saem das notificações os lembretes dos grupos e da sequência de dias.
- **Apagar comentários e mensagens:** no detalhe de um registo, *Apagar* por baixo de um comentário (quem o escreveu ou o dono do registo). Num chat privado, um toque longo numa mensagem que enviaste apaga-a para as duas pessoas. Tudo com confirmação.
- **Mensagens:** botão de mensagens na Comunidade (com um ponto azul quando há mensagens por ler). Mostra as conversas da mais recente para a mais antiga, com o número de mensagens por ler; o lápis inicia uma conversa nova. No chat as mensagens ficam agrupadas por dia e a última enviada mostra se já foi *Lida*. O convidado é convidado a criar conta. As mensagens novas aparecem sem sair da app: com a conversa aberta a app procura-as de 5 em 5 segundos, na lista de 10 em 10 (ou ao puxar a lista para baixo) e no resto da app de 30 em 30.
- **Seguidores e pessoas:** no Perfil, tocar em *Seguidores* ou *A seguir* abre a lista dessas pessoas, com pesquisa por nome, curso ou instituição e o botão *Seguir* / *A seguir*. Na Comunidade, o *Descobrir* mostra os registos públicos de toda a gente (IADE, FCUL e qualquer outra instituição) e a secção *Pessoas no MyDay*, com quem ainda não segues e *Ver todas*. Tocar numa pessoa (também na Pesquisa) abre o perfil dela, com *Seguir* e *Enviar mensagem*.
- **Código QR do perfil:** o botão pequeno de QR no Perfil mostra o código (`myday://perfil/<id>`) e permite partilhá-lo (imagem + link). *Ler o código QR de um colega* abre a câmara; ao ler o QR de outra pessoa abre o perfil dela, com *Seguir* / *Deixar de seguir* e *Enviar mensagem*.
- **Editar o perfil e mudar a palavra-passe:** no Perfil, o lápis ao lado do nome abre *Editar perfil* (nome, curso e instituição; o email não muda) e, em *Privacidade e permissões*, *Mudar palavra-passe* pede a atual, a nova (8+ caracteres) e a confirmação.
- **Foto de perfil:** no Perfil (e no painel de Administração) toca-se na foto para tirar outra, escolher da galeria ou tirar a foto. A foto nova aparece logo em toda a app: publicações, grupos, conversas e contas do admin.
- **Língua:** no Perfil (*Língua*) ou no globo das Boas-vindas. A app está em **português** e **inglês**; o francês aparece como *Em breve*. Os textos estão em `lib/utils/english_texts.dart` e a função `tr()` traduz cada texto; as datas, as disciplinas e os erros da API também mudam. O que os utilizadores escrevem fica como foi escrito.
- **Convidado:** sem conta, vê a Comunidade (*Explorar*) e os projetos públicos, mas não pode criar nem alterar nada; o Diário e o Perfil pedem conta.
- Todos os ecrãs secundários têm botão de voltar; nos separadores, o voltar regressa ao Diário.

## Segurança e validação

- **Login na base de dados:** o email e a palavra-passe são confirmados pela API na tabela `utilizador` (palavras-passe com bcrypt). A API devolve um token de sessão, que a app envia em todos os pedidos.
- **Bloqueio da conta:** à 3.ª palavra-passe errada a conta fica bloqueada na base de dados (`uti_tentativas`). O administrador desbloqueia-a no painel dele.
- **Entrar e criar conta:** sem código de confirmação — com a palavra-passe certa (ou a conta criada) a sessão começa logo. O administrador vai diretamente para o painel de administração; os estudantes para o Diário.
- **Sessão guardada:** no Entrar, a caixa *Manter sessão iniciada* (desmarcada por defeito) guarda o token da sessão no telemóvel (`shared_preferences`); a palavra-passe nunca é guardada. Sem a caixa marcada, a sessão acaba quando a app fecha. Ao abrir a app outra vez, a Abertura confirma-o na API (`GET /auth/eu`) e entra diretamente no Diário (ou na Administração), sem pedir a palavra-passe. *Terminar sessão* apaga o token.
- **Sessão terminada:** o token dura 8 horas. Quando a API responde 401 a um pedido com sessão (token expirado ou conta apagada), a app termina a sessão, abre o ecrã Entrar e mostra o aviso *A sessão terminou. Entra outra vez.* A palavra-passe errada no Entrar não conta como sessão terminada.
- **Recuperar palavra-passe:** email da conta e nova palavra-passe, sem código de confirmação (também desbloqueia a conta).
- Os erros aparecem num popup e os campos em falta ou inválidos ficam a vermelho, com a mensagem e um ícone de aviso por baixo (como no mockup). No Criar conta, o nome bem preenchido mostra um visto verde.
- No Entrar, os botões *Convidado* e *Administradora* (mockup 03) entram como convidado ou preenchem o email da administradora.

`POST /auth/login` confirma o email e a palavra-passe na tabela `utilizador` e devolve um **token** (JWT, válido 8 horas) e os dados da conta. A app envia esse token em todos os pedidos, no cabeçalho `Authorization: Bearer <token>`.

- **Palavras-passe:** são guardadas com **bcrypt**. Os dados de exemplo (`02_inserts.sql`) têm `myday123` em texto simples; no primeiro login certo de cada conta, a API substitui-a pelo hash.
- **Bloqueio:** cada palavra-passe errada soma 1 a `uti_tentativas`. À 3.ª seguida a conta fica bloqueada (423) até um administrador a desbloquear. Um login certo volta a pôr 0.
- **Administrador:** é quem está na tabela `admin` (Carla Sebastião e Cristiano Zanzala).
- **Permissões:** criar projetos e criar, editar ou apagar notas exige sessão; as notas só podem ser alteradas pelo dono do projeto (ou por um administrador), senão a resposta é 403.
- **Quem vê o quê:** sem sessão (convidado) só se veem notas e projetos públicos. Com sessão vêem-se os próprios, os públicos, os "só amigos" de quem se segue e os projetos partilhados contigo (tabela `partilha`). O administrador vê tudo.
- **Comentários:** na base de dados um comentário pertence a uma partilha (`com_par_id`). Quem comenta um registo sem ter partilha nesse projeto recebe uma partilha "ver" automaticamente.
- **Mensagens de grupo:** a tabela `mensagem` tem a coluna `msg_gru_id`. Uma mensagem privada tem `msg_destinatario_id`; uma mensagem de grupo tem `msg_gru_id` e fica sem destinatário.
- **Ficheiros:** a tabela `ficheiro` tem a coluna `fic_nta_id`, que liga cada foto à nota (e `fic_prj_id` ao projeto, para as capas). Os ficheiros enviados ficam em `uploads/notas/<id>/`, `uploads/capas/<id>/` e `uploads/perfis/<id>/` (fora do Git) e saem do disco quando a nota ou a conta é apagada.
- **Fotos:** `uti_foto` guarda o caminho (`uploads/fotos/diogomartins.jpg`). A API serve a pasta `uploads/` e só devolve o endereço se o ficheiro existir; sem ficheiro, a app mostra as iniciais.

## Arquitetura (MVC)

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

A API segue o mesmo padrão:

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

## API

### Ligação entre a app e a API

Todos os dados vêm da base de dados `myday` através da API Node.js em `05_Artefactos/myday_api` (`lib/data/myday_api.dart`, pacote `http`): contas, projetos, disciplinas, registos, comunidade, comentários, favoritos, grupos, mensagens, desafios e fotos das pessoas.

| Ação na app | Pedido |
| --- | --- |
| Abrir o Diário / puxar para atualizar | `GET /projetos`, `GET /disciplinas`, `GET /notas` |
| Abrir um registo (comentários) | `GET /notas/:id` |
| Guardar um registo novo | `POST /notas` |
| Editar (lápis no detalhe do registo) | `PUT /notas/:id` |
| Apagar (caixote no detalhe, com confirmação) | `DELETE /notas/:id` |
| Criar projeto | `POST /projetos` |
| Mudar a capa de um projeto | `PUT /projetos/:id/capa` |
| Editar e apagar um projeto (botões no detalhe do projeto) | `PUT` e `DELETE /projetos/:id` |
| Mudar ou tirar a foto de perfil | `PUT` e `DELETE /auth/eu/foto` |
| Disciplinas (administração) | `GET` e `POST /disciplinas`, `DELETE /disciplinas/:id` |
| Ler o QR de um colega (perfil, seguir) | `GET /pessoas/:id`, `PUT` e `DELETE /pessoas/:id/seguir` |
| Entrar / criar conta | `POST /auth/login`, `POST /auth/registo` |
| Administração | `GET /admin/resumo`, `GET /utilizadores`, `PATCH /utilizadores/:id/bloquear` e `/desbloquear`, `GET` e `POST /desafios`, `PATCH /desafios/:id/estado`, `GET /admin/estatisticas/seguidores`, `GET /admin/publicacoes`, `DELETE /notas/:id` |
| Comunidade (A seguir, Descobrir, pesquisa) | `GET /comunidade?feed=…&q=…` |
| Descobrir: *Seguem-te*, *Pessoas no MyDay* e *Seguir* | `GET /pessoas` (campos `sigo` e `segueMe`), `PUT` e `DELETE /pessoas/:id/seguir` |
| Perfil: listas de *Seguidores* e *A seguir* | `GET /pessoas` (filtradas por `segueMe` e `sigo`) |
| Comunidade › Grupos | `GET /grupos` |
| Desafio (do mês ou da semana), *Participar* / *A participar* | `GET /desafios/atual` (campo `participo`), `POST /desafios/:id/participar` |
| Comentar / favoritar um registo | `POST /notas/:id/comentarios`, `PUT` e `DELETE /notas/:id/favorito` |
| Grupos de estudo (entrar, sair, lembrete) | `GET /grupos`, `POST` e `DELETE /grupos/:id/membros`, `PATCH /grupos/:id/lembrete` |
| Conversa do grupo | `GET` e `POST /grupos/:id/mensagens` |
| Criar grupo, adicionar e remover membros | `POST /grupos`, `POST` e `DELETE /grupos/:id/membros/:utilizadorId` |
| Mensagens | `GET /mensagens`, `POST /mensagens`, `PATCH /mensagens/lidas/:contactoId` |
| Perfil (contadores) e pessoas | `GET /pessoas/:id`, `GET /pessoas` |
| Recuperar a palavra-passe | `POST /auth/recuperar` |
| Editar o perfil / mudar a palavra-passe | `PUT /auth/eu`, `PUT /auth/eu/password` |
| Fotos das pessoas | `GET /uploads/fotos/…` (sem foto, a app mostra as iniciais) |
| Fotografia de um registo (app, câmara ou galeria) | `POST /notas/:id/ficheiros`; aparece com `GET /uploads/notas/…` |

O **Diário** mostra só os registos dos projetos de quem entrou, e só nesses projetos se podem criar, editar ou apagar registos (o administrador pode alterar todos). Os projetos dos outros continuam visíveis em *Projetos*.

Estados da interface: **a carregar** (indicador), **vazio** (mensagem e botão para criar), **erro** (mensagem e *Tentar novamente*) e **sucesso** (lista e mensagem de confirmação). Os botões *Guardar* e *Criar projeto* mostram um indicador enquanto o pedido decorre e não deixam carregar duas vezes; os erros da API aparecem num aviso.

Endereço da API: `http://localhost:3000` no browser e no Windows, `http://10.0.2.2:3000` no emulador Android. Num telemóvel real, ver *No telemóvel Android* em [Como correr](#como-correr).

A fotografia, o vídeo e o áudio de cada registo são guardados na tabela `ficheiro` (coluna `fic_nta_id`) e os ficheiros na pasta `uploads/notas/` da API. A capa do projeto também fica na tabela `ficheiro` (com `fic_tipo = 'capa'`): pode ser uma imagem da app ou uma foto enviada (`uploads/capas/`). A foto de perfil fica em `uti_foto` (`uploads/perfis/`).

### Rotas

🔒 = precisa de sessão (`Authorization: Bearer <token>`).

| Método | Rota | O que faz | Respostas |
| --- | --- | --- | --- |
| GET | `/health` | Confirma a ligação à BD | 200, 503 |
| POST | `/auth/login` | Entra (`email`, `password`); devolve `token` e `utilizador` | 200, 400, 401, 423 |
| POST | `/auth/registo` | Cria conta (`nome`, `email`, `password` com 8+ caracteres, `curso` e `instituicao` opcionais) | 201, 400, 409 |
| GET | `/auth/eu` 🔒 | Dados de quem tem a sessão | 200, 401 |
| PUT | `/auth/eu/foto` 🔒 | Muda a foto de perfil (`extensao`, `conteudo` em base64; jpg, png, webp ou heic até 5 MB), guardada em `uploads/perfis/<id>/` | 200, 400, 401 |
| PUT | `/auth/eu` 🔒 | Muda o `nome`, o `curso` e a `instituicao` (os campos que não vêm ficam como estavam; texto vazio apaga o curso ou a instituição). O email não muda | 200, 400, 401 |
| PUT | `/auth/eu/password` 🔒 | Muda a palavra-passe com a sessão iniciada (`atual`, `nova` com 8+ caracteres e diferente da atual). A atual errada dá 400 | 204, 400, 401 |
| DELETE | `/auth/eu/foto` 🔒 | Tira a foto de perfil (a app mostra as iniciais) | 200, 401 |
| DELETE | `/auth/eu` 🔒 | Apaga a conta de quem tem a sessão e todos os dados dela (projetos, notas, grupos criados, mensagens, seguidores…), numa transação. Os administradores não podem apagar a conta | 204, 401, 403 |
| GET | `/utilizadores` 🔒 | Lista das contas com `bloqueado` (só administradores) | 200, 401, 403 |
| PATCH | `/utilizadores/:id/desbloquear` 🔒 | Põe `uti_tentativas` a 0 (só administradores) | 204, 403, 404 |
| PATCH | `/utilizadores/:id/bloquear` 🔒 | Bloqueia a conta (`uti_tentativas` = 3); um administrador não pode ser bloqueado | 204, 400, 403, 404 |
| GET | `/admin/estatisticas/seguidores` 🔒 | Estatística do número de seguidores por estudante: tabela de frequências, média, mediana, moda, variância, desvio-padrão, quartis e valores atípicos (só administradores) | 200, 403 |
| GET | `/admin/publicacoes` 🔒 | As 20 publicações mais recentes (públicas e "só amigos") para moderar; remover com `DELETE /notas/:id` | 200, 403 |
| GET | `/admin/resumo` 🔒 | Totais de utilizadores, projetos, notas, contas bloqueadas e desafios a decorrer (só administradores) | 200, 401, 403 |
| GET | `/desafios` | Lista os desafios, com o criador, o estado (`agendado`, `ativo`, `terminado`) e o número de participantes | 200 |
| POST | `/desafios` 🔒 | Cria um desafio (`titulo`, `descricao`, `inicio` e `fim` em AAAA-MM-DD; só administradores) | 201, 400, 401, 403 |
| GET | `/comunidade` | Feed: `?feed=seguir` (quem sigo), `descobrir` (todas as públicas das outras pessoas, de qualquer curso ou instituição) ou `grupos`, e `&q=` para pesquisar. Sem sessão, só públicas | 200 |
| POST | `/notas/:id/comentarios` 🔒 | Comenta (`texto`); devolve os comentários da nota | 201, 400, 401, 404 |
| DELETE | `/notas/:id/comentarios/:comentarioId` 🔒 | Apaga um comentário (quem o escreveu, o dono do registo ou um administrador); devolve os comentários que ficam | 200, 400, 401, 403, 404 |
| PUT / DELETE | `/notas/:id/favorito` 🔒 | Marca / tira dos favoritos; devolve a nota com `favoritos` e `favorito` | 200, 401, 404 |
| GET | `/desafios/atual` | Desafio da semana (o mais curto dos que estão a decorrer), com `participo` | 200 |
| POST | `/desafios/:id/participar` 🔒 | Inscreve no desafio (`utilizador_desafio`) | 204, 401, 404 |
| PATCH | `/desafios/:id/estado` 🔒 | O administrador muda o estado (`ativo` ou `terminado`). Como o estado é calculado pelas datas, `ativo` começa o desafio hoje (e reabre-o por 7 dias se já tinha terminado) e `terminado` acaba-o ontem | 200, 400, 403, 404 |
| GET | `/grupos` 🔒 | Grupos com membros, lembrete e número de projetos partilhados entre membros | 200, 401 |
| POST / DELETE | `/grupos/:id/membros` 🔒 | Entrar / sair do grupo (o dono não sai) | 200, 400, 401, 404 |
| PATCH | `/grupos/:id/lembrete` 🔒 | Liga ou desliga o lembrete (`ativo`), só o dono. Cada membro pode deixar de o ver com o interruptor *Lembretes* do Perfil | 200, 403, 404 |
| POST | `/grupos` 🔒 | Cria um grupo (`nome`, `descricao`); quem o cria fica como dono | 201, 400, 401 |
| PUT | `/grupos/:id` 🔒 | O dono muda o `nome` e a `descricao` (os campos que não vêm ficam como estavam) | 200, 400, 403, 404 |
| DELETE | `/grupos/:id` 🔒 | O dono (ou um administrador) apaga o grupo com as mensagens, o lembrete e os membros | 204, 403, 404 |
| POST | `/grupos/:id/membros/:utilizadorId` 🔒 | O dono adiciona uma pessoa ao grupo | 201, 403, 404, 409 |
| DELETE | `/grupos/:id/membros/:utilizadorId` 🔒 | O dono remove uma pessoa do grupo (não se pode remover o dono) | 200, 400, 403, 404 |
| GET | `/grupos/:id/mensagens` 🔒 | Conversa do grupo, com o autor de cada mensagem (só membros) | 200, 403, 404 |
| POST | `/grupos/:id/mensagens` 🔒 | Escreve na conversa do grupo (`texto`); devolve a conversa | 201, 400, 403, 404 |
| DELETE | `/grupos/:id/mensagens/:mensagemId` 🔒 | Apaga uma mensagem da conversa do grupo (quem a escreveu ou o dono do grupo) | 204, 400, 403, 404 |
| GET | `/mensagens` 🔒 | Mensagens de quem tem a sessão, com o contacto | 200, 401 |
| POST | `/mensagens` 🔒 | Envia (`destinatarioId`, `texto`) | 201, 400, 401 |
| PATCH | `/mensagens/lidas/:contactoId` 🔒 | Marca como lidas as mensagens recebidas desse contacto | 204, 401 |
| DELETE | `/mensagens/:id` 🔒 | Apaga uma mensagem privada (só quem a enviou; sai para os dois); devolve as conversas | 200, 400, 403, 404 |
| GET | `/pessoas` 🔒 | Pessoas (sem administradores) com registos, seguidores, a seguir, se as segues (`sigo`) e se te seguem (`segueMe`) | 200, 401 |
| GET | `/pessoas/:id` 🔒 | Perfil de uma pessoa com os contadores | 200, 404 |
| PUT / DELETE | `/pessoas/:id/seguir` 🔒 | Seguir / deixar de seguir | 200, 400, 404 |
| POST | `/auth/recuperar` | Muda a palavra-passe (`email`, `password`) e desbloqueia a conta, sem código de confirmação | 204, 400, 404 |
| GET | `/uploads/fotos/:ficheiro` | Fotos dos utilizadores | 200, 404 |
| GET | `/uploads/notas/:id/:ficheiro` | Fotos enviadas para os registos | 200, 404 |
| GET | `/projetos` | Lista os projetos que podes ver, com dono, disciplina e `capa` | 200 |
| POST | `/projetos` 🔒 | Cria um projeto de quem tem a sessão (`nome`, `descricao`, `visibilidade`, `disciplinaId` e `capa` opcionais). A capa é uma imagem da app (`assets/images/...`) e fica na tabela `ficheiro` com `fic_tipo = 'capa'` | 201, 400, 401 |
| GET | `/projetos/:id` | Um projeto, se o puderes ver (senão 404) | 200, 400, 404 |
| PUT | `/projetos/:id` 🔒 | Edita o projeto (só o dono ou um administrador): `nome`, `descricao`, `visibilidade` e `disciplinaId` (`null` tira a disciplina). Os campos que não vêm ficam como estavam | 200, 400, 401, 403, 404 |
| DELETE | `/projetos/:id` 🔒 | Apaga o projeto (só o dono ou um administrador) com os registos, comentários, favoritos, ficheiros e partilhas, numa transação | 204, 401, 403, 404 |
| PUT | `/projetos/:id/capa` 🔒 | Muda a capa (só o dono): `{ caminho: 'assets/images/…' }` ou uma foto `{ extensao, conteudo }` em base64, guardada em `uploads/capas/<id>/` | 200, 400, 403, 404 |
| GET | `/disciplinas` | Lista as disciplinas, com o número de projetos que usam cada uma | 200 |
| POST | `/disciplinas` 🔒 | Cria uma disciplina (`nome`, `area`; só administradores) | 201, 400, 403 |
| DELETE | `/disciplinas/:id` 🔒 | Apaga uma disciplina que não é usada em projetos nem por estudantes (só administradores) | 204, 400, 403, 404 |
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

### Testar no Postman

A coleção `postman/MyDay_API.postman_collection.json` tem 79 pedidos, organizados em pastas: Estado, Contas, Projetos, Notas (CRUD), Comunidade, Desafios, Pessoas, Grupos, Mensagens e Administração.

1. No Postman: **Import** → escolher o ficheiro.
2. Com a API a correr, abrir **1. Contas** e enviar **Entrar como estudante** e **Entrar como administradora**. Os tokens ficam nas variáveis `token` e `tokenAdmin` e os outros pedidos usam-nos sozinhos.
3. Para testar tudo de uma vez: botão direito na coleção → **Run collection**. Cada pedido confirma o código de resposta esperado (200, 201, 204, 400, 401, 403, 404, 409).

O CRUD das notas usa um projeto criado na pasta 2, por isso não estraga os dados de exemplo. Se a porta no `.env` não for a 3000, muda a variável `baseUrl` da coleção.

### Problemas comuns

| Mensagem | Causa |
| --- | --- |
| `A base de dados não está disponível.` (503) | MySQL desligado, palavra-passe errada no `.env` ou BD `myday` não criada |
| `EADDRINUSE` ao arrancar | A porta 3000 já está ocupada: muda `PORT` no `.env` |
| Acentos trocados (`QuÃ­mica`) | Os scripts foram executados sem UTF-8: no Workbench volta a executá-los |
| Aviso "não há JWT_SECRET no .env" ao arrancar | A API funciona; para as sessões não acabarem quando a reinicias, acrescenta `JWT_SECRET=uma frase só tua` ao `.env` |
| Conta bloqueada (423) e sem administrador à mão | No Workbench: `update utilizador set uti_tentativas = 0 where uti_email = '...';` |

## Testes

Na pasta `05_Artefactos/myday_app`:

```bash
flutter analyze
flutter test
```

Os testes (`test/controllers_test.dart`) usam uma API falsa (`test/fake_api.dart`) e não precisam da API nem da base de dados. A API testa-se com a coleção do Postman (ver acima).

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
- `shared_preferences` – guarda no telemóvel as definições do Perfil (língua, localização, microfone, lembretes) e o token da sessão.
- `mobile_scanner` – lê o código QR do perfil de um colega com a câmara.
- `flutter_lints` – só em desenvolvimento.

O estado é gerido com `ChangeNotifier` e `ListenableBuilder`, sem pacotes de gestão de estado.

## Créditos

- Tipo de letra Plus Jakarta Sans, licença SIL Open Font License (`assets/fonts/OFL.txt`).
- Fotografias de templates open source com licença MIT (Themefisher, Creative Tim) e fotografias do grupo.
- Ícones: Material Icons, incluídos no Flutter.
- A pasta `web/` já vem com o título **MyDay**, o favicon e os ícones da app (gerados a partir de `assets/icons/logo_icon.png`).
