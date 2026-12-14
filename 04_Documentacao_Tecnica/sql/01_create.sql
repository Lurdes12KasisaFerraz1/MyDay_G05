create database if not exists myday;
use myday;

create table utilizador (
			uti_id int not null auto_increment,
			uti_name VARCHAR(40) not null,
			uti_nome_utilizador VARCHAR(40) not null,
			uti_email VARCHAR(255) not null,
			uti_password VARCHAR(255) not null,
			uti_foto VARCHAR(500),
			uti_tentativas int not null,
			uti_instituicao VARCHAR(150),
			uti_curso VARCHAR(150),
			uti_dt_criacao datetime not null,
			primary key (uti_id)
);

create table admin (
			adm_id int not null auto_increment,
			adm_uti_id int not null,
			primary key (adm_id)
);

create table mensagem (
			msg_id int not null auto_increment,
			msg_remetente_uti_id int not null,
			msg_destinatario_uti_id int,
			msg_gru_id int,
			msg_texto text not null,
			msg_dt_leitura datetime,
			msg_dt_envio datetime not null,
			primary key (msg_id)
);

create table desafio (
			des_id int not null auto_increment,
			des_adm_id int not null,
			des_titulo VARCHAR(150) not null,
			des_descricao text,
			des_dt_inicio date not null,
			des_dt_fim date not null,
			primary key (des_id)
);

create table utilizador_desafio (
			ude_id int not null auto_increment,
			ude_uti_id int not null,
			ude_des_id int not null,
			ude_dt_inscricao datetime not null,
			ude_concluido boolean not null,
			primary key (ude_id)
);

create table grupo (
			gru_id int not null auto_increment,
			gru_uti_id int not null,
			gru_nome VARCHAR(100) not null,
			gru_descricao VARCHAR(500),
			gru_dt_criacao datetime not null,
			primary key (gru_id)
);

create table utilizador_grupo (
			ugr_id int not null auto_increment,
			ugr_uti_id int not null,
			ugr_gru_id int not null,
			ugr_papel VARCHAR(10) not null,
			ugr_dt_entrada datetime not null,
			primary key (ugr_id)
);

create table lembrete (
			lem_id int not null auto_increment,
			lem_uti_id int not null,
			lem_gru_id int,
			lem_titulo VARCHAR(100) not null,
			lem_hora time not null,
			lem_dias_semana int not null,
			lem_ativo boolean not null,
			primary key (lem_id)
);

create table projeto (
			prj_id int not null auto_increment,
			prj_name VARCHAR(40) not null,
			prj_uti_id int not null,
			prj_dis_id int,
			prj_descricao text,
			prj_visibilidade VARCHAR(20) not null,
			prj_dt_criacao datetime not null,
			primary key (prj_id)
);

create table utilizador_partilha (
			par_id int not null auto_increment,
			par_uti_id int not null,
			par_prj_id int not null,
			par_permissao VARCHAR(10) not null,
			par_dt_partilha datetime not null,
			primary key (par_id)
);

create table disciplina (
			dis_id int not null auto_increment,
			dis_nome VARCHAR(100) not null,
			dis_area VARCHAR(60),
			primary key (dis_id)
);

create table utilizador_disciplina (
			udi_id int not null auto_increment,
			udi_uti_id int not null,
			udi_dis_id int not null,
			primary key (udi_id)
);

create table ficheiro (
			fic_id int not null auto_increment,
			fic_prj_id int not null,
			fic_nta_id int,
			fic_tipo VARCHAR(10) not null,
			fic_caminho VARCHAR(500) not null,
			fic_tamanho int not null,
			fic_dt_envio datetime not null,
			primary key (fic_id)
);

create table nota (
			nta_id int not null auto_increment,
			nta_prj_id int not null,
			nta_titulo VARCHAR(150) not null,
			nta_texto text,
			nta_latitude decimal(9,6),
			nta_longitude decimal(9,6),
			nta_local VARCHAR(150),
			nta_visibilidade VARCHAR(20) not null,
			nta_dt_nota datetime not null,
			primary key (nta_id)
);

