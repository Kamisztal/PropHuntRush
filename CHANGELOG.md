# Changelog

## v1.0 (en cours)

### Nouveautés
- **Suppression d'objet** : un prop maintient R (recharger) 2 s en visant un objet pour le faire disparaître,
  pour que les joueurs ne connaissent plus la map par cœur. Cooldown de 50 s (`ph_prop_remove_cooldown`),
  objets physiques et dynamiques uniquement, l'objet revient au round suivant.
- **Onde de choc des hunters** (remplace la stare detection, trop lente) : Maj pousse les objets physiques
  visibles devant soi (cône de 35°, 400 unités). Les props déguisés et les leurres ne bougent pas.
  Les objets projetés ne font pas de dégâts. Coûte 10 PV (`ph_hunter_shockwave_cost`, impossible sous 10 PV),
  cooldown de 30 s (`ph_hunter_shockwave_cooldown`).
- **Ping des hunters** : touche C, le prop vivant le plus proche joue un son aléatoire.
  Cooldown de 50 s par hunter (`ph_hunter_ping_cooldown`), indicateur en bas de l'écran.
- **Vue d'un allié (props vivants)** : F4 pour regarder la vue d'un coéquipier prop (le plus proche, puis le suivant),
  Espace pour revenir. Son propre prop reste immobile à sa place et les sons partent toujours de lui.
  Le moindre dégât ramène à sa propre vue. Validé par le serveur : impossible de regarder les hunters.
- **Spectateur** : un prop mort peut aussi suivre les hunters (un hunter mort ne voit toujours que les hunters).
- **Coéquipiers visibles à travers les murs** pour les props (pas les hunters : ça gêne quand on surveille un objet).
  Désactivable avec `ph_see_teammates 0` (ils restent alors entourés, mais seulement quand on les voit).

### Nouvelle identité visuelle
- **Nouveau scoreboard (Tab)** aux couleurs du logo : logo en en-tête, map, round et phase avec le temps restant,
  avatars Steam, kills des hunters, rounds survécus des props, ping, joueurs morts grisés,
  boutons « Join » / « Spectate », profil Steam au clic, crédits en bas.
- **Couleurs d'équipe** du logo partout : hunters en doré, props en bleu clair.
- Police **Lilita One** (licence libre SIL OFL) ajoutée à l'addon pour l'interface.
- **Nouveau HUD des PV et des munitions** : petits chiffres dans les coins avec une étiquette (HEALTH / AMMO),
  PV à la couleur de l'équipe, en rouge clignotant sous 25. Remplace le HUD du jeu, dont « MUNITIONS » débordait.
- **Textes du HUD** (timer, « GO! », capacités, comptes à rebours, noms des joueurs) dans la police et les couleurs du mode,
  aux mêmes positions qu'avant.
- **Aide (F1) refaite** : sections Props / Hunters / Objectives / Commands, avec les vraies touches du joueur.
- **Menu des taunts (F3) et écran de fin de round / vote de map** refaits dans le même style.
- Kit d'interface commun (`cl_ui.lua`) : police avec espacement des lettres, couleurs, boutons, fenêtres,
  barres de défilement. Tous les menus partagent la même DA.
- **Catégorie « Custom » dans le menu des taunts** (en doré, juste après « All ») : regroupe automatiquement
  les sons ajoutés par le serveur dans `lua/prophunt_rush/taunts/`.

### Changement important pour les serveurs
- Le gamemode s'appelle maintenant `prophunt_rush` (avant : `ultimateph`).
  Les serveurs doivent lancer `+gamemode prophunt_rush`.
- Les réglages serveur sont maintenant dans `data/prophunt_rush/`.
  L'ancien dossier `data/ultimateph/` est encore lu, rien n'est perdu.
- Les taunts et modèles custom sont maintenant dans `lua/prophunt_rush/taunts/` et `lua/prophunt_rush/models/`.
  Les anciens dossiers `lua/ultimateph/...` sont encore chargés, rien n'est perdu.

### Sécurité et plantages
- Les notifications n'exécutent plus de code fabriqué avec le pseudo des joueurs
  (un pseudo piégé pouvait exécuter du Lua chez les hunters).
- Plus de requête au démarrage vers le serveur de l'ancien fork (elle échouait à chaque lancement).
- Le serveur ne peut plus geler si aucun modèle de joueur n'est disponible pour une équipe.
- Le HUD ne plante plus quand une touche d'aide n'est pas assignée.
- `ph_jointeam` refuse les numéros d'équipe invalides.
- Nettoyage des ragdolls réécrit (pouvait planter).
- Le prop de déguisement disparaît quand un joueur déguisé se déconnecte.

### Gameplay
- Rotation équitable des hunters : les nouveaux hunters sont ceux qui l'ont été le moins souvent.
  (Ce code existait mais était écrasé par une deuxième fonction `SwapTeams`, il n'avait jamais tourné.)
- Nombre de hunters : moitié des joueurs si `ph_auto_team_balance 1`, sinon `ph_nb_hunter`
  (avant, `ph_nb_hunter` pouvait retirer des hunters mais jamais en ajouter).
- Les spectateurs ne sont plus forcés dans une équipe à chaque round.
- Hunters sourds pendant la cachette : avant, ça coupait **tous** les sons pour **tout le monde**.
  Maintenant seuls les hunters sont concernés.
- Leurre : refusé s'il apparaîtrait hors de la map, plus de plantage possible à la création.
- Nouvelle ConVar `ph_undisguised_speed` (310) : vitesse des hunters et des props non déguisés
  (c'était codé en dur).
- `ph_voice_hearotherteam` et `ph_voice_heardead` fonctionnent enfin (valeurs par défaut = comportement d'avant).
- Award « Most Kills » : désignait le mauvais joueur (faute de frappe).
- `ph_props_camdistance_mult` accepte les décimales (1.5 était lu comme 1).
- Un joueur qui se déconnecte ne compte plus dans le round.
- Valeurs par défaut identiques entre le menu de création de partie et le serveur dédié (auto taunts).
- L'écran d'aide (F1) explique le leurre, le retour en humain et la stare detection.
- Kill feed : un message expiré pouvait en faire sauter un autre.

### Nettoyage
- Traces de l'ancien fork retirées (noms, liens, messages `ULTIMATEPH`).
- Textures et sons manquants remplacés par ceux de GMod (icône de mort du scoreboard, laser de visée, son du dernier round).
- L'entité de déguisement n'apparaît plus dans le menu de spawn.
- Les props voient de nouveau leurs coéquipiers déguisés en surbrillance (la fonction ne marchait plus).
- Nouvelle ConVar `ph_freeze_bots` (1) : les bots restent immobiles, pratique pour tester.
- Code mort supprimé (`cl_player.lua` vide, `RealismThink`, doublons de `GetGameState` et `RenderScene`...).
- Commentaires en anglais partout, indentation en tabulations, fins de ligne Windows uniformes.
- Petits plantages évités : menu des modèles bannis, `ph_votemap` depuis la console serveur.

## v1.3.2 (bêta, Workshop)
- Version publiée avant la mise à jour.
