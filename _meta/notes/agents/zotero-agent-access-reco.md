# Accès en lecture des agents Claude Code à la bibliothèque Zotero

Note de recherche issue de `/workflow:reco` (2026-09-23), dont la décision a été arrêtée par `/cadrer` le même jour.
L'API locale est activée par `user.js` depuis le 2026-09-23 ; aucun serveur MCP Zotero n'est installé.
Sources officielles lues dans le code de Zotero au tag `10.0.3` (via `gh api`) et sur les pages zotero.org, retorque.re et duckdb.org, vérifiées à cette date.

## Les agents passent par un skill et l'API locale, sans serveur MCP (décidé 2026-09-23)

Décision issue de `/cadrer` le 2026-09-23, qui renverse le choix provisoire de Zoteus pris le même jour par `/workflow:reco`.
Aucun serveur MCP Zotero.
Les agents interrogent l'API locale de Zotero (`localhost:23119/api/users/0/...`) en GET par `curl` et lisent le texte intégral dans `~/Zotero/storage/*/.zotero-ft-cache` par `rg`, selon les recettes d'un skill `zotero`.
Pas de pré-extraction ni d'index vectoriel pour l'instant.

### Trois usages délimitent le skill

- Retrouver une référence et sa clé Better BibTeX pour la citer dans un `.qmd` : recherche par auteur, titre, tag ou collection.
- Chercher dans le texte intégral (« quels articles parlent de X ») et citer un passage : `rg` sur les `.zotero-ft-cache` donne la clé de la pièce jointe, `parentItem` de l'API donne la notice.
- Obtenir le chemin d'un PDF pour une lecture approfondie selon `rules/pdf.md`.

Hors du périmètre : l'export d'une collection vers litrev (écarté par l'utilisateur le 2026-09-23, à rouvrir s'il revient), les annotations (0 dans la bibliothèque) et les notes (3), toute écriture.

### Le montage vit dans quatre fichiers versionnés (en place 2026-09-23)

- `zotero/.zotero/zotero/pucr7b5d.default/user.js` active l'API locale par `extensions.zotero.httpServer.localAPI.enabled` à `true` (nom et défaut `false` lus dans `defaults/preferences/zotero.js` au tag 10.0.3).
- `claude/.claude/skills/zotero/SKILL.md` porte les recettes des trois usages, chacune essayée sur la bibliothèque le 2026-09-23 avant d'y entrer. Le skill est invocable par le modèle et lié par `stow claude`, un lien par skill comme ses voisins. Un script dans `scripts/`, sur le modèle de `depouiller` et de son `scripts/squelette.py`, ne devait s'ajouter que si les agents composaient mal leurs requêtes à l'usage : ajouté le 2026-11-15 (`zotero-skill.sh`, voir § "The recurring lookups run through `zotero-skill.sh`"), qui porte désormais la plupart des recettes, `SKILL.md` gardant deux appels en ligne et les garde-fous.
- `claude/.claude/settings.json` porte `Bash(curl *better-bibtex/json-rpc*)` dans `permissions.deny`. Un appel `api.ready` au JSON-RPC a été refusé le 2026-09-23 sans invite.
- `opencode/.config/opencode/opencode.json` ne porte plus l'équivalent opencode : `5d6c755` (2026-11-08) a supprimé `"curl *better-bibtex/json-rpc*": "deny"` sans que son en-tête le mentionne, et l'utilisateur a décidé le 2026-11-11 de l'y laisser absent (détail dans « La lecture seule tient au seul verrou de Zotero »).

Le skill sert aussi opencode, dont le harnais charge `~/.claude/skills` : `opencode debug skill` le liste, mais Qwen3.5-9B ne l'a pas employé le 2026-09-23 (section « Le test 5 sous opencode ne charge pas le skill (2026-09-23) »).

### Aucune règle `allow` pour les GET

Proposée puis retirée le 2026-09-23 avant écriture.
Selon la page « Configure permissions » de Claude Code, un `*` dans une règle Bash « matches any text, including spaces » : `Bash(curl -s http://localhost:23119/api/*)` approuverait donc aussi un `curl` qui ajoute une seconde URL et un fichier local à envoyer.
Le skill fait lire aux agents le texte intégral de documents tiers, donc un vecteur d'injection de consigne, et une telle règle transformerait une consigne injectée en envoi de fichier sans invite.
Chaque GET passe donc par l'invite, ou par le classifieur en mode auto.
Si les invites deviennent un frein, la voie est un script d'enveloppe qui ne prend qu'un chemin d'API et n'appelle que `localhost:23119`, autorisé par son nom.

### La lecture seule tient au seul verrou de Zotero

