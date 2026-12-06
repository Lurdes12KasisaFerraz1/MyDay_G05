-- MyDay · dados do mockup final (Figma).
-- Executar depois de 01_create.sql e 02_inserts.sql.
-- Acrescenta os projetos, registos, comentários, seguidores e mensagens que
-- aparecem nos ecrãs do mockup (Diogo Martins como estudante, Inês Fonseca na
-- Comunidade, Lurdes Ferraz na Administração). As datas são relativas ao dia
-- em que o script é executado, para o Diário mostrar "Hoje" e "Ontem".

use myday;

-- ---------- Projetos do Diogo (id 8) e da Inês (id 9) ----------
-- As datas de criação dão a ordem do ecrã Projetos (mais recente primeiro).

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('Cálculo I', 8, 4, 'Fichas e exercícios de Cálculo I.', 'privado', now() - interval 25 day);
set @calculo = last_insert_id();

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('App MyDay', 8, 5, 'Desenvolvimento da app MyDay em Flutter.', 'publico', now() - interval 28 day);
set @app = last_insert_id();

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('Química – laboratório', 8, 6, 'Relatórios das aulas práticas de Química.', 'amigos', now() - interval 30 day);
set @quimica = last_insert_id();

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('Bases de Dados', 8, 1, 'Modelação ER, normalização e SQL.', 'amigos', now() - interval 35 day);
set @bd = last_insert_id();

insert into projeto (prj_name, prj_uti_id, prj_dis_id, prj_descricao, prj_visibilidade, prj_dt_criacao)
values ('Titulações', 9, 6, 'Titulações ácido-base nas aulas de Química Analítica.', 'publico', now() - interval 20 day);
set @titulacoes = last_insert_id();

-- ---------- Registos (notas) ----------

-- Hoje: os dois registos do ecrã Diário.
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@calculo, 'Derivadas: regra da cadeia',
        'Finalmente percebi porque se multiplica pela derivada interior. O exercício 4 da ficha ajudou muito.',
        38.7073, -9.1532, 'Biblioteca IADE, Lisboa', 'privado', timestamp(curdate(), '10:42:00'));
set @derivadas = last_insert_id();

insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@bd, 'Normalização até à 3FN', 'Dividi a tabela de inscrições em três. Gravei a explicação.',
        null, null, null, 'amigos', timestamp(curdate(), '09:15:00'));
set @normalizacao = last_insert_id();

-- Ontem.
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@app, 'Primeiro ecrã em Flutter', 'Montei o ecrã de entrada com o logótipo e o formulário.',
        null, null, null, 'privado', timestamp(curdate() - interval 1 day, '18:30:00'));

-- Dez dias seguidos de Cálculo antes disso: com hoje e ontem são 12 dias seguidos.
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota) values
  (@calculo, 'Taxa de variação', 'A derivada mede a rapidez com que a função muda.', null, null, null, 'privado', timestamp(curdate() - interval 2 day, '21:00:00')),
  (@calculo, 'Reta tangente', 'Calculei a reta tangente no ponto x = 1.', null, null, null, 'privado', timestamp(curdate() - interval 3 day, '21:00:00')),
  (@calculo, 'Exponenciais e logaritmos', 'A derivada de e^x é ela própria.', null, null, null, 'privado', timestamp(curdate() - interval 4 day, '21:00:00')),
  (@calculo, 'Funções trigonométricas', 'Derivadas do seno e do cosseno.', null, null, null, 'privado', timestamp(curdate() - interval 5 day, '21:00:00')),
  (@calculo, 'Derivada do quociente', 'Regra do quociente com dois exemplos da ficha.', null, null, null, 'privado', timestamp(curdate() - interval 6 day, '21:00:00')),
  (@calculo, 'Derivada do produto', 'Regra do produto: f''g + fg''.', null, null, null, 'privado', timestamp(curdate() - interval 7 day, '21:00:00')),
  (@calculo, 'Regras de derivação', 'Resumo das regras básicas.', null, null, null, 'privado', timestamp(curdate() - interval 8 day, '21:00:00')),
  (@calculo, 'Derivada pela definição', 'Limite da razão incremental.', null, null, null, 'privado', timestamp(curdate() - interval 9 day, '21:00:00')),
  (@calculo, 'Continuidade', 'Uma função contínua não tem saltos.', null, null, null, 'privado', timestamp(curdate() - interval 10 day, '21:00:00')),
  (@calculo, 'Limites notáveis', 'sen(x)/x tende para 1 quando x tende para 0.', null, null, null, 'privado', timestamp(curdate() - interval 11 day, '21:00:00'));

insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@quimica, 'Preparação de soluções', 'Preparei 100 mL de NaOH 0,1 M.', null, null,
        'Laboratório de Química, FCUL', 'amigos', timestamp(curdate() - interval 3 day, '15:00:00'));

-- Publicação da Inês na Comunidade (há 2 horas).
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_latitude, nta_longitude, nta_local, nta_visibilidade, nta_dt_nota)
values (@titulacoes, 'Titulação ácido-base', 'Registei a mudança de cor no ponto de equivalência.',
        38.7568, -9.158, 'Laboratório de Química, FCUL', 'publico', now() - interval 2 hour);
set @titulacao = last_insert_id();

-- ---------- Tags ----------

insert into tag (tag_nome) values ('derivadas');
set @tag_derivadas = last_insert_id();
insert into tag (tag_nome) values ('cálculo');
set @tag_calculo = last_insert_id();
insert into tag (tag_nome) values ('normalização');
set @tag_normalizacao = last_insert_id();
insert into tag (tag_nome) values ('titulação');
set @tag_titulacao = last_insert_id();

