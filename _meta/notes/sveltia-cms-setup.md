# Sveltia CMS : configurer l'édition d'un site Quarto

Trace de l'installation faite pour le site de l'ALISP (`alisp59/site-alisp`), à reprendre pour une nouvelle configuration.

## Installation en place (ALISP)

Valeurs reprises d'une note d'avril 2026. Le côté dépôt a été vérifié le 2026-11-29, les côtés Cloudflare et GitHub ne l'ont pas été.

- Dépôt : `alisp59/site-alisp`, branche `main`, hébergé sur Netlify
- Compte GitHub `alisp59` : propriétaire du dépôt, compte partagé de l'association, login du CMS
- Proxy OAuth : Cloudflare Worker `https://sveltia-cms-auth.asso-isp-lille.workers.dev`, compte Cloudflare `asso-isp-lille`
- Variables du worker : `GITHUB_CLIENT_ID`, `GITHUB_CLIENT_SECRET`, `ALLOWED_DOMAINS` (`alisp.fr`)
- Application GitHub : OAuth App enregistrée sur `alisp59`, callback `https://sveltia-cms-auth.asso-isp-lille.workers.dev/callback`

## Nouvelle configuration

Source : le README de <https://github.com/sveltia/sveltia-cms-auth>, lu le 2026-11-29. Le relire avant de suivre ces étapes.

### Choisir la méthode d'authentification

Le README indique que ce proxy est inutile dans la plupart des cas : un jeton d'accès GitHub suffit quand seuls des utilisateurs techniques éditent. Pour des contributeurs non techniques, il recommande désormais « Sveltia CMS Additions » (aussi sur Cloudflare Workers, avec un assistant qui enregistre l'application GitHub). La suite décrit le proxy `sveltia-cms-auth`.

### 1. Déployer le worker

Créer un compte Cloudflare, puis déployer `sveltia-cms-auth` (bouton « Deploy to Cloudflare Workers » du README, ou `wrangler deploy` depuis un clone). Noter l'URL du worker.

### 2. Enregistrer une GitHub App

Le README ne documente plus l'OAuth App, qui reste néanmoins fonctionnelle.

- Redirect URI : `<URL du worker>/callback`
- Expire user authorization tokens : coché
- Request user authorization during installation, Device Flow, Webhook : décochés
- Permissions du dépôt : Contents et Pull requests en lecture et écriture, Metadata en lecture
- Relever le Client ID et générer un secret
- Installer l'application sur le compte propriétaire, limitée au dépôt du site

### 3. Configurer le worker

Dans les variables et secrets du worker : `GITHUB_CLIENT_ID`, `GITHUB_CLIENT_SECRET` (marqué « Secret ») et `ALLOWED_DOMAINS` (nom d'hôte du site).

### 4. Brancher le site

- `admin/index.html` : charge `https://unpkg.com/@sveltia/cms/dist/sveltia-cms.js` (sans version, donc toujours la dernière)
- `admin/config.yml` :

```yaml
backend:
  name: github
  repo: <propriétaire>/<dépôt>
  branch: main
  base_url: <URL du worker>

media_libraries:
  all:
    slugify_filename: true
```

- `_quarto.yml` : publier le dossier du CMS

```yaml
project:
  type: website
  resources:
    - admin/**
```

- Tester `<domaine>/admin` : connexion, puis une sauvegarde qui doit atteindre le site

### Pièges rencontrés

- Un champ non déclaré dans `admin/config.yml` n'est pas éditable mais survit à la sauvegarde. Celle-ci réécrit tout le YAML ou le frontmatter : champs déclarés en tête, les autres triés par ordre alphabétique, commentaires et lignes vides perdus (mesuré le 2026-12-04, Sveltia 5.4.1, mode dépôt local).
- `widget: markdown` reformate le texte et peut casser les shortcodes et les divs Quarto : utiliser `widget: text` pour ces contenus.
- Donner un `media_folder` à chaque collection, sinon les fichiers téléversés tombent dans le dossier global.