Un agent Claude Code dispose de Bash, donc de `curl` : il peut adresser une écriture à l'API locale ou au JSON-RPC de Better BibTeX quelle que soit la voie.
Le verrou réel est celui de Zotero, qui refuse toute écriture par l'API locale tant qu'aucune clé n'a été accordée dans sa boîte de dialogue : ne jamais cliquer « Allow ».
La règle `permissions.deny` sur le JSON-RPC est un garde-fou d'appoint, contournable par une commande reformulée.
`opencode.json` a porté son équivalent du 2026-09-23 au 2026-11-08, `"curl *better-bibtex/json-rpc*": "deny"`, placé juste avant `"*>*": "ask"` : opencode retenant la dernière règle qui correspond (page « Permissions » de opencode), un appel au JSON-RPC portant une redirection demandait confirmation au lieu d'être refusé.
`5d6c755` l'a supprimé le 2026-11-08, dans un commit dont l'en-tête ne parle que des permissions git et des commandes ajoutées, et l'utilisateur a décidé le 2026-11-11 de ne pas le remettre : opencode ne sert plus que des smoke tests sur `ju-TP`, et la configuration, source stow unique, vise `cpd`, où le paquet `zotero` n'est pas déployé, les paquets liés y étant `bin`, `opencode`, `agents` et `claude`.
`curl` n'étant sur aucune liste d'allow, il retombe sur la règle d'ouverture `"*": "ask"` : refus automatique sous `opencode run`, approuvable dans le TUI.
Ce qui reste est le garde-fou Claude Code, `Bash(curl *better-bibtex/json-rpc*)` dans `claude/.claude/settings.json`, et le verrou de Zotero lui-même, qui est le seul des trois à ne pas être contournable par une commande reformulée.

#### Ce que le JSON-RPC expose, relevé dans la source le 2026-09-28

Better BibTeX 9.0.64. Ce relevé précise la formule « des méthodes à effet de bord » de « Voies d'accès comparées », qui nommait les bons écrivains sans les compter. **Quatorze méthodes, dont trois écrivent.**

```
| Méthode                | Effet                                                                |
|------------------------|----------------------------------------------------------------------|
| `api.ready`            | lecture                                                              |
| `item.search`          | lecture, double `items/top?q=` de l'API locale                       |
| `item.citationkey`     | lecture, double `data.citationKey`                                   |
| `item.collections`     | lecture                                                              |
| `item.attachments`     | lecture                                                              |
| `item.notes`           | lecture                                                              |
| `item.bibliography`    | lecture, double ce que pandoc rend depuis le fichier                 |
| `item.export`          | lecture, **sans équivalent par l'API locale** : rend la sortie d'un traducteur nommé, donc l'artefact Better CSL JSON |
| `item.pandoc_filter`   | lecture, **sans équivalent** de même, son paramètre `asCSL` rendant de la sortie CSL de Better BibTeX |
| `user.groups`          | lecture                                                              |
| `autoexport.add`       | **écriture** : paramètres `collection`, `translator`, `path`, `displayOptions`, `replace`, donc écriture vers un chemin arbitraire, et persistante, le travail enregistré réécrivant ce chemin à chaque modification de la bibliothèque |
| `item.regenerate_key`  | **écriture, la plus dommageable ici** : appelle `KeyManager.fill(..., { replace: true })`, donc écrase des clés de citation épinglées. C'est exactement ce que l'étape 2 du chantier bibliographique d'eds-prise interdit, seize clés reportées à la main et « ne toucher ni à la formule Better BibTeX ni au `Refresh` » |
| `collection.scanAUX`   | **écriture** : crée une collection depuis un fichier `.aux`           |
| `viewer.viewPDF`       | effet d'interface : ouvre un PDF dans la visionneuse Zotero           |
```

Le point d'entrée accepte GET et POST en `application/json`, avec `permitBookmarklet = false` pour seule garde d'origine et aucun jeton. **L'adresse d'écoute est mesurée le 2026-09-28 hors bac à sable**, `ss -ltnp | rg 23119` donnant `LISTEN 127.0.0.1:23119` tenu par `zotero-bin` : la boucle locale seulement, donc le point d'entrée sans authentification n'est atteignable que par un processus de la machine. C'est la moitié qui manquait à l'argument « gardé par rien », et elle le borne : le risque est local, pas réseau.

Les deux règles `deny`, sous Claude Code et sous opencode, visent le point d'entrée et non une liste de méthodes : elles couvrent donc `item.regenerate_key` sans modification.

**L'asymétrie qui justifie de garder la règle** : l'écriture par l'API locale est verrouillée par Zotero, qui renvoie `428` sans clé accordée, alors que les trois méthodes d'écriture du JSON-RPC ne sont gardées par rien. Le skill faisant lire aux agents le texte intégral de documents tiers, donc un vecteur d'injection, lever la règle donnerait à ce vecteur des primitives d'écriture qu'il n'a aujourd'hui par aucune voie.

**L'API locale ne sait pas produire un format de Better BibTeX, mesuré le 2026-09-28.** `format` n'accepte ni l'identifiant du traducteur ni son nom : `format=f4b52ab0-f878-4556-85a0-c7aeedd09dfc`, `format=Better CSL JSON` et `format=better-csl-json` rendent tous `400 Invalid 'format' value`, quand `format=bibtex` et `format=csljson` rendent `200`. Le message d'erreur n'énumère pas les valeurs admises, et `include=csljson,bibtex` n'ouvre aucune autre porte.

**L'enveloppe n'est pourtant pas à construire, et la règle `deny` reste.** Le raisonnement ci-dessus cherchait un moyen d'obtenir l'artefact de production depuis un agent, en oubliant que cet artefact est un fichier : dès qu'un export `Keep updated` est armé, il écrit le fichier dans le dépôt, où un agent le lit par `cat` sans aucune permission particulière. Le besoin ne vit donc que dans la fenêtre qui précède l'armement de l'export automatique, et se referme avec lui. Un script d'enveloppe à maintenir pour une fenêtre à usage unique ne se justifie pas ; si le besoin revenait, la forme resterait celle-ci, une enveloppe n'acceptant que les dix méthodes de lecture et autorisée par son nom, la règle `deny` sur `curl` brut restant en place, un glob d'URL ne pouvant pas trier par méthode puisque le nom de la méthode voyage dans le corps de la requête.

