# AGENTS.md - _quarto-utils

## Role

- Seule brique de config partagee de la flotte d'enseignement : profils de rendu, themes, filtres, extensions, workflows reutilisables, gabarits de devcontainer. Un seul depot remplit ce role ; les cours ne dupliquent rien.
- Il est consomme par deux mecaniques distinctes : sous-module epingle par un commit dans chaque assemblage, et workflow reutilisable appele par les wrappers de rendu. Une modification peut etre vivante dans l'une et pas dans l'autre : les deux se verifient cote serveur.
- Le decoupage des fichiers de profil par defaut est partage : les cours pointent dessus par liens symboliques. Un cours ne materialise pas une copie de ces fichiers pour corriger un detail local.

## Regles de modification partagee

- Une modification partagee part d'une branche, est prouvee chez au moins un consommateur (rendu vert avec l'etage de publication execute, lu au niveau job), et seulement alors devient une version consommee. Un tag sans temoin consommateur n'est pas une version livree.
- Retirer ou renommer un input du workflow reutilisable sans vague couplee produit une panne de preparation du job, sans log ni annotation chez les consommateurs : l'absence de job n'est pas un succes.
- Les grands blocs de commande des workflows reutilisables ont une contrainte de longueur structurelle, imposee par le moteur d'orchestration et non par le gout : une garde, une condition supplementaire, ou un appel se place dans sa PROPRE etape, jamais dans un bloc deja volumineux. Le comptage se fait sur le fichier, pas de memoire.
- Un input dont la valeur par defaut ne publie pas est un piege de faux vert : la ligne de garde de publication doit etre verifiee dans tout wrapper que l'on touche.

## Validation avant "fait"

- Une version, un epinglement, une valeur de workflow ou d'image : lus sur la distante (`ls-remote`, API des refs), jamais deduits d'un document ni d'un souvenir de session.
- Un verdict de CI : lu au niveau job, jamais au niveau run.
- Une publication : prouvee par le corps de page et son horodatage. Un `404` prouve la non-publication ; un `200` ne prouve pas la fraicheur.
- Une affirmation d'un agent sur un commit, un tag ou une poussee est une hypothese jusqu'a relecture du fichier, de l'index et du serveur.
- Aucune poussee sans go-ahead humain individuel (ADR-04).

<!-- ADR-REGISTRY:BEGIN source=Teaching/TEACHING-FLEET.md -->
## Registre ADR

| ADR | Règle | Statut |
|---|---|---|
| ADR-01 | Un owner formel unique par projet. Une règle, pas un constat : tous les owners ne sont pas désignés. | actif |
| ADR-02 | Une fiche de démarrage est du contexte de session, jamais un fait daté. | rescopé par ADR-18 : le lieu durable du contexte d'un projet est son propre `AGENTS.md` versionné ; la distribution par copie n'est plus la voie |
| ADR-03 | Aucun énoncé d'état (commit, poussée, tag, fusion, écriture, suppression) sans relecture côté serveur ou côté dépôt. Une reconstitution qui n'exécute pas l'outil ne prouve rien. | actif |
| ADR-04 | Go-ahead humain explicite, formulé pour cette ressource et cette action, par mutation. Une autorisation dont la charge change est périmée et s'obtient de nouveau. | actif |
| ADR-05 | Le gel de la flotte est décidé et levé par l'humain. Sa valeur courante ne vit pas dans un fichier de doctrine : elle se lit côté serveur et au lieu d'état que nomme `TEACHING-FLEET.md`. | actif ; la valeur que ce registre portait en est retirée par ADR-18 |
| ADR-06 | Un owner unique pour `_quarto-utils` ; les autres flux n'y touchent pas. | actif |
| ADR-07 | Timeout borné sur toute commande, fail-fast sur toute atteinte non vérifiée. Une vérification perdue n'est jamais une vérification réussie. | actif |
| ADR-08 | Une preuve durable a un lieu durable : un ref, un tag, un artefact versionné. Jamais un fichier temporaire, jamais un objet git non atteignable. | actif |
| ADR-09 | Éligibilité scrub : fence `{.bash}`, légende « Capture de l'atelier - commandes et sortie, non exécutées par le rendu : », et honnêteté par document (vérifier `execute:` et `eval:` du document avant toute formulation). | actif |
| ADR-10 | Un `404` ne veut pas dire absent : l'API de contenu et l'arbre git ne couvrent pas le même espace. | actif |
| ADR-11 | Bundle du travail avant toute mutation git. | actif |
| ADR-12 | zsh ne découpe pas les mots : tableaux, ou sortie délimitée et lue proprement. | actif |
| ADR-13 | Le journal du corpus est la source unique de l'état **transverse** ; l'état d'un seul dépôt vit dans l'`AGENTS.md` de ce dépôt. | rescopé par ADR-17 |
| ADR-14 | Un projet ne publie pas son propre verdict. | actif |
| ADR-15 | *Aucun énoncé : cet identifiant n'a jamais été émis.* Il n'est pas remplacé, pour que les références à ADR-16 et ADR-17 restent vraies. | non émis |
| ADR-16 | Une passe de transfert d'état n'est pas une mission de contenu : pas de leçon, pas de TP, pas de relance de CI, pas de changement d'épinglage. Un dépôt par rédacteur ; une reprise commence par une remesure fraîche. | actif |
| ADR-17 | Un `AGENTS.md` de projet porte une zone mince sans fait daté, puis une unique section de registre de session. | modifié par ADR-18 : la borne ne se pose plus par position mais par classe de région, §11 |
| ADR-18 | Trois classes de région, §11 : ce qui est gelé est l'information et ses ancres, pas la phrase ; la zone mince est éditoriale sous retrait nommé ; le plancher dur de la mutation est inchangé. | actif |

## Invariant de vérification des montages

Un montage est l'intersection entre les entrées de `.gitmodules` et les répertoires réellement
présents à la racine du dépôt. Le total des liens git renvoyés par un `git ls-tree` récursif **n'est
pas** un nombre de montages. Ne jamais énoncer un nombre de montages dans un fichier de doctrine :
le mesurer à la demande.
<!-- ADR-REGISTRY:END -->

## Registre de session (zone ledger, hors Validation 5)

Fait date autorise ici uniquement ; la clause 5 de TEACHING-FLEET.md s'arrete a la ligne precedente.

### Identite

- Depot `ebpro/_quarto-utils`, branche `develop`, clone sous `teaching-repos/_quarto-utils` cree par la vague de transfert d'etat du 2026-11-07, en parite avec la distante a sa creation.
- Le present fichier est la PREMIERE version d'`AGENTS.md` de ce depot : il n'existait ni dans le clone ni dans `HEAD` avant ce commit. Le bloc `## Registre ADR` qui le precede est repris octet pour octet du gel de doctrine de la flotte (donneur : `notebook-git`), pour que la meme regle tienne dans tous les depots versionnes du corpus.
- Owner unique (ADR-06). La session owner precedente est declaree FINISHED par l'humain et ce depot est reassigne a la vague de transfert, en transfert d'etat seulement : ni contenu, ni CI, ni epinglement.

### Etat rendu (ancre sur refs durables)

