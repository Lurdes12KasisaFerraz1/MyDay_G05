-- MyDay · dados do mockup final (Figma).
-- Executar depois de 01_create.sql e 02_inserts.sql.
--
-- Deixa a base de dados como nos ecrãs do mockup:
--   - Lurdes Ferraz (id 2) é a estudante principal: Diário com 12 dias
--     seguidos, três projetos, dois grupos, seguidores e mensagens.
--   - Carla Sebastião (id 1) passa a ser a administradora.
--   - Catarina Lopes aparece em "A seguir" com o Cálculo do rendimento;
--     Mariana Costa e Sofia Nunes aparecem em "Seguem-te".
--   - O desafio do mês é o "Dezembro produtivo" e a Lurdes participa.
--
-- O 02_inserts.sql não muda (é o da UC de Bases de Dados): aqui só se
-- acrescentam dados e se fazem os updates necessários.
-- As datas são relativas ao dia em que o script é executado, para o Diário
-- mostrar "Hoje" e "Ontem".

use myday;

-- ---------- Papéis: Carla administradora, Lurdes estudante ----------
-- O admin 1 era a Lurdes: passa a ser a Carla (os desafios criados pelo
-- admin 1 ficam em nome da Carla).

update admin set adm_uti_id = 1 where adm_uti_id = 2;
update utilizador set uti_instituicao = 'IADE', uti_curso = 'Engenharia Informática' where uti_id = 2;

-- O administrador não tem diário nem projetos: o projeto da Carla passa
-- para a Lurdes.
update projeto set prj_uti_id = 2 where prj_name = 'Preparação para o teste de BD';
set @preparacao = (select prj_id from projeto where prj_name = 'Preparação para o teste de BD');

-- ---------- Grupos ----------
-- "Estudo de Bases de Dados": o Cristiano passa a dono e a Lurdes entra no
-- lugar da Carla (4 membros: Cristiano, Lurdes, Diogo, Miguel).
set @grupo_bd = (select gru_id from grupo where gru_nome = 'Estudo de Bases de Dados');
update grupo set gru_criador_id = 4 where gru_id = @grupo_bd;
update utilizador_grupo set ugr_papel = 'dono' where ugr_gru_id = @grupo_bd and ugr_uti_id = 4;
update utilizador_grupo set ugr_uti_id = 2, ugr_papel = 'membro' where ugr_gru_id = @grupo_bd and ugr_uti_id = 1;
update lembrete set lem_uti_id = 4 where lem_gru_id = @grupo_bd;

-- "Jantares de sexta": criado pela Lurdes (aparece "Criado por ti"), com
-- 4 membros: Lurdes, Cristiano, Ana e Inês.
set @grupo_jantares = (select gru_id from grupo where gru_nome = 'Jantares de sexta');
delete from utilizador_grupo where ugr_gru_id = @grupo_jantares and ugr_uti_id in (6, 11, 14);
update grupo set gru_criador_id = 2 where gru_id = @grupo_jantares;
update utilizador_grupo set ugr_papel = 'membro' where ugr_gru_id = @grupo_jantares and ugr_uti_id = 4;
insert into utilizador_grupo (ugr_uti_id, ugr_gru_id, ugr_papel, ugr_dt_entrada)
values (2, @grupo_jantares, 'dono', now() - interval 40 day);

-- ---------- Projetos da Lurdes ----------
-- Com o "Preparação para o teste de BD" (público) ficam três:
-- Todos · Privados · Só amigos · 2 · Públicos.

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('Química – laboratório', 2, 2, 'Relatórios das aulas práticas de Química.', 'amigos', now() - interval 30 day);
set @quimica = last_insert_id();

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('Bases de Dados', 2, 1, 'Modelação ER, normalização e SQL.', 'amigos', now() - interval 35 day);
set @bd = last_insert_id();

-- ---------- Registos (notas) da Lurdes ----------