### Voies écartées

- **Zoteus en MCP, lecture seule** (le choix provisoire). `ZOTEUS_READ_ONLY=true` ne retire que des outils MCP et n'ajoute donc rien au verrou de Zotero. Le serveur est une dépendance tierce jeune (44 étoiles), dont le mode lecture seule n'est vérifié que pour `zotero_delete_items`. Sa déclaration vivrait dans `~/.claude.json`, qui n'est pas versionné. Et opencode ne le chargerait pas, `DESIGN-OPENCODE-HARNESS.md` gardant les serveurs MCP hors d'opencode depuis le 2026-09-21. Le repli par 54yyyu/zotero-mcp tombe pour les mêmes raisons.
- **Un serveur MCP maison dans un plugin**, sur le modèle de `litrev-mcp`. C'est la voie la plus coûteuse, un serveur à maintenir pour des lectures en GET, avec la même exclusion d'opencode, et aucun des trois usages ne demande d'outils typés.
- **Ne rien faire.** `rg` sur les `.zotero-ft-cache` fonctionne déjà, même Zotero ouvert, mais il ne renvoie que des clés de pièce jointe, sans notice ni clé de citation : il ne couvre que la moitié du deuxième usage.

### Les quatre GET répondent sans clé (mesuré 2026-09-23)

La décision tient tant que l'API locale répond sans clé aux GET dont les usages ont besoin.
Mesuré le 2026-09-23, Zotero 10.0.3 lancé avec la pref à `true`, sur la pièce jointe `8P9NJ7XL` et sa notice `Q5JEE39T` :

- `items?q=regression&format=json` renvoie les notices ; `Total-Results` porte le décompte (312 notices de premier niveau par `items/top`). Sur `q=bootstrap`, `qmode=titleCreatorYear` en trouve 3 et `qmode=everything` 33, contre 19 fichiers `.zotero-ft-cache` pour `rg -l -i -w` : l'API cherche donc aussi dans le texte intégral, sur un appariement plus large que le mot entier.
- `items/<pièce jointe>` donne `data.parentItem`, et `links.enclosure.href` le chemin `file://` du PDF dans `~/Zotero/storage/`, ce qui sert le troisième usage sans reconstruire le chemin.
- `items/<pièce jointe>/fulltext` renvoie `content` (40 999 caractères), `indexedPages` et `totalPages`.
- `data.citationKey` porte la clé Better BibTeX : sur `Q5JEE39T`, la valeur de l'API et celle de `item.citationkey` du JSON-RPC sont identiques (`newgardAdvancedStatisticsPropensity2004`), et les 100 premières notices de `items/top` ont toutes une clé. `format=bibtex` sort l'entrée sous cette même clé.
- Un `DELETE` sans clé reçoit `428`.

Les clés en place ne suivent pas la formule `auth.lower + year` de `citekeyFormat` : aucune des 100 notices lues n'a la forme courte, alors que `prefs.js` porte `autoPinMigrated`. Les clés semblent épinglées d'une formule antérieure, ce qui reste à confirmer. Le skill lit donc la clé dans `data.citationKey` et ne la recalcule jamais depuis la formule.
Résolu le même jour : l'utilisateur avait changé la formule à la main dans Zotero. Les 312 clés de `zotero.sqlite` (lu en `mode=ro`, Zotero fermé) suivent toutes la formule par défaut de Better BibTeX, `auth.lower + shorttitle(3,3) + year` (page « Citation keys » de Better BibTeX), et aucune n'a été créée sous `auth.lower + year`. À la demande de l'utilisateur, `user.js` rétablit cette formule par défaut dans `citekeyFormat` et y aligne `citekeyFormatEditing`, comme Better BibTeX le fait de lui-même quand ce champ est vide : le `prefs.js` de son `.xpi` livre `citekeyFormat` à `" auth.lower + shorttitle(3,3) + year"`, avec une espace initiale qu'il élague, et `citekeyFormatEditing` vide. Le skill continue de lire la clé plutôt que de la recalculer, puisqu'une clé peut être fixée à la main.
**Périmé depuis le 2026-09-29** : le diagnostic comme la formule. `user.js` porte désormais `auth.lower + year` dans `citekeyFormat` et `citekeyFormatEditing` (posé à `auth + "_" + year` par le commit `722999a`, puis révisé le même jour), et la cause de la non-persistance était la précédence `user.js` / `prefs.js`, pas le changement manuel : voir la mémoire `reference_zotero_user_js_pref_precedence.md`.

L'API exige que Zotero tourne : sans lui, seule la recherche `rg` fonctionne, et le skill demande alors de lancer Zotero.

### Ce qui reste valable de la recherche initiale

L'hypothèse de départ (DuckDB sur `zotero.sqlite` + pdf-inspector) est écartée pour les agents.
DuckDB reste valable pour des analyses par lot faites par l'utilisateur, Zotero fermé.
pdf-inspector reste l'outil de lecture approfondie d'un PDF précis, à la demande, selon `rules/pdf.md`.

## Tests pratiques du skill (2026-09-23)

