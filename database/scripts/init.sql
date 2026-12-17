/*
Script qui initialise les tables de la base de données
Tables indépendantes : SOURCES, CATEGORIES, TAGS, USERS
Tables dépendantes : ARTICLES
Tables associatives : classed, associated, interaction
 */
-- Tables indépendantes :

create table
   SOURCES (
      id_source integer generated always as identity,
      source_name varchar(50) not null unique,
      freq integer not null default 30 check (freq > 0),
      website_url text not null,
      rss_url text not null unique,
      constraint pk_source primary key (id_source)
   );

create table
   CATEGORIES (
      id_category integer generated always as identity,
      label varchar(40) not null unique,
      constraint pk_cat primary key (id_category)
   );

create table
   TAGS (
      id_tag integer generated always as identity,
      label varchar(40) not null unique,
      constraint pk_tags primary key (id_tag)
   );

create table
   USERS (
      id_user integer generated always as identity,
      username varchar(20) not null unique,
      constraint pk_users primary key (id_user)
   );

-- Tables dépendantes :
create table
   ARTICLES (
      id_article integer generated always as identity,
      guid_article text,
      title text not null,
      fetched_at TIMESTAMPTZ not null default CURRENT_TIMESTAMP,
      descript text,
      content text,
      published_date TIMESTAMPTZ,
      url_article text not null unique,
      id_source integer not null,
      constraint pk_article primary key (id_article),
      constraint fk_source foreign key (id_source) references SOURCES (id_source)
      on delete restrict
      on update cascade,
      constraint uq_guid unique (id_source, guid_article)
   );

-- Tables associatives :
create table
   classed (
      id_category integer,
      id_article integer,
      constraint pk_classed primary key (id_category, id_article),
      constraint fk_cat foreign key (id_category) references CATEGORIES (id_category)
      on delete cascade
      on update cascade,
      constraint fk_art foreign key (id_article) references ARTICLES (id_article)
      on delete cascade
      on update cascade
   );

CREATE TABLE
   associated (
      id_article integer,
      id_tag integer,
      constraint pk_asso primary key (id_article, id_tag),
      constraint fk_art foreign key (id_article) references ARTICLES (id_article)
      on delete cascade
      on update cascade,
      constraint fk_tag foreign key (id_tag) references TAGS (id_tag)
      on delete cascade
      on update cascade
   );

CREATE TABLE
   interaction (
      id_article integer,
      id_user integer,
      is_read boolean not null default false,
      is_fav boolean not null default false,
      constraint pk_interaction primary key (id_article, id_user),
      constraint fk_art foreign key (id_article) references ARTICLES (id_article)
      on delete cascade
      on update cascade,
      constraint fk_user foreign key (id_user) references USERS (id_user)
      on delete cascade
      on update cascade
   );