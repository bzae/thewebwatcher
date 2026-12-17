# Database (T2W)
Le but de cette base de données est de stocker les sources et les articles publiés par ces dernières. Il faut aussi que chaque article soit rattachés à une catégorie, un sujet principal (si existe) et à des tags.

Par la suite, on aimerai que plusieurs utilisateurs puisse se connecter à ce service de veille techno, il faut donc une table pour stocker les utilisateurs et une autre pour stocker les favoris (`is_fav`)et si un article à été lu ou non (`is_read`).

## Conception / Modélisation

**MCD**

![MCD](./screenshots/mcd03.png)

**MLD**

```txt
SOURCES = (id_source INT, source_name VARCHAR(50), freq INT, web_url TEXT, rss_url TEXT);
CATEGORIES = (id_category INT, label VARCHAR(40));
ARTICLES = (id_article INT, guid_article TEXT, title TEXT, fetched_at DATETIME, descript TEXT, content TEXT, published_date DATETIME, url_article TEXT, #id_source);
TAGS = (id_tag INT, label VARCHAR(40));
USERS = (id_user INT, username VARCHAR(20));
classed = (#id_category, #id_article);
associated = (#id_article, #id_tag);
interaction = (#id_article, #id_user, is_read LOGICAL, is_fav LOGICAL);`
```