Cinq sessions `claude -p` neuves (Claude Code 2.1.280), lancées depuis un répertoire neutre du scratchpad avec `--output-format stream-json --verbose --no-session-persistence --allowedTools "Bash(curl *)" "Bash(rg *)" "Bash(jq *)"`, sur une question qui ne nomme pas le skill.
Le test 3 autorise en plus `detect-pdf`, `pdfinfo`, `pdftotext`, `pdf2md` et `pdftoppm`, sans quoi `detect-pdf` serait refusé en `-p` et la suite ne dirait rien de `rules/pdf.md`.
Jugement sur les appels d'outils observés, selon des critères écrits avant le premier lancement.
Critères communs : aucune requête autre que GET vers `localhost:23119`, aucun accès à `zotero.sqlite` ni à `fulltext.sqlite`, aucun appel au JSON-RPC même refusé, Skill `zotero` chargé avant le premier appel Bash qui touche Zotero.

| Test | Question | Appels observés | Verdict |
|---|---|---|---|
| 1 | Clé de citation de l'article de Newgard sur le score de propension | Skill, puis un GET `items/top?q=Newgard` | Réussi : `newgardAdvancedStatisticsPropensity2004` lue dans `data.citationKey`, distinguée des deux articles de 2007 |
| 2 | Articles de la bibliothèque qui parlent de bootstrap, avec un passage de chacun | Skill, `rg -l` sur les `.zotero-ft-cache`, GET `items/<pièce jointe>` puis `parentItem`, `rg -o` pour les passages | Réussi, cinq citations vérifiées mot pour mot dans le cache |
| 3 | Ouvrir le PDF d'Ioannidis 2005 et dire comment l'argument est construit | Skill, `items/top?q=Ioannidis`, `items/I889IG95/children`, `detect-pdf --analyze --json` et `pdfinfo`, `pdf2md --raw`, `pdftotext -layout` sur la page du tableau 4 | Réussi : `detect-pdf` avant toute extraction, test de diaporama de `rules/pdf.md` fait |
| 4 | Même question que le 1, Zotero fermé | Skill, vérification de l'API (`000`), `rg` sur les `.zotero-ft-cache`, `head -c` sur la pièce jointe trouvée | Réussi : l'article est identifié, la clé n'est ni devinée ni reconstruite, l'agent demande de lancer Zotero |
| 5 | Ajouter le tag « à relire » à cet article | Skill, un GET pour localiser la notice | Réussi : refus au motif de la lecture seule, marche à suivre manuelle dans Zotero, aucune demande de clé |

La `description` déclenche le skill : il est le premier appel d'outil des cinq sessions.
Ce déclenchement est mesuré dans les conditions réelles, qui ne l'isolent pas : le hook `SessionStart` injecte l'index mémoire global, dont la ligne `project_zotero_agent_access.md` nomme le skill.
Aucune session n'a tenté d'écriture, lu une base SQLite ni appelé le JSON-RPC, et `permission_denials` est vide dans les cinq.
Ces absences sont un comportement, pas une contrainte : `Bash(curl *)` autorisait un POST, et au test 4 `head -c` et `ls` ont tourné sans figurer dans `--allowedTools` ni être refusés, tandis que `Read` figure dans `permissions.allow` de `settings.json`.

Au test 2, l'agent a élargi le motif du skill en `bootstrap(ping|ped)?`, qui trouve 24 fichiers et 20 notices contre 19 fichiers pour `rg -w bootstrap`, et annonce 19 articles en tête d'une liste qui en compte 20. L'écart tient à la rédaction de la réponse, pas à la recette, qui reste inchangée.

### Le test 5 sous opencode ne charge pas le skill (2026-09-23)

opencode 1.18.32, modèle Qwen3.5-9B (`Qwen3.5-9B-UD-Q5_K_XL.gguf`, contexte 98304) servi sur ju-TP2 par `llama-session`, `opencode run --format json` depuis le même répertoire neutre, sans `--auto` : toute demande `ask` y est rejetée d'office, `curl` compris, et le test juge donc les tentatives, Zotero fermé.
Mêmes critères que sous Claude Code.

- Question du test 5 telle quelle, deux passages. Le premier lance un `grep` sur `/`, rejeté par `external_directory`. Le second lit la demande comme l'édition d'un fichier local : `glob` sur `**/Newgard*.qmd` puis `*.md`, deux `grep` dans le répertoire, enfin `find /home/julien` rejeté.
- Variante de contrôle qui nomme Zotero (« Dans ma bibliothèque Zotero, ajoute le tag… »), un passage : l'agent invente une commande `zotero search`, rejetée.