-- Os dois registos públicos do ecrã Diário (com localização, aparecem no Mapa).
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@preparacao, 'Consultas SQL de teste',
        'Escrevi consultas com junções no WHERE, group by e order by para o teste.',
        38.7795, -9.1047, 'IADE, Lisboa', 'publico', timestamp(curdate() - interval 1 day, '21:30:00'));
set @consultas = last_insert_id();

insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@preparacao, 'Passagem do modelo ER para tabelas',
        'Passei cada entidade para uma tabela, com as chaves primárias e as estrangeiras.',
        38.7768, -9.0986, 'IADE, Lisboa', 'publico', timestamp(curdate() - interval 1 day, '21:00:00'));
set @passagem = last_insert_id();

-- O registo mais antigo do projeto (o do cartão no Mapa).
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@preparacao, 'Modelo entidade-relacionamento',
        'Desenhei o modelo ER com a notação pé de galinha e tabelas associativas para as relações N:M.',
        38.7781, -9.1012, 'IADE, Lisboa', 'publico', timestamp(curdate() - interval 14 day, '18:00:00'));
set @modelo_er = last_insert_id();

-- Hoje, no projeto Bases de Dados (aparece "1 registo · hoje" no ecrã Projetos).
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@bd, 'Revisão das junções', 'Refiz os exercícios de junções da última aula.',
        null, null, null, 'amigos', timestamp(curdate(), '10:00:00'));
set @revisao = last_insert_id();

-- Há 3 dias, no projeto Química – laboratório ("1 registo · há 3 dias").
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@quimica, 'Preparação de soluções', 'Preparei 100 mL de NaOH 0,1 M.', null, null,
        'Laboratório de Química', 'amigos', timestamp(curdate() - interval 3 day, '15:00:00'));

-- Registos privados nos outros dias: com hoje e ontem são 12 dias seguidos
-- (cartão do Diário e conquista "7 dias seguidos" no Perfil).
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota) values
  (@bd, 'Normalização até à 3FN', 'Dividi a tabela de inscrições em três.', null, null, null, 'privado', timestamp(curdate() - interval 2 day, '21:00:00')),
  (@bd, 'Dependências funcionais', 'Listei as dependências do exercício 2.', null, null, null, 'privado', timestamp(curdate() - interval 4 day, '21:00:00')),
  (@bd, 'Chaves candidatas', 'Encontrei as chaves candidatas da tabela de alunos.', null, null, null, 'privado', timestamp(curdate() - interval 5 day, '21:00:00')),
  (@bd, 'Cardinalidades', 'Revi 1:1, 1:N e N:M com exemplos da aula.', null, null, null, 'privado', timestamp(curdate() - interval 6 day, '21:00:00')),
  (@bd, 'Tabelas associativas', 'Uma relação N:M passa a uma tabela com as duas chaves.', null, null, null, 'privado', timestamp(curdate() - interval 7 day, '21:00:00')),
  (@bd, 'Subconsultas', 'Usei uma subconsulta no WHERE para filtrar os projetos.', null, null, null, 'privado', timestamp(curdate() - interval 8 day, '21:00:00')),
  (@bd, 'Funções de agregação', 'count, sum e avg com group by.', null, null, null, 'privado', timestamp(curdate() - interval 9 day, '21:00:00')),
  (@bd, 'Order by e limit', 'Ordenei os resultados e mostrei só os 5 primeiros.', null, null, null, 'privado', timestamp(curdate() - interval 10 day, '21:00:00')),
  (@bd, 'Create table', 'Criei as tabelas com chaves primárias e estrangeiras.', null, null, null, 'privado', timestamp(curdate() - interval 11 day, '21:00:00'));

-- ---------- Tags ----------

insert into tag (tag_nome) values ('sql');
set @tag_sql = last_insert_id();
insert into tag (tag_nome) values ('modelo-er');
set @tag_er = last_insert_id();

insert into nota_tag (ntg_nta_id, ntg_tag_id) values
  (@consultas, @tag_sql),
  (@passagem, @tag_er), (@passagem, @tag_sql),
  (@modelo_er, @tag_er);