insert into nota_tag (ntg_nta_id, ntg_tag_id) values
  (@derivadas, @tag_derivadas), (@derivadas, @tag_calculo),
  (@normalizacao, @tag_normalizacao),
  (@titulacao, @tag_titulacao);

-- ---------- Partilhas ----------
-- O grupo "Estudo de Bases de Dados" (Carla, Cristiano, Diogo, Miguel) fica
-- com 3 projetos partilhados entre membros: o da Carla (já em 02_inserts) e
-- dois do Diogo.

insert into partilha (par_uti_id, par_prj_id, par_permissao, par_dt_partilha) values
  (1, @bd, 'ver', now() - interval 20 day),
  (4, @bd, 'ver', now() - interval 20 day),
  (12, @app, 'ver', now() - interval 15 day);

-- O Cálculo I é privado, mas está partilhado com o Tiago (por isso ele comenta).
insert into partilha (par_uti_id, par_prj_id, par_permissao, par_dt_partilha) values (14, @calculo, 'ver', now() - interval 2 day);
set @partilha_tiago = last_insert_id();

-- Quem comenta a titulação da Inês recebe a partilha do projeto.
insert into partilha (par_uti_id, par_prj_id, par_permissao, par_dt_partilha) values (14, @titulacoes, 'ver', now() - interval 3 hour);
set @par_tiago_t = last_insert_id();
insert into partilha (par_uti_id, par_prj_id, par_permissao, par_dt_partilha) values (7, @titulacoes, 'ver', now() - interval 3 hour);
set @par_catarina_t = last_insert_id();
insert into partilha (par_uti_id, par_prj_id, par_permissao, par_dt_partilha) values (5, @titulacoes, 'ver', now() - interval 3 hour);
set @par_ana_t = last_insert_id();
insert into partilha (par_uti_id, par_prj_id, par_permissao, par_dt_partilha) values (13, @titulacoes, 'ver', now() - interval 3 hour);
set @par_rita_t = last_insert_id();

-- ---------- Comentários ----------

insert into comentario (com_nta_id, com_par_id, com_texto, com_dt_criacao)
values (@derivadas, @partilha_tiago, 'O exercício 4 também me salvou. Tens a resolução do 5?', now() - interval 1 hour);

insert into comentario (com_nta_id, com_par_id, com_texto, com_dt_criacao) values
  (@titulacao, @par_tiago_t, 'Que indicador usaste?', now() - interval 100 minute),
  (@titulacao, @par_catarina_t, 'A fenolftaleína fica rosa no ponto de equivalência.', now() - interval 90 minute),
  (@titulacao, @par_ana_t, 'Boa foto da viragem de cor!', now() - interval 60 minute),
  (@titulacao, @par_rita_t, 'Vou repetir na próxima aula.', now() - interval 30 minute);

-- ---------- Favoritos ----------

insert into favorito (fav_uti_id, fav_nta_id, fav_dt_criacao) values
  (14, @derivadas, now() - interval 50 minute),
  (1, @derivadas, now() - interval 40 minute),
  (14, @titulacao, now() - interval 80 minute),
  (7, @titulacao, now() - interval 70 minute);

-- ---------- Seguidores ----------
-- O Diogo segue a Inês (aparece em "A seguir") e o Tiago; quatro pessoas
-- seguem o Diogo.

insert into seguidor (seg_seguidor_id, seg_seguido_id, seg_dt_inicio) values
  (8, 9, now() - interval 10 day),
  (8, 14, now() - interval 9 day),
  (14, 8, now() - interval 9 day),
  (1, 8, now() - interval 8 day),
  (4, 8, now() - interval 7 day),
  (12, 8, now() - interval 6 day);

-- ---------- Mensagens do Diogo ----------

insert into mensagem (msg_remetente_id, msg_destinatario_id, msg_texto, msg_dt_leitura, msg_dt_envio) values
  (1, 8, 'Partilhei contigo o projeto da preparação para o teste.', now() - interval 1 day, now() - interval 1 day - interval 10 minute),
  (8, 1, 'Obrigado! Já vi as consultas SQL.', now() - interval 23 hour, now() - interval 1 day + interval 5 minute),
  (14, 8, 'Tens a resolução do exercício 5?', null, now() - interval 50 minute);

-- ---------- Desafio da semana (criado pela Lurdes, admin 1) ----------

insert into desafio (des_adm_id, des_titulo, des_descricao, des_dt_inicio, des_dt_fim)
values (1, 'Explica um conceito em 60 segundos de vídeo', 'Grava um vídeo curto sobre o que aprendeste',
        curdate() - interval weekday(curdate()) day, curdate() - interval weekday(curdate()) day + interval 6 day);
set @desafio_semana = last_insert_id();

-- Três pessoas já participam (aparece no ecrã de Administração).
insert into utilizador_desafio (ude_uti_id, ude_des_id, ude_dt_inscricao, ude_concluido) values
  (9, @desafio_semana, now() - interval 1 day, false),
  (14, @desafio_semana, now() - interval 1 day, false),
  (7, @desafio_semana, now() - interval 5 hour, true);

-- ---------- Conta bloqueada (ecrã de Administração) ----------
-- O Bruno Tavares errou a palavra-passe 3 vezes.

update utilizador set uti_tentativas = 3 where uti_id = 6;

commit;
