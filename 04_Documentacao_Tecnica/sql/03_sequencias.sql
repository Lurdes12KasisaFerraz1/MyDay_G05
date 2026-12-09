-- MyDay - registos em dias seguidos, para mostrar a sequência e as recompensas.
-- Correr DEPOIS de 01_create.sql e 02_inserts.sql.
-- As datas contam a partir do dia em que o script corre (now()), por isso as
-- sequências estão "vivas" nesse dia. Os registos são privados, para não
-- encherem a Comunidade.
--
-- Lurdes Ferraz   (projeto 1): 8 dias seguidos até hoje   -> Arranque e Uma semana
-- Catarina Lopes  (projeto 2): 15 dias seguidos até hoje  -> Arranque, Uma semana e Duas semanas
-- Rita Almeida    (projeto 3): 31 dias seguidos há um mês -> Mês de ouro (melhor sequência)
--                              e 3 dias seguidos até hoje -> sequência atual

use myday;


-- Lurdes Ferraz: 8 dias seguidos até hoje
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Revisão de SQL','Revi as consultas com junções no WHERE.','privado',date_sub(now(), interval 7 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Modelo ER','Passei mais uma parte do modelo para tabelas.','privado',date_sub(now(), interval 6 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Normalização','Exercícios de 1FN, 2FN e 3FN.','privado',date_sub(now(), interval 5 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Exercícios de BD','Resolvi exercícios do teste do ano passado.','privado',date_sub(now(), interval 4 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Revisão de SQL','Revi as consultas com junções no WHERE.','privado',date_sub(now(), interval 3 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Modelo ER','Passei mais uma parte do modelo para tabelas.','privado',date_sub(now(), interval 2 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Normalização','Exercícios de 1FN, 2FN e 3FN.','privado',date_sub(now(), interval 1 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (1,'Exercícios de BD','Resolvi exercícios do teste do ano passado.','privado',date_sub(now(), interval 0 day));

-- Catarina Lopes: 15 dias seguidos até hoje
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Diário de laboratório','Registei os passos da síntese de hoje.','privado',date_sub(now(), interval 14 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Cristalização','Os cristais formaram-se melhor com arrefecimento lento.','privado',date_sub(now(), interval 13 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Rendimento','Calculei o rendimento da reação.','privado',date_sub(now(), interval 12 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Leitura','Li o protocolo para a próxima aula prática.','privado',date_sub(now(), interval 11 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Diário de laboratório','Registei os passos da síntese de hoje.','privado',date_sub(now(), interval 10 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Cristalização','Os cristais formaram-se melhor com arrefecimento lento.','privado',date_sub(now(), interval 9 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Rendimento','Calculei o rendimento da reação.','privado',date_sub(now(), interval 8 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Leitura','Li o protocolo para a próxima aula prática.','privado',date_sub(now(), interval 7 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Diário de laboratório','Registei os passos da síntese de hoje.','privado',date_sub(now(), interval 6 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Cristalização','Os cristais formaram-se melhor com arrefecimento lento.','privado',date_sub(now(), interval 5 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Rendimento','Calculei o rendimento da reação.','privado',date_sub(now(), interval 4 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Leitura','Li o protocolo para a próxima aula prática.','privado',date_sub(now(), interval 3 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Diário de laboratório','Registei os passos da síntese de hoje.','privado',date_sub(now(), interval 2 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Cristalização','Os cristais formaram-se melhor com arrefecimento lento.','privado',date_sub(now(), interval 1 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (2,'Rendimento','Calculei o rendimento da reação.','privado',date_sub(now(), interval 0 day));

-- Rita Almeida: 31 dias seguidos, de há 60 dias até há 30 dias
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 60 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 59 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 58 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 57 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 56 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 55 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 54 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 53 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 52 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 51 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 50 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 49 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 48 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 47 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 46 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 45 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 44 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 43 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 42 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 41 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 40 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 39 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 38 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 37 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 36 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 35 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 34 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 33 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 32 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 31 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 30 day));

-- Rita Almeida: 3 dias seguidos até hoje
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Observação ao microscópio','Observei e desenhei as células da amostra.','privado',date_sub(now(), interval 2 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Preparação de lâminas','Preparei novas lâminas para observar.','privado',date_sub(now(), interval 1 day));
insert into nota (nta_prj_id, nta_titulo, nta_texto, nta_visibilidade, nta_dt_nota) values (3,'Notas da aula','Resumo da aula sobre a célula.','privado',date_sub(now(), interval 0 day));