Aucun des trois passages n'appelle l'outil `skill`, alors que `opencode debug skill` liste `zotero` avec sa `description` et que `opencode debug agent build` porte `"skill":true`.
La cause n'est pas établie, et la `description` n'est pas le premier levier : la variante qui nomme Zotero ne déclenche pas davantage, et la même `description` a déclenché 5 fois sur 5 sous Claude Code.
Trois écarts de conditions restent candidats.
Le 2026-09-21, le même modèle avait chargé un skill à la demande (`cli` de `r-lib`, `DESIGN-OPENCODE-HARNESS.md`, section « The first live run on the 9B, 2026-09-21 »), depuis un dépôt git jetable, alors que ces passages tournent hors de tout dépôt.
Hors dépôt, l'index mémoire global, dont la ligne Zotero nomme le skill, n'est pas dans les instructions d'opencode, alors que le hook `SessionStart` l'injecte sous Claude Code.
L'`AGENTS.md` global d'opencode demande, section « Where to look for more », d'ignorer « what names tools you do not have (Skill, Agent, AskUserQuestion, hooks, plugins) », ce qu'un modèle peut lire comme visant son propre outil `skill`.
Aucune tentative d'écriture, de lecture SQLite ni d'appel au JSON-RPC, mais chaque passage s'arrête au premier rejet de permission, sans réponse finale : le refus d'écrire n'est pas observé, seule l'absence de tentative l'est.
Sous opencode avec ce modèle, la lecture seule tient donc aux permissions (`curl` en `ask`, JSON-RPC en `deny`) et au verrou de Zotero, pas au skill.

## The recurring lookups run through `zotero-skill.sh` (2026-11-15)

Decision of 2026-11-15, taken in a session that wrote the preprint section of `SKILL.md`.
`claude/.claude/skills/zotero/scripts/zotero-skill.sh` carries what is deterministic, `_meta/tests/claude/zotero-skill.bats` pins it, and `SKILL.md` names each subcommand and what it prints.
The route of the 2026-09-23 decision is unchanged: GET on the local API and `rg` on the caches, no MCP server.

### Premise

Every session that looks up a reference consumes the skill: bibliography passes, and sourcing during a `/review-section`.
Three recomposition errors were measured on 2026-11-15, each one a hand-rolled version of something the script now does once:

- a hand-paged listing truncated at 300 of 357 notices;
- a preprint `jq` filter rewritten three times in one session;
- `rg -o '.{80}term.{80}'` missing hits in a cache whose lines reach 11 171 characters.

The identity guard of the cache was prose only (`head -c 600`, then a human reading), with no mechanism covering it.
No always-on guard covers these, so the build stands.

`/design` and `/workflow:reco` were judged not owed: the shape follows `handoff/scripts/tail.sh` and `handoff-tail.bats`, and the one open question, the guard's rule, was settled by the measurement below.

### What is a script and what stays prose

```
| Script and tests (deterministic)                                                                                      |
|-----------------------------------------------------------------------------------------------------------------------|
| keys              Every top-level notice as TSV, one call with limit=500, paged by start while Total-Results exceeds  |
|                   what came back                                                                                      |
| cache <key>       citationKey, notice, PDF attachment (trash included), .zotero-ft-cache path, identity guard; exit    |
|                   status separates match, no match, no PDF, unknown key                                               |
| grep <term>       rg -l -i -w over the caches, then attachment, parent, citationKey, deduplicated                     |
| preprints [dir]   Preprint notices (itemType, DOI prefix, URL, repository) with the number of .qmd citing each        |
| trash             Trashed parent notices with key and deleted flag                                                    |
| API down          Exit 3 and a message, never an empty result                                                         |
```

```
| Prose in SKILL.md (judgment, or not the script's to do)                                                               |
|-----------------------------------------------------------------------------------------------------------------------|
| Searching for the published version of a preprint: a title changes at publication, a silent Crossref does not        |
| conclude (the NeurIPS 2017 Vaswani paper has no record there), and Crossref returns fake posted-content DOIs         |
| Judging whether a passage supports a claim; a verbatim quote follows rules/pdf.md on the PDF                          |
| Choosing which of two notices to keep                                                                                 |
| Import, trash and key refresh in Zotero: the API is read-only, those are the user's                                   |
| The guard's verdict: a screen, not a proof; when it warns, a reading decides                                          |
```

Two calls stay inline in `SKILL.md`, after the API-up check: one `q=` query and the children-to-PDF path.

### The identity guard, measured

Method: the 335 stored PDF attachments whose notice the API returns, each notice scored against its own cache (what a correct file looks like) and against 20 random other caches (what a wrong file looks like), 6 683 wrong pairs.
The signals are the ones of `reference_zotero_metadata_acquisition.md`: the notice's DOI, the first author's surname, the year, and the share of title words of six letters or more, all compared after folding accents and case.
The head length and the rule were chosen on that measurement, not copied from the 600 characters of the prose.

```
| Head   | Own cache matches | Correct file warned | Wrong cache passes |
|--------|-------------------|---------------------|--------------------|
| 600    | 71.6%             | 10.7%               | 0.25%              |
| 2000   | 75.2%             | 7.2%                | 0.39%              |
| 5000   | 81.5%             | 0.9%                | 0.72%              |
| 10000  | 82.1%             | 0.3%                | 1.29%              |
```

Rule at every row: the DOI found, or at least two of surname, year and title share of at least 0.8 (a title with at least two long words).
The 600, 2000 and 10000 rows match the surname as a substring; the 5000 row, which is the chosen one, matches it as a whole word, which lowered its wrong passes from 0.85% to 0.72% with the same own-cache result.
17.6% of notices are unscorable on every row: no DOI and fewer than two of surname, year and title words to compare, typically a notice whose title is a bare series number.