create table comentario (
			com_id int not null auto_increment,
			com_nta_id int not null,
			com_par_id int not null,
			com_texto VARCHAR(1000) not null,
			com_dt_criacao datetime not null,
			primary key (com_id)
);

create table seguidor (
			seg_id int not null auto_increment,
			seg_seguidor_uti_id int not null,
			seg_seguido_uti_id int not null,
			seg_dt_inicio datetime not null,
			primary key (seg_id)
);

create table favorito (
			fav_id int not null auto_increment,
			fav_uti_id int not null,
			fav_nta_id int not null,
			fav_dt_criacao datetime not null,
			primary key (fav_id)
);

create table tag (
			tag_id int not null auto_increment,
			tag_nome VARCHAR(50) not null,
			primary key (tag_id)
);

create table nota_tag (
			ntg_id int not null auto_increment,
			ntg_nta_id int not null,
			ntg_tag_id int not null,
			primary key (ntg_id)
);


-- Foreign Keys

alter table admin
add constraint admin_fk_utilizador
foreign key (adm_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table mensagem
add constraint mensagem_fk_remetente
foreign key (msg_remetente_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table mensagem
add constraint mensagem_fk_destinatario
foreign key (msg_destinatario_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table mensagem
add constraint mensagem_fk_grupo
foreign key (msg_gru_id) references grupo(gru_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table desafio
add constraint desafio_fk_admin
foreign key (des_adm_id) references admin(adm_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_desafio
add constraint utilizador_desafio_fk_utilizador
foreign key (ude_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_desafio
add constraint utilizador_desafio_fk_desafio
foreign key (ude_des_id) references desafio(des_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table grupo
add constraint grupo_fk_utilizador
foreign key (gru_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_grupo
add constraint utilizador_grupo_fk_utilizador
foreign key (ugr_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_grupo
add constraint utilizador_grupo_fk_grupo
foreign key (ugr_gru_id) references grupo(gru_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table lembrete
add constraint lembrete_fk_utilizador
foreign key (lem_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table lembrete
add constraint lembrete_fk_grupo
foreign key (lem_gru_id) references grupo(gru_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table projeto
add constraint projeto_fk_utilizador
foreign key (prj_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table projeto
add constraint projeto_fk_disciplina
foreign key (prj_dis_id) references disciplina(dis_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_partilha
add constraint utilizador_partilha_fk_utilizador
foreign key (par_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_partilha
add constraint utilizador_partilha_fk_projeto
foreign key (par_prj_id) references projeto(prj_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_disciplina
add constraint utilizador_disciplina_fk_utilizador
foreign key (udi_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table utilizador_disciplina
add constraint utilizador_disciplina_fk_disciplina
foreign key (udi_dis_id) references disciplina(dis_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table ficheiro
add constraint ficheiro_fk_projeto
foreign key (fic_prj_id) references projeto(prj_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table ficheiro
add constraint ficheiro_fk_nota
foreign key (fic_nta_id) references nota(nta_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table nota
add constraint nota_fk_projeto
foreign key (nta_prj_id) references projeto(prj_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table comentario
add constraint comentario_fk_nota
foreign key (com_nta_id) references nota(nta_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table comentario
add constraint comentario_fk_utilizador_partilha
foreign key (com_par_id) references utilizador_partilha(par_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table seguidor
add constraint seguidor_fk_seguidor
foreign key (seg_seguidor_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table seguidor
add constraint seguidor_fk_seguido
foreign key (seg_seguido_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table favorito
add constraint favorito_fk_utilizador
foreign key (fav_uti_id) references utilizador(uti_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table favorito
add constraint favorito_fk_nota
foreign key (fav_nta_id) references nota(nta_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table nota_tag
add constraint nota_tag_fk_nota
foreign key (ntg_nta_id) references nota(nta_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;

alter table nota_tag
add constraint nota_tag_fk_tag
foreign key (ntg_tag_id) references tag(tag_id)
ON DELETE NO ACTION ON UPDATE NO ACTION;