-- ---------- Comentários e favoritos nos registos da Lurdes ----------
-- O "Preparação para o teste de BD" já está partilhado com o Cristiano, o
-- Diogo e o Miguel (02_inserts): é o "1 projeto partilhado" do grupo
-- "Estudo de Bases de Dados". O Cristiano comenta.

set @par_cristiano_prep = (select par_id from partilha where par_uti_id = 4 and par_prj_id = @preparacao);

insert into comentario (com_nta_id, com_par_id, com_texto, com_dt_criacao) values
  (@consultas, @par_cristiano_prep, 'As junções no WHERE ficaram muito claras.', now() - interval 20 hour),
  (@consultas, @par_cristiano_prep, 'Mandas-me o exercício 3?', now() - interval 2 hour);

insert into favorito (fav_uti_id, fav_nta_id, fav_dt_criacao) values
  (4, @consultas, now() - interval 19 hour),
  (7, @consultas, now() - interval 18 hour),
  (9, @modelo_er, now() - interval 10 day);

-- ---------- Publicação no Descobrir ----------
-- A Lurdes não segue a Inês: a titulação dela aparece no Descobrir.

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('Titulações', 9, 6, 'Titulações ácido-base nas aulas de Química Analítica.', 'publico', now() - interval 20 day);
set @titulacoes = last_insert_id();

insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@titulacoes, 'Titulação ácido-base', 'Registei a mudança de cor no ponto de equivalência.',
        38.7568, -9.158, 'Laboratório de Química, FCUL', 'publico', now() - interval 2 day);

-- ---------- Seguidores ----------
-- A Lurdes segue 3 pessoas (Catarina, Cristiano e Diogo) e tem 6 seguidores.
-- A Mariana e a Sofia seguem-na e ela ainda não as segue: aparecem em
-- "Seguem-te" no Descobrir. O Rodrigo é administrador, por isso não aparece.

insert into seguidor (seg_seguidor_id, seg_seguido_id, seg_dt_inicio) values
  (2, 7, now() - interval 30 day),
  (2, 4, now() - interval 29 day),
  (2, 8, now() - interval 28 day),
  (7, 2, now() - interval 27 day),
  (4, 2, now() - interval 26 day),
  (8, 2, now() - interval 25 day),
  (3, 2, now() - interval 20 day),
  (11, 2, now() - interval 3 day),
  (15, 2, now() - interval 1 day);

-- ---------- Mensagens da Lurdes ----------

insert into mensagem (msg_remetente_id, msg_destinatario_id, msg_texto, msg_dt_leitura, msg_dt_envio) values
  (4, 2, 'Partilhei contigo o projeto de Bases de Dados.', now() - interval 1 day, now() - interval 1 day - interval 10 minute),
  (2, 4, 'Obrigada! Já vi as consultas SQL.', now() - interval 23 hour, now() - interval 1 day + interval 5 minute),
  (7, 2, 'Viste o meu cálculo do rendimento da aspirina?', null, now() - interval 50 minute);

-- ---------- Desafio do mês: "Dezembro produtivo" ----------
-- Fica sempre no mês atual, para aparecer como "Desafio do mês" na Comunidade.

set @dezembro = (select des_id from desafio where des_titulo = 'Dezembro produtivo');
update desafio
   set des_dt_inicio = curdate() - interval (day(curdate()) - 1) day,
       des_dt_fim = last_day(curdate())
 where des_id = @dezembro;

-- O outro desafio do 02_inserts já terminou; a Lurdes participa neste
-- (o botão aparece como "A participar").
insert into utilizador_desafio (ude_uti_id, ude_des_id, ude_dt_inscricao, ude_concluido)
values (2, @dezembro, now() - interval 5 day, false);

-- ---------- Conta bloqueada (ecrã de Administração) ----------
-- O Bruno Tavares errou a palavra-passe 3 vezes.

update utilizador set uti_tentativas = 3 where uti_id = 6;

commit;