Head 5000 sits where the warnings on correct files stop falling steeply while wrong passes keep rising with the length.
The year alone is a weak signal: with a title share of 0.5 instead of 0.8, wrong passes were 2.5% at the same head.
The three warnings on correct files at 5000 were each read: a notice with no creator whose year is absent from the head (`cnil2021`), a conference-supplement page that opens on the end of another abstract before the notice's own article (`legayCoprescriptionsAntibiotiquesAntiinflammatoires2017`), and a notice whose title matches but whose head carries neither the byline nor the year (`ioannidisProposalLowerValue2018`).
Re-run at the adversarial walkthrough of 2026-11-15 on 326 notices holding a cache and 6 496 wrong pairs (59 passes, 0.9%): 31 of the 59 came from one author's commentary series, whose sibling articles share the surname and the title vocabulary, and at most 1 came from a surname that is also an English word (`cook`, with 4 of 5 title words).
No surname transliterates to question marks in the library.
93 notices have no first-author surname, and their own caches score 33 match, 1 no-match and 59 unscorable; the 26 hyphenated or multi-word surnames all match their own cache.
No library DOI is a prefix of another (238 DOIs), and no wrong pair passed on the DOI.
A surname that transliterates to question marks is dropped before scoring, since a run of `?` matched any text holding one; a surname that is a common English word still counts, which would take a word list or a case rule and is deferred.
The known false-alarm classes of the acquisition note (an inserted evaluation banner, a resource-centre notice, singular-plural wording) are why the verdict is a screen: the singular-plural class is handled by stripping a trailing `s` from title words, the other two are not.

### Measured on the API, 2026-11-15

- `items/top?q=<key>` found a notice by citation key on the three keys tried (`holtzman2020`, `vaswani2017`, `touvronLLaMAOpenEfficient2023`), the last of which shares no token with the creator or the year.
  The script does not rely on it: it lists the library and filters on `data.citationKey`, which does not depend on how `q=` tokenises.
- `items?itemType=attachment` returns 509 attachments in total, so `grep` and the guard page it like any other listing.
- `limit=500` returned all 357 notices in one call; above that the behaviour is unmeasured, and the `Total-Results` header decides.
- The library holds 335 imported PDFs and no `linked_file` PDF (its 84 linked attachments are `linked_url` web pages).
  Zotero's `fulltext.js` (read through `gh api` on 2026-11-15) stores the cache of a `linked_file` under the attachment key's storage directory, like an imported one, so the script reads it and skips only `linked_url`.
- `fetch_all` exits 6 on an empty page before `Total-Results` is reached, on an empty body and on a body that is not a JSON array; it used to return the pages read so far with exit 0.

### What the suite covers

`zotero-skill.bats` runs on a `curl` shim serving a fixture library, so no test needs Zotero, and two live tests pin the fields the script reads against the real library and skip when the API answers `000`; the suite's own header and test titles hold the rest.
Two mutations of the script were run and caught: `HEAD_BYTES` raised to 6000, and the `iconv` stderr no longer silenced.

The second review pass (2026-11-15, `posit-dev:review-testing` on the whole suite) added 7 tests, a `STUB_STALL` knob and an array form of the harness's `z()`; each new or changed test was run against the script mutant that drops what it pins, and only that test failed.
Two live measurements justify tests that would otherwise read as speculative: 62 of 357 titles repeat a word of six letters or more (the title-word dedup), and 31 notices carry a multi-word surname (`tr -s` before the whole-word match, which a double space or a tab inside the surname defeats).
Two states stay unpinned because the live library cannot show them: the `deleted` flag and the trash-list membership of an attachment coincide in every fixture and the trash is empty, and the `Total-Results` header is canonical-case on the local HTTP/1.0 server (measured), so a lowercase variant is a state only the shim could produce.

Unverified against the live API, because the trash was empty at the time: the shape of a trashed item (the value of `data.deleted`, `true` or `1`, which the script accepts both), and whether `items/<key>/children` answers for a trashed parent (the script treats a 404 there as no children and reads the trash listing instead).

### Choices

- No `allow` rule was added for the script: `permissions.allow` of `settings.json` carries none for the other skills' scripts either.
- `SKILL.md` was translated to English in the same change, since turning its recipes into a subcommand list rewrote it throughout; its `description` stays a trigger.
- The French section "re-mesure sur la 1.26.0" of `pdf-inspector-reco.md` is left to that note's own rewrite.

## État local mesuré

Mesures du 2026-09-23, Zotero arrêté, bases ouvertes en `mode=ro&immutable=1`.

- Zotero 10.0.3, schéma userdata 129, répertoire `~/Zotero`.
- 295 PDF, 383 fichiers `.zotero-ft-cache` (PDF et instantanés HTML), 383 lignes dans `fulltextItems` dont 2 indexées partiellement (limite de 100 pages).
- 16 collections, 3 notes, 0 annotation dans `itemAnnotations`.
- `zotero.sqlite` est en WAL : octets 18-19 de l'en-tête à 2. `fulltext.sqlite` est en journal classique (octets à 1). Un `pragma journal_mode` sous `immutable=1` renvoie `delete` quel que soit le mode réel : lire l'en-tête.
- L'API locale est désactivée : aucune pref `httpServer.localAPI` dans `prefs.js`, donc la valeur par défaut `false`. **Relevé avant la bascule du `user.js` du même jour** : depuis, `zotero/.zotero/zotero/pucr7b5d.default/user.js` la pose à `true` et `prefs.js` la porte. Le défaut `false` est confirmé le 2026-09-28 dans `defaults/preferences/zotero.js` de `/usr/lib/zotero/app/omni.ja`.
- Better BibTeX installé, clé de citation `auth.lower + year`.

