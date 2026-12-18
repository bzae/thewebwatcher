# Base de données (T2W)

**Sommaire**

* [Conception](./database.md#conception)
* [Infrastructure](./database.md#infrastructure)
* [Installation](./database.md#installation)
* [Tests](./database.md#tests)

Le but de cette base de données est de stocker les sources et les articles publiés par ces dernières. Il faut que chaque article soit obligatoirement rattachés à une source.<br>*Notons qu'un article peut ne pas appartenir à une categorie, et ne pas avoir de tag.*

Par la suite, j'aimerai aussi que plusieurs utilisateurs puisse se connecter à ce service de veille techno, il faut donc une table pour stocker les utilisateurs et une autre pour stocker les favoris (`is_fav`)et si un article à été lu ou non (`is_read`).

Pour ce faire, j'utiliserai **PostgreSQL** avec **Docker**, ce qui me permettra l'isolation des services de mon app. Gain en *maintenabilité* et *portabilité*.

Les varibles d'environnements sont stockées dans un `.env`. <br>
Un `.env.example` est présent afin de montrer la structure de celui-ci avec des valeurs fictives.

### Objectifs de la BDD

* Stocker durablement les données.
* Garantir leur intégrité relationnelle.
* Utiliser une image officielle PostgreSQL.
* Assurer la persistance grâce à un volume Docker.

## Conception

### MCD

![MCD](./screenshots/mcd03.png)
<br>
*Capture d'écran Looping*

### MLD

```txt
SOURCES = (id_source INT PK, source_name VARCHAR(50), freq INT, website_url TEXT, rss_url TEXT);
CATEGORIES = (id_category INT PK, label VARCHAR(40));
ARTICLES = (id_article INT PK, guid_article TEXT, title TEXT, fetched_at TIMESTAZMPTZ, descript TEXT, content TEXT, published_date TIMESTAMPTZ, url_article TEXT, #id_source);
TAGS = (id_tag INT PK, label VARCHAR(40));
USERS = (id_user INT PK, username VARCHAR(20));
classed = ((#id_category, #id_article) PK);
associated = ((#id_article, #id_tag) PK);
interaction = ((#id_article, #id_user) PK, is_read BOOLEAN, is_fav BOOLEAN);
```

> `#` pour les clés étrangères.

### Script d'initialisation SQL

Lien vers le fichier [init.sql.](../database/scripts/init.sql)

## Infrastructure

### PostgreSQL

Comme dit plus haut, j'ai choisi **PostgreSQL** comme application pour gérer la partie base de données. J'utilise la version **officielle** de l'image pour éviter une configuration inutile.

La version est `postgres:18` afin de garantir une compatibilité et une portabilité futur sur serveur (*auto-hébergement*). Ainsi que maîtrise de la version **majeure** pour éviter les changements imprévus liés au tag `latest`.

Le service tourne donc avec **Docker**, il se nomme `db` et la base de données `watcherdb`.

### Variables d'environnements

Les trois variables concernées dans le `.env` sont :

* `POSTGRES_DB`
* `POSTGRES_USER`
* `POSTGRES_PASSWORD`

Dans le fichier **configuration compose**, j'utilise `environment` afin de ne donner accès qu'aux variables citées. Et grâce à `:?`, je peux rendre le une variable obligatoire (*required*).

Pour rappel, le fichier `.env` contient des informations sensibles et ne doit être publique. Il figure donc dans le `.gitignore`, pour ne pas être transmis sur le repo.

### Stockage persistant

Pour le type de volume j'ai choisi **named volume**, qui est gérer par Docker. Cela permet de nommé le volume et de le stocker dans Docker. Tout les autres types de stockage ne correspondait pas à mes besoins (*Bind Montage*, *Anonymous volume, ...*).

Le volume porte le nom du projet compose, qui est par défaut le nom du fichier **config compose**, suivit de son nom : `thewebwatcher_postgres_data`. Et est monté sur : `/var/lib/postgresql`.

> **PostegreSQL 18** utilise désormais un sous-répertoire spécifique à sa version majeure dans l'image Docker officielle.

```txt
/var/lib/postgresql/
└── 18/
    └── docker/
```

Une fois monté sur `/var/lib/postgresql`, l'image gère elle même la suite (*variable PGDATA*).

**Persistance** != **Sauvegarde**<br>
Un stockage persistant signifie qu'une suppression du conteneur n'entraine pas une suppression du volume. Tandis qu'une sauvegarde est un point de restauration - une copie à un moment donnée de la base de données.

### Réseau

Par défaut **Docker Compose** créer un réseau, avec un service DNS qui permet aux conteneurs de communiquer entre eux.

Cela permettra au **backend** de communiquer directement avec `db:5432`.

> Pour le moment aucune publication du port n'est prévu afin de limiter la surface d'attaque et de vulnérabilité.

### Disponibilité

La politique de **restart** pour le service **PostgreSQL** est mise sur : `unless-stopped`. Ce qui signifie redémarrage automatique, sauf si l'arrêt est manuel. Cela évite un redémarrage forcé lors de mise à jour ou maintenance.

`pg_isready` est un programme de **PostgreSQL** qui permet de vérifier si le serveur est prêt à accpeter des connexions. Très utile pour notre **healthcheck**.

**Commande de paramétrage Healthcheck**

```bash
pg_isready -h 127.0.0.1 -p 5432 -U $${POSTGRES_USER} -d $${POSTGRES_DB}
```

Option | Fonction
| --- | --- |
`-h` | Adresse du serveur PostgreSQL.
`-p` | Port du serveur.
-`U` | Nom de l'utilisateur.
`-d` | Nom de la base de données.

Voci à quoi ressemble la syntaxe de mon healthcheck :

```yaml
healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -p 5432 -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 10s
      timeout: 5s
      retries: 3
      start_period: 30s
```

Il s'exécute à un interval de 10s, un timeout de 5s avec 3 tentatives. La période de 30s au lancement ignore les erreurs. <br>
Le `$$` permet une interprétation dans le **shell du conteneur** plutot qu'au lancement dans **docker compose**.

> **Attention** :  un conteneur `running` signifie que le conteneur tourne mais ne garanti pas que le service associé tourne correctemet. `healthy` le confirme.

## Installation

### Prérequis

* Git
* Docker
* Docker Compose

### Configuration

Créer le `.env` depuis le `.env.example` :

```bash
cp .env.example .env
```

Définir un mdp pour l'utilisateur `watcher_admin` avec OpenSSL et réduire les permissions du fichier avec `chmod 600 .env`.

### Validation

Vérifier que le fichier compose est valide :

```bash
# Dans le dossier contenant le fichier compose.yaml
docker compose config --quiet
echo $?
```

*Renvoie normalement le code retour 0.*

### Démarrage et vérifications

```bash
docker compose up -d
```

Vérification avec les commandes suivantes :

```bash
docker compose ps  # présence du conteneur (doit retourner healthy)
docker volume ls   # présence du volume
docker network ls  # présence du réseau
```

Ainsi que de la base de données SQL :

```bash
docker compose logs --tail 20 db

# Doit retourner :
# database system is ready to accept connections
```

### Initialisation

Pour initiaiser la base de données d'un seul coup, sans avoir à effectuer pleins de requêtes dans le terminal, j'ai choisi de tout regrouper dans un fichier `init.sql`.

Voici la commande qui permettra d'exécuter ce fichier :

```bash
docker compose exec -T db psql \
    -U watcher_admin \
    -d watcherdb \
    -v ON_ERROR_STOP=1 \
    --single-transaction \
    -f - < database/scripts/init.sql
```

> **Utilisateur** : watcher_admin, <br>
> **Database** : watcherdb, <br>
> **Chemin fichier** : database/scripts/init.sql <br>
> `--single-transaction` : toutes les requêtes en une transaction <br>
> `ON_ERROR_STOP=1` : cette transaction est annulé par `ROLLBACK;` après une erreur.

On exécutera `init.sql` que lors de la première initialisation.

### Contrôle

Une fois l'initialisation terminée, on doit vérifier que les tables ont bien été créées.

```bash
docker compose exec db psql -U watcher_admin -d watcherdb

watcherdb=# \dt
```

> `\dt` permet d'afficher toutes les tables de la base de données.

Pour une vérification plus poussé de chaque table et du bon fonctionnement de la structure de stockage des [tests](./database.md#tests) sont à réaliser.<br>
*Tests non automatisés pour le moment*

### Arrêt

Pour arrêter l'infrastructure :

```bash
docker compose stop
```

## Tests

Afin de ne pas polluer la base de données avec des tests, on utilisera la syntaxe `BEGIN; ... ROLLBACK;`. Celle-ci nous premettra d'effectuer des requêtes sans qu'elles ne prennent réellement effet.
Avec `SAVEPOINT name_sp;` et `ROLLBACK TO SAVEPOINT name_sp;`, on peut continuer les tests suite à une erreur ou requête invalide qui nous place dans *un état d'échec*.

Supprimer un point de sauvegarde : `RELEASE SAVEPOINT test;`.

**Note** : Au contraire `COMMIT` permet de valider des modifications apporter dans le `BEGIN;`.

### Tester les contraintes simples

> 8 tests effectués

- [x] Insertion valide -> **Accepté**
- [x] Fréquence omise -> *valeur par défaut* : **30 minutes**
- [x] Fréquence égale à 0 -> **Refusé**
- [x] Fréquence négative -> **Refusé**
- [x] Fréquence NULL -> **Refusé**
- [x] Nom déjà existant -> **Refusé**
- [x] URL RSS déjà existante -> **Refusé**
- [x] URL du site déjà existante -> **Accepté**

### Tester les clés étrangères

> 12 tests effectués

**L'intégrité référentielle** est la condition d'un ensemble de tables dans une base de données dans laquelle toutes les références d'une table à une autre sont valides. <br>*Source* : [IBM](https://www.ibm.com/docs/fr/i/7.5.0?topic=table-referential-integrity-tables)

**Insertion**

- [x] Article avec source existante -> **Accepté**
- [x] Article avec source inexistante -> **Refusé**
- [x] Article sans source -> **Refusé**
- [x] Association article/catégorie valide -> **Accepté**
- [x] Association avec catégorie inexistante -> **Refusé**
- [x] Association article/tag valide -> **Accepté**
- [x] Association avec tag inexistant -> **Refusé**
- [x] Interaction article/utilisateur valide -> **Accepté**
- [x] Interaction avec utilisateur inexistant -> **Refusé**
- [x] Association article/catégorie dupliquée -> **Refusé**
- [x] Association article/tag dupliquée -> **Refusé**
- [x] Interaction article/utilisateur dupliquée -> **Refusé**

### Tester la déduplication des articles

> 6 tests effectués

Ces tests sont importants car ils constituent une première barrières quant au traitements des doublons.

- [x] Même URL, GUID différent -> **Refusé**
- [x] URL différente, même GUID, même source -> **Refusé**
- [x] URL différente, même GUID, autre source-> **Accepté**
- [x] URL différente, GUID différent, même source-> **Accepté**
- [x] Deux articles avec des URL distinctes et un GUID NULL dans la même source-> **Accepté**
- [x] Même URL, autre source et GUID différent -> **Refusé**

### Tester les suppressions et mises à jour en cascade

> 10 tests effectués

**Suppressions**

- [x] Supprimer la source -> **Suppression refusée par RESTRICT.**
- [x] Supprimer la catégorie -> **La catégorie et son association sont supprimées. L'article est conservé.**
- [x] Supprimer le tag -> **Le tag et son association sont supprimés. L'article est conservé.**
- [x] Supprimer l'utilisateur -> **L'utilisateur et son interaction sont supprimés. L'article est conservé.**
- [x] Supprimer l'article -> **L'article et ses trois enregistrements associatifs sont supprimés. Les autres entités sont conservées.**

**Mise à jour**

- [x] Modifier id_source -> **changement dans la table : articles.**
- [x] Modifier id_article -> **changement dans les tables : classed, interaction et associated.**
- [x] Modifier id_category -> **changement dans la table : classed.**
- [x] Modifier id_tag -> **changement dans la table : associated.**
- [x] Modifier id_user -> **changement dans la table : interaction.**

### Tester la persistance après recréation du conteneur

Pour tester la persistance des données dans le volume docker, il nous faut supprimer le conteneur avec `docker compose down`, vérifier que le volume est toujours présent `docker volume ls`. Et enfin, recréer le conteneur avec `docker compose up -d`.

Dans mon test, j'ai créer une source fictive, que j'ai commit. Et j'ai ensuite supprimé le conteneur, pour le recréer. Tout cela pour vérifier que le volume reste intacte.

> **Attention** : pour la commande `docker compose down`, l'option `-v` permet la suppresion d'un volume associé.

Vérification dans le terminal **psql** :

```bash
docker compose exec db psql -U watcher_admin -d watcherdb

watcherdb=# select * from sources;
```

La source fictive est toujours présente dans ma base de données.