# MyDay — Memória Descritiva
**Diário de Aprendizagem | Grupo G05**

---

## 1. Enquadramento

Os estudantes adquirem conhecimentos diariamente em diferentes contextos, como salas de aula, bibliotecas, laboratórios ou em casa. No entanto, nem sempre registam aquilo que aprendem ao longo desse percurso.

Esta falta de registo dificulta a recuperação de conteúdos anteriormente estudados, especialmente na preparação para avaliações e no desenvolvimento de projetos académicos.

Neste contexto, surge o **MyDay**, uma aplicação móvel concebida para acompanhar, organizar e valorizar o percurso de aprendizagem dos estudantes.

## 2. Objetivo

O MyDay tem como principal objetivo proporcionar aos estudantes um espaço digital onde possam documentar e acompanhar a sua evolução académica.

A aplicação funciona como um diário de aprendizagem, permitindo criar registos diários através de texto, fotografias, vídeos e áudios. Os conteúdos podem ser organizados por disciplina, projeto e etiquetas, facilitando a sua consulta e recuperação.

Além disso, permite partilhar aprendizagens com outros estudantes, promovendo a colaboração e a troca de conhecimentos.

## 3. Público-alvo

A aplicação destina-se principalmente a estudantes do ensino superior que pretendem organizar os seus estudos, acompanhar o progresso académico e partilhar conhecimentos com colegas.

## 4. Funcionalidades principais

O MyDay disponibiliza um conjunto de funcionalidades organizadas em diferentes áreas:

**Autenticação e conta**
- Criação de conta e início de sessão.
- Gestão do perfil e das definições de privacidade.

**Diário de aprendizagem**
- Visualização dos registos organizados por dia.
- Acompanhamento dos dias consecutivos de estudo.
- Criação de registos com título, descrição e etiquetas.
- Anexação de fotografias, vídeos e áudios.
- Associação de locais, disciplinas e projetos.
- Definição da visibilidade: privado, apenas amigos ou público.

**Registos e interação**
- Consulta detalhada de cada registo.
- Comentários e favoritos.
- Exportação dos registos em PDF.

**Projetos e colaboração**
- Criação e organização de projetos.
- Agrupamento de registos por projeto.
- Criação de grupos de estudo.

**Comunidade**
- Visualização de publicações de outros estudantes.
- Partilha de aprendizagens.
- Participação no desafio da semana.

**Perfil e progresso**
- Consulta de estatísticas de aprendizagem.
- Visualização de conquistas.
- Gestão das preferências e da privacidade.

## 5. Decisões de Design e Usabilidade

O design do MyDay foi desenvolvido com base em princípios de UI/UX (User Interface e User Experience), procurando garantir uma experiência intuitiva, consistente e visualmente agradável.

As principais decisões foram:

- **Identidade visual:** utilização de uma interface escura, com tons de grafite e azul como cor de destaque para as ações principais, seguindo a regra 60-30-10.
- **Conteúdo visual:** utilização de fotografias reais associadas às disciplinas, facilitando o reconhecimento visual dos registos.
- **Tipografia:** utilização da família tipográfica Plus Jakarta Sans, com uma hierarquia consistente de tamanhos e pesos.
- **Navegação:** implementação de uma barra de navegação inferior com quatro áreas principais: Diário, Projetos, Comunidade e Perfil. A criação de novos registos é disponibilizada através de um botão de ação no Diário.
- **Acessibilidade:** preocupação com o contraste entre texto e fundo, alvos de toque com dimensões mínimas de 44 px e mensagens de erro claras, que orientam o utilizador na resolução dos problemas.

## 6. Arquitetura e Tecnologias

A aplicação MyDay é desenvolvida em **Flutter**, utilizando a linguagem de programação **Dart**.

A estrutura do projeto segue o padrão arquitetural **MVC (Model-View-Controller)**, que permite separar as responsabilidades da aplicação em três componentes:

- **Model:** responsável pela representação e gestão dos dados.
- **View:** responsável pela interface gráfica e interação com o utilizador.
- **Controller:** responsável pela lógica de controlo e comunicação entre a interface e os dados.

Esta organização facilita a manutenção, compreensão e evolução do código.

A documentação técnica e os detalhes da implementação encontram-se disponíveis na pasta `04_Documentacao_Tecnica/`.

---

**MyDay | Grupo G05**  
IADE — Universidade Europeia | Ano Letivo 2026/2027