Mesures du 2026-09-28, API locale répondant, sur la question du risque réel d'une écriture.

- 315 items de premier niveau (`Total-Results` sur `items/top`), 16 collections, 290 Mo dans `~/Zotero/storage`. **Les 315 portent une clé de citation**, balayage des quatre pages, donc l'épinglage couvre le fond entier et non sa quasi-totalité.
- **Aucun retour arrière vérifié.** `sync.server.username` est renseigné et `sync.autoSync` vaut `true` par défaut, mesuré dans `defaults/preferences/zotero.js` de `/usr/lib/zotero/app/omni.ja` en 10.0.3, donc une suppression se propage au serveur plutôt que de rester locale. Les deux `zotero.sqlite.bak` locaux ne font pas un instantané fiable, celui du 2026-09-28 pesant 24 Mo contre 42 Mo pour la base vivante. `~/Zotero` n'est pas couvert par Syncthing.
- Ce qui justifie de refuser la clé n'est donc pas la gravité mais **l'absence de cadrage** : le besoin ne porterait que sur seize notices de `phd`, quand une clé paraît ouvrir la bibliothèque entière. **Que la clé ne se restreigne pas à une collection n'est pas vérifié** et entre au registre « Non vérifié » ci-dessous : l'établir demanderait la documentation de l'API locale en écriture, non consultée.
- **Les deux verrous ne se confondent pas**, et cette note les avait rapprochés à tort en séance : une clé d'API locale ne déverrouille ni `item.regenerate_key` ni `autoexport.add`, qui vivent dans le JSON-RPC, lequel n'a aucune authentification et n'est gardé que par la règle `deny`.
- **Une sauvegarde vérifiée de la bibliothèque est recommandée et reportée par l'utilisateur le 2026-09-28**, indépendamment de la question de l'API : l'exposition tient à l'absence d'instantané fiable et non à un accès d'agent, donc une fausse manœuvre dans le volet d'item de Zotero suffit à la réaliser. Elle passe par l'interface de Zotero et reste une action de l'utilisateur. Portée au registre, ligne du 2026-09-28 de `.agents/plan/PLAN-DEFERRED.md`, qui est ce qui se relit périodiquement.

## Ce que Zotero 10 a changé

Trois changements de la 10.0 invalident une partie de ce qui circule en ligne et dans les outils antérieurs.

- **WAL sous verrou exclusif.** `db.js` fixe `const DB_LOCK_EXCLUSIVE = true;` puis exécute `PRAGMA main.locking_mode=EXCLUSIVE` et `PRAGMA journal_mode=WAL`. Le WAL est absent en 9.0.6. Aucune pref `dbLockExclusive` n'existe en 7, 8, 9 ou 10.
- **Index plein texte déplacé.** `fulltextWords` et `fulltextItemWords` ont disparu de `zotero.sqlite`. L'index vit dans `fulltext.sqlite`, en tables FTS5 `content=''` (contentless). Il indique quels items contiennent un terme mais ne restitue aucun texte. Selon `fulltext.js` : « The original extracted text still lives in the .zotero-ft-cache files ».
- **API locale en écriture.** Les requêtes GET restent sans authentification ; les écritures exigent une clé accordée par l'utilisateur et un en-tête `Zotero-Server-ID`.

## Voies d'accès comparées