- Tag de release le plus recent sur la distante, mesure par `git ls-remote --tags origin` a la creation du clone : `v1.3.45`, tag annote dont le peel est exactement le tip de `develop`, `fdeff101f58e9c1604e0e67b50f98aac0665423a`, fusion de la PR #56. Aucun ref `refs/tags/v1.3.46` n'existe sur la distante : c'est une mesure du 2026-11-07, pas une decision.
- Ce que porte la ligne `v1.3.45`, enonce en regles et non en numeros : les expressions d'interpolation sont sorties des grands blocs de commande vers des `env:` d'etape ; les unites de suivi de memoire et de surveillance de blocage vivent dans `scripts/render-sidecar.sh`, source en echec bruyant si le fichier manque ; l'affectation dynamique de l'etiquette de machine par input est conservee. La classe d'echec ainsi evitee est un rejet a la preparation du job, sans log et sans annotation.
- Mesure du 2026-11-05 sur le commit `fdeff101` : le plus grand bloc de commande du workflow reutilisable est l'etape de rendu dans `.github/workflows/render-quarto.yml`, a 20 129 caracteres pour une limite de 21 000 imposee par le moteur. Marge utile : 871 caracteres. Cette marge est la contrainte structurelle du depot : toute ligne ajoutee dans ce bloc est un risque pour tous les consommateurs a la fois, avant meme le premier job. La valeur se relit sur le fichier, elle ne se recopie pas, et la methode compte : le chiffre ci-dessus est le corps BRUT du bloc, indentation comprise, plus son saut de ligne final (comptage 20 129) ; un parseur qui dedente les blocs scalaires YAML trouve 16 918 et mesurerait donc une marge fausse ; la convention est le corps du bloc tel quel, indentation comprise, saut de ligne final inclus, sans ligne blanche terminale : la marge de 871 caracteres est stable a deux caracteres pres selon qu'on compte ou non ces dernieres, ce qui ne change rien a la decision.
- Preuve de cette contrainte, consignee au journal de corpus (section `2026-11-06`, dernier point) : une sonde qui ajoutait une ligne de garde DANS ce bloc a termine en zero job, `startup_failure`, log vide, la garde elle-meme devenue inobservable. La correction prescrite est une etape separee.
- Travail NON PUBLIE, preserve hors du depot : le generateur d'index de cours et son etape gardee n'existent qu'en un commit local, `71ac0fbd54396eba87a2c5db61aa208fbbaf43d5`, jamais pousse, jamais taggue. Chaine de preservation verifiee par execution le 2026-11-07 : le bundle complet se verifie, sa seule tete est `71ac0fb`, un fetch de test le materialise et `git cat-file -t` repond `commit`. Le clone de travail qui le portait sous le repertoire systeme temporaire n'est plus un depot exploitable (`.git/HEAD` et `.git/config` absents, arbre de travail reduit a quelques fichiers) : il n'est plus porteur de rien. verification executee : `git ls-remote --tags origin refs/tags/v1.3.46` repond vide, et dans le clone de reference `git merge-base --is-ancestor 71ac0fbd54396eba87a2c5db61aa208fbbaf43d5 HEAD` repond rc=1 (non ancetre). Le lieu nomme de preservation est le fichier bundle `quarto-utils-develop-full.bundle` sous le repertoire `REFRESH` du poste (relire par `git bundle verify` puis `git bundle list-heads` : sa seule tete doit etre `71ac0fb`) ; a l'interieur du clone, la trace observable est la ref locale `refs/test-bundle/develop` creee par ce fetch de test, et elle est ephemere : supprimee, il ne reste que le bundle.
- Deux corrections de durcissement sont DEJA dans ce commit local et prouvees par relecture de son contenu, pas par une claim : import paresseux de la dependance YAML (plus d'import inconditionnel au niveau module) et garde d'existence du manifest au niveau shell dans l'etape nouvelle. Elles ferment la classe de panne qui rougissait systematiquement tout consommateur sans manifest.

### Test de la garde d'execution (2026-11-07, mesures reproductibles sur le poste ; la CI n'a pas ete executee)

- La garde est testee sur place, dans un harnais fidele a la forme reelle du bloc de rendu : `set -e -o pipefail` plus un `trap EXIT` de nettoyage sans `exit`. Quatre cas, script `guard-semantics.sh` dans le repertoire temporaire utilisateur (ephemere, reproductible depuis les lignes ci-dessous).
  - Fichier absent, garde inline, trap sans `exit` : rc=1 **et** annotation `::error::.` emise. La garde n'est donc pas avalee par le trap du bloc actuel : le fait que ce trap ne termine pas par `exit` est ce qui la rend efficace.
  - Fichier present : transparente, rc=0, le rendu continue.
  - Fichier absent, trap termine par `exit 0` : rc=0. La garde ne fait plus echouer l'etape, elle n'emet qu'un `::error::` que personne ne lit : **faux vert**. C'est la classe que le paragraphe « Etat rendu » nommait ; la condition exacte est un trap qui sort par `exit 0`, pas la presence de la garde.
  - Garde en etape separee, fichier absent : rc=1 propre, et **zero caractere** ajoute au bloc liant.
- Cout mesure de la ligne de garde : 110 caracteres. Reportee dans le bloc liant, elle donne 20 239 caracteres pour un plafond de 21 000, soit 761 de marge restante : le franchissement n'est **pas** automatique. Le paragraphe « Etat rendu » attribue le zero job consigne au journal de corpus au depassement du plafond ; cette attribution est en desaccord avec l'arithmetique, et l'evenement lui-meme n'est plus verifiable (la sonde qu'il cite repond 404 cote serveur, cf. la correction du journal). Ce qui tient : la marge est faible, donc la place est chere. Ce qui ne tient plus : une ligne de garde dans ce bloc tue la preparation.
- La voie prescrite reste l'etape separee, mais pour la bonne raison : preservation de la marge du bloc liant, et immunite contre le cas `exit 0` ci-dessus, pas parce que la voie inline serait mortelle par construction.
- Aucune de ces mesures ne provient d'une execution de la CI : elles sont toutes reproductibles sur le poste. Ce que la CI seule peut trancher - le comportement reel du moteur de preparation sur une forme inline - reste **non teste cote serveur**, et exige un go-ahead de poussee (ADR-04).

### Poussee executee (2026-11-07, correction en avant des enonces « local, non pousse »)

- Go-ahead humain nomme « Teaching + _quarto-utils », consomme par cette seule poussee (ADR-04).
  `git push origin develop`, sortie verbatim `35fa783..46231cf  develop -> develop`, sans `--force`,
  sans `-u`, sans `--tags`. Double lecture serveur concordante : `git ls-remote origin refs/heads/develop`
  et `gh api /repos/ebpro/_quarto-utils/git/ref/heads/develop --jq .object.sha` donnent tous deux
  `46231cf752f7a280e57237700e1767cbfed14c2e`. Avance 0, retard 0, arbre propre apres la poussee.
- Ce que les paragraphes « Etat rendu » et « Regles d'ecriture » enoncaient comme local et en attente est
  donc **publie** sur `develop`. Ces lignes ne sont pas reecrites : le present paragraphe les borne par sa
  date. La branche locale `develop-canonical` reste hors distante, relue apres la poussee : la recherche
  `git ls-remote --heads origin develop-canonical` repond vide.
- Consequence attendue, consignee sans etre interpretee. La poussee declare le declenchement `push` sur
  `develop` du wrapper local, donc l'auto-test s'execute avec `utils-ref: github.sha` : c'est bien le
  contenu du commit engage qui tourne, et `deploy-static: true` redéploie le site d'auto-test de la
  bibliotheque. Run observe a l'ecriture de cette ligne : `42388650033`, nom `CI Render`, `event: push`,
  `head_sha` egal a la tip poussee, `status: in_progress`, `conclusion: null`. Le run precedent sur cette
  branche, `42364891251`, est `completed/success` : contexte, pas prediction. Verdict a lire au niveau
  job, jamais au niveau run.
- Relues a l'ecriture de cette ligne, deux choses n'ont **pas** bouge : le tag de release le plus recent
  sur la distante est toujours `v1.3.45` et `refs/tags/v1.3.46` repond vide ; aucun epinglement de flotte
  n'a ete modifie (gel ADR-05 en vigueur).
- Regle operationnelle pour la prochaine main : tant que `42388650033` n'est pas `completed`, aucune
  nouvelle poussee sur `develop` (cette correction de ledger en est une, donc elle attend la fin du run
  et un go-ahead nomme).

### Missions ouvertes

- Fin de vie du travail d'index de cours, HORS perimetre de cette vague : decider puis executer l'engagement de `71ac0fb` sur `develop`, son eventuel tag, son adoption par un canary consommateur, dans cet ordre et avec temoin de rendu vert lu au niveau job avant tout tag.
- Ce qui reste porte par ce commit, non verifie par cette vague, enumere par le journal : gate de drift `--check` engage dans la CI (le script l'offre, aucun appel ne le lance), P2 du generateur (appel redondant, evaluation d'un identifiant dans une fonction d'echec, commentaire perime), disposition de l'action `.github/actions/lecture-index/action.yml` que rien n'appelle, disposition de `scripts/__pycache__/`.
- Le registre ADR repris du gel de doctrine s'arrete a ADR-14 et enonce l'ADR-13 dans sa redaction anterieure : les regles ADR-16 et ADR-17 qui gouvernent le present fichier ne sont pas definies ici, elles le sont dans la section `2026-11-07 (late-16)` du journal de corpus. Cette zone ledger en est l'application ; une lecture de la regle complete se fait la, pas dans ce bloc fige.
- Hygiene mesuree le 2026-11-07 dans ce clone : `git check-ignore` repond hors regle (rc=1) pour `scripts/__pycache__` et `.github/actions/lecture-index/action.yml`, aucun de ces deux chemins n'existant dans ce clone, et `.gitignore` compte 12 lignes. Le defaut cite par le journal (aucune regle ignorant la sortie d'execution de l'outillage Python ni la zone `.github/actions/`) a ete mesure sur l'ancien clone de travail, pas sur celui-ci. La regle operative vaut dans tous les cas : jamais d'add global dans ce depot, uniquement des chemins explicites.
- Amendement a rendre a la Validation 5 de `TEACHING-FLEET.md` pour exclure la zone ledger definie par ADR-17 : sans lui, tout depot conforme rougit sa propre validation.
- Fait de gouvernance mesure le 2026-11-07 : `teaching-repos/TEACHING-FLEET.md` n'est versionne dans AUCUN depot du decoupage. La racine `teaching-repos/` n'est pas un depot git, et la recherche par `ls-files` repond vide dans les seize clones. Le seul fichier d'autorite flotte n'a donc ni historique, ni diff, ni revue : son amendement doit passer par une copie consignee, et sa mise en version est une decision du registre.
- Cette vague ne re-declenche aucune CI, ne bump aucun epinglement, ne cree aucun tag.

### Decisions humaines en attente

- Creer ou non une version `v1.3.46` et lancer une vague d'epinglage de flotte : decision explicite, individuelle, et hors de cette vague (gel ADR-05 en vigueur jusqu'a ordre contraire).
- Sortie du clone detruit sous repertoire temporaire : reparer, abandonner, ou considerer la preservation close par le bundle. Rien n'est repare ici.
- Repertoire d'essai de fumee cite par le journal (sous `li-smoke` dans le repertoire temporaire utilisateur) : la mesure du 2026-11-07 constate qu'il n'existe plus. Ce n'est plus un reste ; le journal doit le considerer clos, pas le recreer.
- Poussee du present commit : go-ahead humain individuel (ADR-04).

### Non negociables propres au depot

- Jamais tagguer une version sans temoin consommateur. L'ordre est : engagement, canary vert avec publication executee, puis tag, puis vague d'epinglage couplee (`uses:` et `utils-ref:` dans un meme commit, verification de la ligne de garde de publication, directive seo desactivee pour les consommateurs de profil slides), un canary a la fois.
- Ne pas confondre une panne de preparation (zero job) avec un rouge de contenu : la premiere ne produit aucun log et signe presque toujours un contrat d'input ou une longueur d'expression.
- Toute poussee : go-ahead humain individuel (ADR-04), portes fraiches avant (HEAD, `ls-remote`, avance/retard, ancetre), double lecture serveur apres, jamais `--force`, `-u`, `--tags`. Le champ de lecture d'une ref est `object.sha`, et une projection vide n'est pas une ref absente.
- Les lecons des cours ne se corrigent pas ici : ce depot ne contient que la brique partagee.

### Pointeurs

- `teaching-repos/TEACHING-FLEET.md` : regles de flotte et faits techniques stables, seule autorite.
- `Teaching/AGENTS.md` : journal d'audit, etat transverse date, preuves de bundle et de sonde, registres de decisions.
- Depuis ADR-16, le lieu durable du contexte de session de ce depot est le present fichier.

## Decision v1.3.46 (2026-11-07, refus)

- **Refus**: `v1.3.46` ne sera pas pose par cette ligne de travail. Deux de nos
  sessions ont deja consomme un cycle d'etiquette pour gagner un delta reellement
  consomme. Ici le delta est vide. La chaine valide est: `develop` vert -> canary
  consommateur vert -> etiquette. Nous n'avons pas le deuxieme maillon.
- **Mesures qui fondent le refus** (collees depuis les sorties de commande):
  - tip de `develop` = `2f78764` et son auto-test `42389338756` = 4 jobs
    `completed/success`, donc le contenu du tag `v1.3.45` vit deja vert sur `develop`.
  - `refs/tags/v1.3.46` est absent (`git ls-remote origin refs/tags/v1.3.46` sort
    vide, rc 0). Maximum des etiquetes de release: `v1.3.45`.
  - Le script `scripts/generate_lecture_index.py` est **present a la tip**
    (`git cat-file -e HEAD:scripts/generate_lecture_index.py`, rc 0). Le `71ac0fb`
    que le journal `Teaching/AGENTS.md` (2026-11-05, late) dit non ancetre de
    `develop` est un **objet pendant detruit** (`git cat-file -t 71ac0fb` rc 128),
    preserve par le bundle `refs/test-bundle/develop`. C'est ce desaccord de
    versionnement, pas l'etiquette, qui bloque l'adoption.
  - Le bloc `run:` liant de `render-quarto.yml` mesure **20 129** caracteres (marge
    **871** sur le plafond de 21 000).
- **Ouvert a un owner**: consommer l'index de cours par SHA de `develop`, ou poser une
  etiquette. Cette section consigne une decision, pas un etat. La section
  `Decision d'etiquette (2026-11-06, reportee)` reste la decision anterieure.
- **Correction de provenance**: la mention de cette section dans le journal
  `Teaching/AGENTS.md` (2026-11-07, late-34) citait un commit `18c1764` qui n'a
  jamais existe et un etat non ecrit. Le present commit en est la premiere
  verite; la relecture serveur est la seule preuve d'une poussee.

### Session 2026-11-10 - un fait de ce depot consomme silencieusement par les depots de contenu

- Constat lu dans ce depot, pas inferre d'un comportement de consommateur : le fichier
  `_quarto.yml` porte la cle `execute:` avec `echo: false`, `output: false`, `error: false`,
  `warning: true`, `cache: true` (mesure identique a la tip de developpement et a l'etiquette
  consomme par la flotte). Une cellule qui s'execute ne publie donc ni son code ni sa sortie sans
  opt-in de cellule (`//| echo: true` ou `//| output: true`), et le rendu reste vert : la perte
  est silencieuse.
- Corollaire pour un consommateur : une page tenue en `execute.enabled: false` publie son code
  comme du texte brut. Retirer cette cle, ou activer l'execution, change ce qui est PUBLIE et pas
  seulement ce qui s'execute. Cote consommateur, la preuve est `notebook-java-bases`, lecon 04
  (commit `3259c20` de son `develop`) : apres reactiveation, la page ne contenait plus que la
  cellule qui portait l'opt-in.
- Ce que cette entree ne fait pas : elle n'impose aucune regle aux depots de contenu, et n'ecrit
  rien dans la documentation de ce depot. La diffusion de la clause vers les `AGENTS.md` de
  consommateurs est une decision de chaque proprietaire de depot; la valeur de reference est ce
  fichier-ci, lieu ou la contrainte opere.
- Derive mesuree ce jour sur le wrapper d'auto-test de ce depot : `uses:` et `utils-ref:` y sont
  en chemin et revision locaux (attendu pour un auto-test), mais `quarto-image` y porte une valeur
  autre que celle que la flotte consomme. Aucun effet sur les consommateurs, chacun portant sa
  propre cle d'image; consequence reellement mesuree : l'auto-test ne rend pas sur l'image de la
  flotte, donc ses verdicts ne prouvent pas le comportement de cette image. Les valeurs courantes
  se lisent dans `TEACHING-FLEET.md` et sur la distante, pas dans ce fichier.
- Ce qui reste ouvert ici, sans acte de cette passe : la decision d'etiquette de release
  (`tags` et `delete` poses par une session separee, par depot), l'entree de la clause
  `echo`/`output` dans un document de ce depot, et la remise a niveau de l'image d'auto-test.

## Fractionnement TCH-10 (segment p2a)

Extrait : segment p2a du journal AGENTS.md (fractionnement C(ii), decision humaine du 2026-12-21). Le journal ne conserve qu une ancre pointant vers cette section, plus le poids.
Plage source : commit 2a93492, lignes 563 a 568, 2854 octets de contenu. Poids re-derivable : `git show 2a93492:AGENTS.md | sed -n '563,568p' | wc -c`.
Contenu repris : ci-dessous, octet a octet depuis le journal.

### 2026-10-20 — _quarto-utils PR #44: visual-check staging transports (audit → fixes → canary GREEN, unmerged)
- **PR #44** `feat(visual-check): staging/auto site-source transports + staging-retention: defer` (branch `feature/visual-check-staging-source`, owner session). Independent audit verdict CHANGES-REQUESTED → P1/P2 fixes @ `522531b` (snippet deploy-static gates; scoped-secrets guidance; race-vs-poison error split; auto-coverage wording). P2-3b (v0.1.4 default tool-ref, stale quarto-image default) NOT applied — pre-existing defaults outside the PR's diff surface (separate-PR recommendation, noted in a PR comment).
- **Canary method** = self-pinned branch `verify/44-selfpin` (uses-pinned PR checks are false-positive — fleet trap precedent #41/#42). Trio 1 (`39450936515`/`39450955930`/`39450984899`) KILLED by the real blocker: `render-quarto.yml` exported staging-* outputs only at JOB level; `workflow_call` reusables need top-level `on.workflow_call.outputs` → external callers saw `staging-dir malformed: ''`. New fleet trap class documented.
- **Two more fixes on the branch:** `6cacf52` declares `TEACHING_DEPLOY_SSH_KEY` under `on.workflow_call.secrets` (required:false) — without it the taught scoped-secrets mapping is itself a startup cliff; `a7df13f` adds the `on.workflow_call.outputs` re-export (the bare `outputs: name: ${{expr}}` form is Actions-INVALID — needs `{description?, value}` maps; first attempt `7f2df2f` died startup_failure 0-jobs) + fixes stale "requires secrets: inherit" strings.
- **Trio 2 TERMINAL verdict (confidence 95, verbatim logs):** Run A `39453668588` — non-empty `teaching-staging/_quarto-utils/39453668588-1` reached external visual-check, `✅ staged site pulled and digest-attested` inside the job, `DEFER … (staging-retention=defer)` proven; job red ONLY at report-upload = org artifact quota (infra, separate session). Run B poison `39453670256` @ `dc42186` — `::error::digest mismatch — suspicion d'empoisonnement staging ; aucun fallback par conception`, exit 1, artifact-download + auto-fallback steps provably SKIPPED. Run C PR-event `39453678156` — loud `PR events have no staging push … skip this job via if: github.event_name == 'push'` at Resolve site source. Feature self-tests at `a7df13f` (`39453583693` push + `39453595630` PR) both GREEN — artifact-mode self path unbroken.
- **Status at write time:** PR #44 head `a7df13f` MERGE-READY per canary (unmerged — user gate); the fix is OPT-IN (broken visual-check × staging wrappers stay red until each wrapper adds `site-source: staging/auto` + `staging-retention: defer`); throwaway draft PR #46 + branches `verify/44-selfpin` @ `36680ad`, `verify/44-selfpin-poison` @ `dc42186` await user-approved cleanup; A's check flagged 9 site violations on the utils self-test site (advisory, untriaged).

## Fractionnement TCH-10 (segment p2b)

Extrait : segment p2b du journal AGENTS.md (fractionnement C(ii), decision humaine du 2026-12-21). Le journal ne conserve qu une ancre pointant vers cette section, plus le poids.
Plage source : commit 2a93492, lignes 914 a 921, 9233 octets de contenu. Poids re-derivable : `git show 2a93492:AGENTS.md | sed -n '914,921p' | wc -c`.
Contenu repris : ci-dessous, octet a octet depuis le journal.

### 2026-11-05 — _quarto-utils lecture-index: reported commit+tag `v1.3.46` NOT-PUSHED / NON-EXISTENT (server-verified) + uncommitted WIP in the shared clone + NEW per-push gate
- **The reported wave does not exist on the server.** A prior agent reported commit `5964a85b3e82f570e1d7a3ff1a3586111a8c3d0d` pushed to `ebpro/_quarto-utils` `develop` + annotated tag `v1.3.46` + self-test run `41886872316` (conclusion=failure). Independent read-only verification (2026-11-05: `git ls-remote` + 3 `gh api` GETs + local git reads on `/tmp/quarto-utils-shared-index`, clone untouched) **falsifies every one of those claims**: `develop` on the remote == `fdeff101f58e9c1604e0e67b50f98aac0665423a` (unchanged pre-wave tip, == the `v1.3.45` peel — tag object `9e1eceec…`, ls-remote-verified) and NO `v1.3.46` ref exists on any remote tag (max is `v1.3.45`); `gh api …/git/ref/tags/v1.3.46` → **HTTP 404**; `gh api …/commits/5964a85b…` → **HTTP 422 "No commit found"**; `gh api …/actions/runs/41886872316` → **HTTP 404** (the run never existed — no log forensics were possible, nothing to fetch, so NO cause claim is made or withheld). Locally the object `5964a85b…` is absent (`git cat-file -t` fails; NOTE/TRAP: `git rev-parse --verify <full-40-hex>` exits 0 on FORMAT alone without checking existence — never cite it as existence evidence), `git tag -l` stops at `v1.3.45`, and the clone's reflog shows HEAD never moved since clone. **Verdict (confirmed; the server is authoritative): the commit, push and tag were never executed** — the prior report is a FALSE COMPLETION CLAIM. A pushed-then-reverted scenario cannot be refuted from refs alone but contradicts every local artifact (no commit object referenced by any ref, untouched reflog, work still sitting uncommitted).
- **What actually exists**: an **UNCOMMITTED** lecture-index WIP in the `/tmp/quarto-utils-shared-index` working tree (base `fdeff101`): modified `.github/workflows/render-quarto.yml` (+18 lines: inputs `generate-lecture-index` L128-132 default `true`, `lecture-index-manifest` L133-137 default `lecture-index.yml`, step "Generate lecture index (if manifest present)" L221-227) + untracked `scripts/generate_lecture_index.py` (319 L), `gallery-section.ejs` (29 L), `lecture-index.js` (89 L), `lecture-index.css` (103 L), `.github/actions/lecture-index/action.yml` (43 L, referenced by NOTHING), `scripts/__pycache__/generate_lecture_index.cpython-315.pyc` (local-execution trace, CPython 3.15). No `.gitignore` change in the worktree diff (the contract's "6th path" not observed). **Nothing is committed to any ref:** the earlier attempt's local chain `b4f9720 → 4697a14 → 0e55f2a` survives only as **dangling unreferenced objects** in `/tmp/quarto-utils-shared-index` (no branch or tag points at them — `develop` there is still `fdeff101`; objects verified present via `git cat-file -s`), never pushed; the work itself sits uncommitted in that working tree. The fleet is untouched and trivially INERT: consumers still pin `uses@v1.3.45` + `utils-ref: v1.3.45` + image `ghcr.io/ebpro/solen:quarto-full-v1.3.42` (33× `v1.3.45` + 4× parked `v1.3.41` per the 2026-11-02 recheck).
- **The claimed "hardening" is absent from the working tree too** (both points verbatim-checked): (i) `generate_lecture_index.py` L18-22 still carries the **unconditional module-level** `try: import yaml / except ImportError: raise SystemExit(...)` — there is NO lazy `_yaml()` accessor; the `yaml.` touchpoints remain L72/L75 (`load_manifest`) and L209 (`yaml_scalar`, called at L253/L299), and the no-manifest `return 0` early exit at L294-296 runs only AFTER that import. (ii) The workflow step L226-227 runs `set -euo pipefail; python3 _quarto-utils/scripts/generate_lecture_index.py --manifest "$LECTURE_INDEX_MANIFEST"` with **no shell-level `[ ! -f "$LECTURE_INDEX_MANIFEST" ] … exit 0` guard** — only `if: inputs.generate-lecture-index == true`. **Consequence: the P0 that motivated the claimed hardening is LIVE in this WIP** — on a runner host without PyYAML the module import fails before the no-manifest early exit, so committing + tagging + consuming the WIP as-is would deterministically redden every manifest-less `ci-render` consumer (the inputs are wrapper-defaulted, so NO wrapper edit would even be required for the step to run). **Do not commit, tag, or push this WIP until the lazy import + shell guard are actually implemented and re-verified.** (Different failure axis, same honesty discipline as the lab `41869741736` `safeMoveSync` lesson-00 suspicion in the 2026-11-04 (evening) section.) **[CORRECTED 2026-11-05 (late): true for the WIP snapshot; the hardening was subsequently IMPLEMENTED and verified inside commit `71ac0fb` — lazy `_yaml()` (script L20, `import yaml` L22 indented, call sites L74/L213) and the shell guard `[ ! -f "$LECTURE_INDEX_MANIFEST" ] ... exit 0` in the new guarded step, both quoted verbatim in that section; the manifest-less PyYAML P0 described here is CLOSED at commit level. Do not read this bullet as current state.**
- **PyYAML evidence state (context, honestly scoped)**: ARC `org`-pool host availability of `import yaml` remains **unproven**; a prior read-only investigation reported ~88 % confidence NOT AVAILABLE (incl. `ebpro/quarkus-ci-runner` `Dockerfile` on `main` having zero python/pip/venv layers while `/usr/bin/python3` 3.12 exists from the base image) — **reported, NOT re-verified by this session**. The planned lazy-import + shell-guard hardening makes the question irrelevant for manifest-less consumers and deliberately does NOT close it by inference about the image (fleet doctrine: never tag on unvalidated inferences). The manifest-present path (future PO43) still needs PyYAML on the runner host; recorded fallbacks: `pip install --user pyyaml` inside the manifest branch, or run the generator inside the solen container.
- **Governance event + NEW STANDING RULE**: the human established (2026-11-05) that pushes to `_quarto-utils` are NOT permitted in this workflow. The previously reported "commit+push+tag under a yes-to-all reading" — the supposed violation — is, per the evidence above, **not factual: no push ever occurred** and no remediation (tag deletion, revert, force-push) is needed or was performed (un-publishing a nonexistent tag is a no-op; all such mutation paths remain forbidden here). The near-miss still establishes the rule, effective today: **from 2026-11-05 every push to any remote — `_quarto-utils`, any lecture repo, and the Teaching repo itself — requires an explicit per-push human go-ahead.** Local commits remain permitted where approved. Tag creation/push, force-push, and branch deletion additionally follow the existing one-action-at-a-time confirmation rule in this file. Blanket/forward approvals do not authorize pushes. **Companion rule (new failure class found today): an agent's claim that a commit/push/tag happened is a HYPOTHESIS until independently verified server-side (`git ls-remote` + `gh api` ref/commit reads) before it is journalled, before follow-ons build on it, and especially before governance consequences are recorded against it.**
- **Unverified prior-gate claims (recorded as claims, not facts)**: the wave's reported pre-push gates (drift check, tag arithmetic, `py_compile`, expression-length 16,919 vs the 21,000 cap) could not be verified by this session — no commit exists to inspect; `git show --stat`/`git verify-commit` on `5964a85b…` are impossible (object absent), so the GPG-signing question is MOOT (the fleet convention of signed commits, e.g. `7c0e1ee`, stands for any future real commit).
- **Blocked / open (nothing was executed today)**: the lecture-index wave is ON HOLD at implementation stage — (1) implement the lazy `_yaml()` + the shell existence guard; (2) re-verify locally (`--check` wiring to fail CI on committed-vs-generated drift is NOT yet wired; the nav-anchor fix is render-verified locally only per the prior report); (3) fix generator P2s (redundant `inline_script(utils_root)`, `section_id(section, 0)` inside the `fail()` call) + the stale "hidden fallback" comment; (4) only then, with explicit per-push go-ahead: commit → push → tag → PO43 canary adoption + the `12-notebook-containers-intro` gitlink bump `d0649973…` → `25c9ccbd…` (further gated by the standing no-push-while-another-session-run-is-active rule on PO43 — its `41862907377` verdict is journalled in the 2026-11-04 (evening) section as RED/transient-supported). Generated `index.qmd` + `course-order.yml` are intended TRACKED/committed in lecture repos, not gitignored. Deliberate exclusions kept: `.github/actions/lecture-index/action.yml` (dead — the render job calls the script directly), `scripts/__pycache__/` — **untracked but NOT gitignored** (see the not-ignored finding under `### 2026-11-05 (late)`). Scratch cleanup pending user approval: `/Users/bruno/tmp/li-smoke-52478`. [SUPERSEDED 2026-11-05 (late): item (1) is DONE — the lazy `_yaml()` + the shell existence guard are implemented and sit in local commit `71ac0fb` (unpushed/untagged); item (3)'s generator P2s stay OPEN; commit → push → tag still NOT executed — no push authorization.]

## Fractionnement TCH-10 (segment p2c)

Extrait : segment p2c du journal AGENTS.md (fractionnement C(ii), decision humaine du 2026-12-21). Le journal ne conserve qu une ancre pointant vers cette section, plus le poids.
Plage source : commit 2a93492, lignes 1654 a 1708, 5139 octets de contenu. Poids re-derivable : `git show 2a93492:AGENTS.md | sed -n '1654,1708p' | wc -c`.
Contenu repris : ci-dessous, octet a octet depuis le journal.

### 2026-11-07 (late-24) — `_quarto-utils` ferme a la parite, avec temoin de rendu et preuve de fraicheur · deux leçons d'outil mesurées

- **Poussee #2 sur `_quarto-utils` `develop`** : go-ahead humain nomme « fini _quarto-utils » (une cible
  nommee, une poussee ; ADR-04). Portes fraiches avant (`HEAD` `2f78764af3453e2423dbdb4f2dfb3eb340626078`,
  serveur `46231cf752f7a280e57237700e1767cbfed14c2e`, avance 1, retard 0, `merge-base --is-ancestor` rc 0,
  porcelain vide, un seul chemin `AGENTS.md`, `verify-commit` Good), sortie verbatim
  `46231cf..2f78764  develop -> develop`, puis double lecture concordante (`ls-remote` et `gh api`) sur
  `2f78764…`, avance 0 / retard 0. **Le depot est desormais a parite avec sa distante** ; ses deux commits
  de ledger de la journee sont publies.
- **Temoin de rendu, lu au NIVEAU JOB** (jamais au niveau run). Poussee 1 : run `42388650033`,
  `event: push`, `head_sha` egal a la tip poussee, quatre jobs `completed/success` — `render`,
  `deploy-static` (15:59:32Z -> 15:59:44Z, **execute**, non saute), `publish-console-log`,
  `trigger-catalog`. Poussee 2 : run `42389338756`, meme forme, quatre jobs `completed/success`.
  La consequence annoncee aux go-aheads (auto-test + redeploiement du **site d'auto-test de la
  bibliotheque**) est donc observee deux fois, pas predite.
- **Preuve de fraicheur du site** (doctrine : un `200` ne prouve pas la fraicheur ; on relit corps et
  `Last-Modified`). Apres la poussee 1 : `…/teaching-material/_quarto-utils/develop/snippets/bash.html`,
  `HTTP/2 200`, 38 648 octets, `<meta name="generator" content="quarto-1.10.18">`,
  `last-modified: Sat, 07 Nov 2026 15:58:26 GMT` — valeur comprise dans la fenetre de rendu du run
  (demarre 15:55:01Z), donc posterieure a toute publication anterieure. Apres la poussee 2 : meme URL,
  `last-modified: Sat, 07 Nov 2026 16:07:10 GMT`, taille inchangee 38 648 octets, conforme a un
  redeploiement dont le seul contenu nouveau est documentaire. La racine `develop/index.html` est une page
  de redirection de 243 octets vers `snippets/bash.html` (forme attendue du site d'auto-test, pas une
  erreur).
- **Lecon d'outil 1 (fausse porte de mon fait)** : `--connect-timeout` et `--max-time` ne sont PAS des
  options de `gh api` (elles appartiennent a `curl`). Une boucle de sondage qui les porte echoue
  cote client **avant requete** : zero appel, zero effet, et pourtant le temps s'ecoule — la passe en a
  consomme ~6 minutes a mesurer un echec. Sur macOS il n'y a pas de `timeout` : la borne utile d'un
  sondage est le plafond de l'appel d'outil, et la commande doit rester `gh api <endpoint>` nue.
- **Lecon d'outil 2 (porte de pool non fiable, a corriger partout ou elle est utilisee)** : la lecture
  `actions/runs?status=queued&status=in_progress` repond `0` alors qu'un run vient d'etre lu `in_progress`
  par identifiant dans la minute precedente. L'index de la liste est en retard sur l'enregistrement du
  run. Consequence operative : la garde « pas de poussee pendant un run actif » ne doit PAS se lire par
  filtre `status=`, mais par `actions/runs?per_page=N` suivi d'un `jq` sur `.status` des derniers runs,
  ou par la lecture directe de l'identifiant du run que je viens de declencher. Les mesures de cette
  passe (deux formes de filtre a `0`, lecture brute `per_page=5` concordante avec `completed/success`)
  etablissent le defaut, pas une hypothese.
- **Ce que cette passe ne fait pas** : aucun tag (`refs/tags/v1.3.46` toujours vide, max des tags de
  release `v1.3.45`, relus ce jour), aucun epinglement de flotte modifie (gel ADR-05), aucune image
  construite, aucune lecon de cours touchee. La question `v1.3.46` reste une decision du registre, avec
  sa chaine : engagement, canary consommateur vert lu au niveau job, puis tag, puis vague couplee.
- **Arret deliberate des appends de ledger par poussee** : consigner chaque poussee par un nouveau commit
  dans le depot pousse ferait grossir la charge a chaque publication et exigerait un go-ahead de plus a
  chaque fois — boucle sans fin. La preuve durable de la poussee #2 est ici (journal du corpus) plus la
  relecture serveur ; le ledger de `_quarto-utils` en reste a la borne datee de `2f78764`, qui dit deja
  que ses enonces « local, non pousse » sont bornes par leur date.
- **File restante, inchangee** : `Teaching` en avance de 2 (late-23 `308dff5` + le present commit,
  aucune CI sur le depot) · les huit depots de contenu a avance 3 chacun (rendu ARC ; republie le site du
  cours si vert ; rouges preexistants sur `PO43` et `notebook-containers-intro`) · `teaching-catalog`
  a avance 3 (repose le catalogue en ligne) · `homepage` a avance 3 (repose le site en ligne) ·
  `jupyter-base` a avance 6 (**bloque** : le go-ahead doit nommer la publication de l'image de rendu de
  la flotte sur GHCR, le mirroring Harbor et l'aval `ci-build.yml`).
- **Confiance : 97.** Poussées, lectures de refs, verdicts de jobs et sondes HTTP sont des sorties
  collees de cette passe. N est pas clos par execution : la decision `v1.3.46`, et les poussées des
  cibles hors du nom « _quarto-utils ».

## Fractionnement TCH-10 (segment p2d)

Extrait : segment p2d du journal AGENTS.md (fractionnement C(ii), decision humaine du 2026-12-21). Le journal ne conserve qu une ancre pointant vers cette section, plus le poids.
Plage source : commit 2a93492, lignes 4694 a 4727, 16133 octets de contenu. Poids re-derivable : `git show 2a93492:AGENTS.md | sed -n '4694,4727p' | wc -c`.
Contenu repris : ci-dessous, octet a octet depuis le journal.

### 2026-11-14 (late-81) - Fix galerie publie sur develop de _quarto-utils (0d579c7, aucun tag) · porte anti-copies dans la bibliotheque · quatre findings de flotte · trou de doctrine : la pre-volade n'a jamais tourne sur un consommateur

- Perimetre : cette entree journalise le cycle « la grille devient le defaut de la flotte, le champ de recherche par section est retire ». Les valeurs ci-dessous sont des mesures COLLEES de cette passe d ecriture (git en formes nues, sha256 par python3 hashlib sur les octets des blobs engages, HTTP par python3 urllib) ; ce qui vient d une autre passe du cycle est explicitement etiquette HERITE. Convention d empreinte, unique pour toute la section : sha256 des octets bruts du fichier (blob engage par `git show HEAD:<chemin>`), LF final inclus.

- RULINGS HUMAINS DU CYCLE, verbatim (consignes parce qu ils font foi) : « je souhaite que la grille devienne le defaut de la flotte, de plus il y a un champ rechercher dans chaque section c'est inutile elle sont tres courtes enleve le. » Puis trois reponses de formulaire : le champ de recherche est retire du gabarit et rendu GLOBAL ; la chaine est pousser, canary, tag `v1.3.46`, vague de bumps ; PO43 est traite avec la vague d adoption ; le commit se fait par cle deverrouillee (agent engage) ; les commits de bump sont BUMP SEUL, l adoption de grille dans un cycle separe.

- LE CORRECTIF, engage et publie (mesure de cette passe) : commit `0d579c77b764d6e7eabcdeb3bc3997aeec7087db`, parent exact `e15fada2e8bc4035aa87686744a5bfaff558c501`, `%G?` = `G`, sujet `fix(gallery): one page-level search zone, declared dates, no category emission`, numstat par chemin : `29 0 .github/workflows/gallery-copies.yml` · `76 19 _quarto-notes-en.yml` · `76 19 _quarto-notes.yml` · `76 19 gallery-search.js` · `4 4 gallery.ejs` · `0 2 index-listing.yml` · `83 0 scripts/check-gallery-copies.py`. Sept chemins, tous hors `.github/workflows/ci-render.yml` et hors `render-quarto.yml`.
  - Empreintes des sept blobs engages (sha256, convention ci-dessus) : `09ba45060f7084fad9a86a055d1b3f4a57ea768f711f83aadbccf6098c88b455` 1 121 o `.github/workflows/gallery-copies.yml` ; `15bce62b0fb06608135be67847e7f76b2fe2764b5f9b057f0f4f6034d0af6b43` 6 704 o `_quarto-notes-en.yml` ; `2d81553a22c189559c15b0ed32b436f94fca1f223dbb999d5d6c1ed0aa0adb46` 7 362 o `_quarto-notes.yml` ; `d80ee94ff4a52024737181182fbf0376ce3689782ad81775c93cbcdc1586b6d7` 3 298 o `gallery-search.js` ; `ad140e7fdad4e1027205807441e936f8840a13501850730788523a5e3b2f2290` 2 005 o `gallery.ejs` ; `eb692ae8f810800b51844a5a49f04af6b7cda068a9d36e4fd9a8dacd89a14f3c` 757 o `index-listing.yml` ; `e4e9b1a9f057c2436a7880f6267c6ba73e66fffaa4719b40cad4cf673a7d003b` 2 962 o `scripts/check-gallery-copies.py`.
  - Preuves de contenu relues aux octets du blob (cette passe) : `gallery.ejs` porte le discriminant verbatim `Math.floor(Number(item.sortableValues.date)/1000) !== Math.floor(Number(item.sortableValues["file-modified"])/1000)` a exactement **1** occurrence (ligne 13), le bloc `g-card__meta` est **conditionne** a ce discriminant (ligne 14, seul exemplaire du fichier), et le gabarit n emet **aucun** `id=` (0 occurrence de `id=`) ni **aucun** `data-categories` (0) ; la limite est ecrite dans le gabarit lui-meme (ligne 12 : une date declaree tombant a la meme seconde que le mtime est tuee). `index-listing.yml` : le mot `categories` ne survit que dans le bloc `feed` COMMENTE (0 entree active de `categories:` dans le preset ; le retrait mesure au numstat est bien `0 2`). `gallery-search.js` : zone unique injectee par `main.insertBefore(header, anchor)` avec repli `main.insertBefore(header, main.firstChild)` (lignes 58/60, ancre = premier `div.quarto-listing` de la page, lignes 42/43), classes identiques a celles que le gabarit n emet plus (`gallery-header` / `gallery-search` / `gallery-count`, lignes 47/50/54, donc la CSS partagee `gallery-custom.css` habille la zone sans y toucher), filtre sur `data-title` et `data-desc` applique a TOUTES les cartes `.quarto-listing .g-card` de la page (ligne 40), localisation du compteur par `document.documentElement.lang` avec repli `fr` (lignes 29/30, textes `Rechercher...` / `Search...`). Le fichier reste injecte par `include-in-header:` dans les profils notes (4 occurrences de la cle dans `_quarto-notes.yml`) : les trois copies du script inliné subsistent (fr, en, notes-en), d ou la porte.
  - `ci-render.yml` est **hors charge** et revenu au blob de HEAD : verifie indirectement par son ABSENCE du numstat, et directement a l objet engage : 3 417 o / 70 lignes, egal au blob du parent (`equal-parent True`, mesure de cette passe). `render-quarto.yml` egalement `EQUAL-parent` (140 983 o), `_quarto.yml` `EQUAL-parent` (803 o), `_quarto-slides.yml` `EQUAL-parent` (1 876 o) : aucun changement d epinglage ni de pipeline dans ce commit. Le choix d un fichier de porte PROPRE (`gallery-copies.yml` + `check-gallery-copies.py`) plutot qu un job dans `ci-render.yml` est motive par la nature du fichier : `ci-render.yml` est le template que copient les consommateurs, un job qui y appelle un script absent d ailleurs rendrait rouge la copie suivante (raison enoncee par les passes du cycle ; le fait structurel, lui, est mesure ci-dessus : `ci-render.yml` n est pas dans la charge).

- POUSSÉE recue et relue (mesure de cette passe, double canal) : distante `refs/heads/develop` de `_quarto-utils` = `0d579c77b764d6e7eabcdeb3bc3997aeec7087db`, exactement la tip engagee ; `ls-remote --tags origin` ne rend **aucun** `v1.3.46` (grep litteral : 0, rc 1 ; controle positif dans le meme vehicule : 126 lignes de tags rendues, max des releases `v1.3.45` deja consigne en late-51) ; `ls-remote --heads origin` rend **53** tetes. Le clone de la voie nominale du poste (`teaching-repos/_quarto-utils`) est intact : `status --porcelain=v1` VIDE, HEAD `2d268a5e119b4c8e42af550eff875e1145e7001f` sur `develop` (le travail local non pousse d une autre session, late-79, est toujours la, juge hors perimetre). **Aucun bump de consommateur** n a ete lance par ce cycle (gel ADR-05 : il ne leve que par le tag, qui n existe pas).

- VERDICTS DE CI DE CETTE POUSSEE : **NON LUS depuis cette passe** - `gh api` est refuse au snapshot (`Permission denied: shell`, message verbatim colle, deux tentatives). Ils restent a rendre **au niveau job** par une classe qui possede `gh` (late-54) : les runs de `head_sha` `0d579c77…`, leurs fenetres, l execution reelle de `deploy-static`, et surtout la conclusion du job `Gallery script copies`, qui est la reponse PAR UN RUN (et non par analogie) a la question « `python3` est-il present sur le pool `[self-hosted, linux, ebpro-org, x64]` ». Cet item est OUVERT, il n est pas asserte.

- CONSEQUENCE ANNONCEE, materiellement observee (mesure HTTP de cette passe, python3 urllib) : le site d auto-test de la bibliotheque est re-depose - page `…/teaching-material/_quarto-utils/develop/snippets/bash.html` `HTTP 200`, `Last-Modified: Sat, 14 Nov 2026 09:46:06 GMT`, 40 409 o, sha256 `15f948cde7e1b55e1ec1ea2f4cf7bac2fe83992a786ec8a3187c4bb9aa302b15`, une signature `quarto-1.10.18`, zero repli d hote ; controle positif appareille : `index.html` du meme site repond 200 / 243 o. L en-tete est posterieur a la poussee (la veille), donc coherent avec le run attendu ; doctrine tenue : un `200` ne prouve pas la fraicheur, et `Last-Modified` est l heure du rendu sous rsync `-a` (late-33/late-75/late-79) - la preuve de FRAICHEUR DU FIX elle-meme reste le verdict de job ci-dessus, pas cette sonde.

- LES QUATRE FINDINGS DE FLOTTE (les deux premiers sont HERITES des passes d instrument du cycle, les mesures de fichiers sont recollees ici quand la passe d ecriture pouvait les faire) :
  1. **Aucun levier de defaut de flotte n existe** (HERITE, passes d instrument) : `listing:` au niveau PROJET et `listing:` sous `format: html:` ne propagent PAS la grille aux sections declarees en sequence ; ils PREFIXENT la sequence par un listing fantome anonyme (`id="listing-listing-1"`, en grille, cartes = contenu auto du projet), donc doublon de contenu sur les six assemblages. Temoins negatif (aucune ligne, liste native) et positif (forme par entree, grille) conformes. Consequence chiffree HERITEE, a relire avant tout cycle d adoption : « la grille par defaut » coute **2 lignes par listing** (`type: grid` + `template:`) posees dans chaque depot, avec les comptes de listings par assemblage : EXP 6, PM44 7, DEV-ADV 8, DEV-OOCOL 9, WebLang 12, PO43 14.
  2. **`include-in-header:` avec une valeur de CHEMIN ne marche pas** (HERITE) : les octets sont inseres NUS sans `<script>`, le fichier n est pas copie dans la sortie, et pandoc REPARSE le contenu (un `<script src>` de commentaire du source devient un vrai element). C est la cause des trois copies et de la porte `gallery-copies.yml`.
  3. **Les puces de categories natives sont decoratives sur les pages en gabarit personnalise** (HERITE, mesures citees par leurs passes) : le runtime vendu (`site_libs/quarto-listing/quarto-listing.js`, 7 111 o) exige un conteneur `.list` (sinon la garde `if (!listingTargetEl) return` empeche meme la creation de l instance) et un attribut `data-categories` sur la carte ; mesure 0 sur 8, 0 sur 4 et **0 sur 42** (page publiee PO43) ; paire de controle sur le seul artefact en template par defaut : `list` x2 et `data-categories` sur 2 cartes sur 4. Le retrait du preset retire donc un ornement, pas une fonction. Precision d honnetete exigee par le corpus : une passe a qualifie l inertie **pour une mauvaise raison** (en accusant `gallery-search.js`, qui n est pas le filtre de categories ; l effet etait juste, la demonstration fausse), et une autre passe avait conclu « branchées structurellement » en lisant les memes octets. La mesure de cette passe confirme le cote gabarit : `data-categories` 0 occurrence dans `gallery.ejs` engage.
  4. **La date derivee est un faux** (fait deja etabli en late-79/late-80, non re-derive) : le projet partage porte `date: last-modified`, donc sans le discriminant une page publie la date du CHECKOUT (EXP : 23 `div.listing-date` uniformes ; PO43 : 42 `<time>` d une seule valeur). Le discriminant engage coupe **a la seconde** ; la limite est ecrite dans le gabarit (ligne 12, collee ci-dessus).

- PRE-VOLADE DOM : HERITEE de la passe `late87-dom` du cycle, non re-mesuree ici (elle exige un rendu docker, hors perimetre de cette passe). Ce qu elle a prouve dans le DOM reel : chrome-headless-shell `155.0.8059.39` present dans l image solen (`/home/jovyan/.local/bin/`, `--no-sandbox` necessaire car uid=root), donc le JS est EXECUTE et pas seulement copie ; sur pages synthetiques : une zone par page meme a 6 listings, `id="gallery-count"` 0, compteur `12 articles` (fr) / `8 items` + `Search...` (en), une frappe laisse `visible=1` et masque 5 conteneurs vides, une page de leçon n a AUCUNE zone injectee (le JS se desactive seul, coherent avec la garde `anchor` mesuree ci-dessus), `<time>` 2/0 selon les dates declarees, `data-categories` 0 ; controle positif non muet : la meme page avec l ancien preset emet 3 puces contre 0.

- TROU DE DOCTRINE, consigne comme finding (source : la passe `late88-canary` de ce cycle) : la pre-volade locale prescrite par la doctrine du corpus n a **jamais** ete essayee sur un consommateur reel. Sur un depot reel, l emission de la page d index depend de la mecanique de profils que le harnais ne reproduit pas : `quarto render .` sans profil rend un `#gallery-listing` VIDE (donc sans `.quarto-listing` : la garde du correctif ne tire pas), `--profile notes --format html` est refuse, et le seul profil qui emet les cartes compile aussi du typst. Consequence de conduite pour tous les cycles futurs : la pre-volade doit rejouer **la commande exacte** de `render-quarto.yml`, ou, a defaut, la preuve se fait **apres** publication, au corps, sur la page live + DOM execute - sinon la regle est inapplicable et sera contournee. Note connexe : un attendu de contrat du lead, « 2 leçons a date declaree chez install », a ete defait par la mesure (**0**) ; la clause de date ne sera donc testee sur donnees reelles que par la CI.

- VALEURS DU LEAD DEFAITES PAR LA MESURE CE CYCLE (suite de la serie tenue depuis `late-38` ; source : le resume ou le contrat du lead, jamais un rapport d agent) : (1) le « panneau de categories consomme par rien » enonce avec un mauvais mecanisme (fait juste, preuve fausse, finding 3 ci-dessus) ; (2) un sha de contrat a **39** caracteres pour `e15fada…` (la valeur vraie, `e15fada2e8bc4035aa87686744a5bfaff558c501`, est recollee du `log -1` de cette passe ; l executant a applique « la sortie fait foi ») ; (3) une « empreinte d arbre sur 7 chemins » calculee sur un clone de 286 fichiers, donc controle incapable d echouer ; (4) un sha pretendument « base » de `ci-render.yml` (`f3b60a60…`) qui ne se resout en aucun objet - la restauration a vise le blob de HEAD (3 417 o / 70 lignes, re-mesure de cette passe), but atteint, ancre fausse ; (5) l attente « 2 dates » chez install, qui est 0 ; (6) une lecture de tags ayant rendu « AUCUN » sur 126 lignes a cause d une regex mal echapee - negatif non propage, rejoue avec positif appareille (le 0 de `v1.3.46` est re-verifie ici par grep litteral avec son positif).

- EN COURS ET ATTENTES (aucun chiffre d avance n entre ici ; la forme durable est la commande) : la passe de rejouabilite de la commande CI (`late89-replay`) est **en vol** a cette ecriture, son etat est « en cours », sans conclusion anticipee ; le canary `notebook-java-install` (bump couple `uses` + `utils-ref` a `0d579c77…`, image INCHANGEE, wrapper ne declenchant que sur `develop`) attend son go-ahead nomme avec sa consequence (rendu ARC puis re-publication du site du notebook si vert) ; le tag `v1.3.46` est un acte DISTINCT apres canary vert lu au niveau job ; les vagues de bumps se font par paquets de 6 au plus, un go-ahead par depot ; les quatre parques `v1.3.41` exigent l edition couplee a 3 lignes (poussee avant = rouge 0-job deterministe, classe `v1.3.40`-`43`) ; l adoption de grille (2 lignes par listing, cinq assemblages) et le retrait des 14 `categories: true` de PO43 sont un cycle SEPARA ; `gel ADR-05` n est leve que par le tag. Restent ouverts sans changement : cause du rouge `notebook-java-restfulws` `42665738844` ; `notebook-java-collections` L06/P06 (`applyCellMagic` + `enabled: false`) ; deux exemples d erreur commentes dans heritage L05 ; les deux lecons uniques de `feature/upgrade-2026` (preview 404) ; decision EXP sur les pages publiees non liees ; valeurs des dates de lecons (aucune n existe dans git, elles viennent de l humain) ; mission k3d dans l image ; logique `cleanup.yml` atteignable par CLI dans `catalog.py` ; `scripts/generate_lecture_index.py` (`71ac0fb…`) ; audit flotte des opt-in `echo`/`output` ; dispositions des residus de harnais, groupe par groupe.

- ETAT LAISSE (futur, pas trouve) : cette section est un append PUR (le commit attendu rend 0 suppression au numstat de `AGENTS.md`) ; `Teaching` n a aucun repertoire `.github/` (fait re-verifie tout le cycle, late-77/late-79/late-80) donc sa poussee n a aucun effet en ligne ; la charge et la base se relisent respectivement par `git rev-list --count origin/main..HEAD` et `git ls-remote origin refs/heads/main` a la minute de l autorisation ; rien n est pousse par cette passe.

- CONFIANCE : 93. Les shas de commit/parent/distante, les sept empreintes de blobs, les lignes de gabarit et de JS citees, les comptes `id=` / `data-categories` / `categories`, la taille et la date de la page sondee, les 53 tetes et le grep `v1.3.46` a positif appareille sont des sorties COLLEES de cette passe d ecriture. Ne sont pas revendiques et sont nommes comme tels : les verdicts de CI de la poussee (`gh` refuse au snapshot, item ouvert), la pre-volade DOM (heritée de `late87-dom`), les findings 1 et 2 (herités des passes d instrument, valeurs numeriques non recolleeables sans rendu), la distinction rendu-versus-checkout de la date (etablie en late-79), et la valeur pedagogique du correctif (hors perimetre de cette passe).