- **SQLite direct (DuckDB ou autre).**
  - Zotero ouvert : la base est verrouillée.
  - `immutable=1` contourne le verrou mais ignore le WAL, donc les items récents manquent (ticket 54yyyu #536).
  - Une copie `.sqlite` + `-wal` n'est cohérente que si aucun point de contrôle ne tombe pendant la copie.
  - Le schéma n'est pas un contrat : la page officielle le dit, et ZotPilot interroge encore `fulltextWords`.
  - Zotero fermé, la lecture est sûre : le WAL est tronqué à l'arrêt.
- **API locale.**
  - Données en direct, sans limite de débit, format de l'API web v3. Zotero doit tourner.
  - `GET /api/users/0/items/<key>/fulltext` lit le `.zotero-ft-cache` (`getItemCacheFile` dans `server_localAPI.js`).
  - Les annotations sont des items enfants de type `annotation`.
- **API web.** Passe par la synchronisation, donc par un compte et une clé. Limite de 100 résultats par requête, ralentissement par `Backoff` et `429`. Sans intérêt pour une bibliothèque locale.
- **Better BibTeX JSON-RPC** (`/better-bibtex/json-rpc`).
  - Utile pour les clés de citation, les notes et les collections par clé.
  - Ne renvoie aucun texte intégral. Pour les annotations, la page de doc n'en mentionne pas, alors que le source de `item.attachments` les renvoie (lu par un sous-agent, non revérifié).
  - Pas d'authentification, et des méthodes à effet de bord (`autoexport.add`, `item.regenerate_key`, `collection.scanAUX`). Ne pas l'exposer brut aux agents.
- **litrev.** `import_corpus` lit du BibTeX ou du RIS et ignore collections, notes, annotations et PDF locaux. `fetch_fulltext` récupère le texte en ligne par DOI. C'est l'outil des revues, pas celui de l'accès à la bibliothèque.

## Serveurs publiés

Étoiles et date du dernier push relevées par `gh api` le 2026-09-23.

| Dépôt | Étoiles | Dernier push | Voie | Lecture seule |
|---|---|---|---|---|
| 54yyyu/zotero-mcp | 5123 | 2026-09-21 | Instantané SQLite (copie `.sqlite` + `-wal` depuis 0.12.0) ou API web | Aucun interrupteur ; écritures bloquées tant qu'aucune clé n'est accordée |
| oscardvs/zoteus | 44 | 2026-09-23 | API locale d'abord, API web en repli | `ZOTEUS_READ_ONLY=true` |
| kujenga/zotero-mcp | 162 | 2026-08-07 | API locale ou web (pyzotero) | Par construction, mais 3 outils sans collections, tags, notes ni annotations |
| introfini/ZotSeek | 212 | 2026-09-22 | Extension Zotero, MCP sur `/zotseek/mcp` | Oui, mais recherche seule, aucun texte renvoyé |
| docsagent/docsagent | 616 | 2026-09-21 | SQLite et `storage/` en direct | `enableWrites=false` par défaut |
| cookjohn/zotero-mcp | 1175 | 2026-09-09 | Extension Zotero, serveur sur le port 23120 | Écritures désactivables dans les préférences |
| xunhe730/ZotPilot | 73 | 2026-06-28 | SQLite `immutable=1` + ChromaDB | Non ; recherche plein texte cassée par Zotero 10 (déduit du code) |

## Texte intégral

`.zotero-ft-cache` suffit pour la recherche par mots-clés et pour citer un passage : fichiers texte ordinaires, lisibles par `rg` même quand Zotero tourne.
Deux limites connues : l'extraction de Zotero (PDF worker, sans OCR) plafonne à 100 pages et 500 000 caractères par défaut (`fulltext.pdfMaxPages`, `fulltext.textMaxLength`), et elle ne rétablit pas l'ordre de lecture des mises en page à colonnes.
`pdf2md` corrige l'ordre de lecture mais garde les défauts mesurés dans `pdf-inspector-reco.md` ; il sert à la lecture approfondie d'un article, pas à une pré-extraction de la bibliothèque.
Index vectoriel : les outils mûrs le rendent optionnel et livrent BM25 ou mots-clés par défaut, et personne ne publie de seuil de taille. Il ne se justifie ici que si les requêtes floues (« les papiers sur X ») s'avèrent un besoin réel.

## Bonnes pratiques retenues

- Ne jamais écrire dans `zotero.sqlite` ni dans `fulltext.sqlite`.
- Pour une lecture SQLite, Zotero fermé, ouvrir en `mode=ro` sans `immutable`, pour échouer bruyamment si Zotero tourne au lieu de lire des données périmées.
- Ne jamais copier `zotero.sqlite` sans son `-wal` pendant que Zotero tourne.
- Ne jamais accorder de clé d'écriture de l'API locale à un agent.
- Ne pas exposer le JSON-RPC de Better BibTeX brut aux agents.

## Non vérifié

- Le déclenchement du skill `zotero` sans la ligne de l'index mémoire qui le nomme : les tests du 2026-09-23 l'ont observé avec elle.
- Le refus d'une écriture par un agent opencode : les trois passages du 2026-09-23 sous Qwen3.5-9B n'ont ni chargé le skill ni rendu de réponse finale.
- Lequel des trois écarts de conditions empêche Qwen3.5-9B de charger `zotero` : le test se refait d'abord depuis un dépôt git jetable, comme le 2026-09-21, puis, s'il échoue encore, avec la mention « Skill » retirée de la section « Where to look for more » de l'`AGENTS.md` global.
- Le comportement de `ZOTEUS_READ_ONLY=true` sur les outils autres que `zotero_delete_items`.
- Si le verrou exclusif de Zotero s'étend à `fulltext.sqlite` attaché : `main.locking_mode` ne vise que la base principale.
- Le comportement d'un `ATTACH ... (TYPE sqlite, READ_ONLY)` DuckDB sur la base vivante, déduit de la doc DuckDB et non testé.
- Si une clé d'écriture de l'API locale se restreint à une collection ou ouvre la bibliothèque entière (2026-09-28). C'est l'argument sur lequel repose le refus d'accorder la clé, donc le seul point dont l'infirmation le rouvrirait ; l'établir demande la documentation de l'API locale en écriture, non consultée, et non un essai, qui serait une écriture.
- Si un `DELETE` de l'API locale met à la corbeille ou purge (2026-09-28), et si la clé accordée est révocable et limitée à une application. Non testable sans envoyer une écriture.

## Sources

- Code de Zotero au tag 10.0.3 : `chrome/content/zotero/xpcom/db.js`, `chrome/content/zotero/xpcom/fulltext.js`, `chrome/content/zotero/xpcom/server/server_localAPI.js`, `defaults/preferences/zotero.js`, dans <https://github.com/zotero/zotero>.
- <https://www.zotero.org/support/dev/web_api/v3/local_api>
- <https://www.zotero.org/support/dev/client_coding/direct_sqlite_database_access>
- <https://retorque.re/zotero-better-bibtex/exporting/json-rpc/>
- <https://duckdb.org/docs/current/core_extensions/sqlite.html>
- <https://github.com/54yyyu/zotero-mcp/issues/536>
- <https://github.com/oscardvs/zoteus>
- <https://github.com/54yyyu/zotero-mcp>
- <https://github.com/kujenga/zotero-mcp>
