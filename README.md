# Prop Hunt RUSH

Gamemode Prop Hunt pour Garry's Mod.
Steam Workshop : https://steamcommunity.com/sharedfiles/filedetails/?id=3725319521

## Contenu du dossier

```
PropHunt RUSH/
├── addon.json                  infos de l'addon pour le Workshop (titre, type, fichiers ignorés)
├── README.md                   ce fichier
├── CHANGELOG.md                ce qui change à chaque version
└── gamemodes/prophunt_rush/
    ├── prophunt_rush.txt       nom, version et réglages du gamemode (menu de création de partie)
    ├── logo.png, icon24.png    images du gamemode
    ├── entities/               entité de déguisement + effet de fumée
    └── gamemode/
        ├── init.lua            point d'entrée serveur
        ├── cl_init.lua         point d'entrée client
        ├── shared.lua          constantes partagées (équipes, états de round)
        ├── sh_init.lua         toutes les ConVars (ph_*)
        ├── sv_*.lua            code serveur
        ├── cl_*.lua            code client (HUD, menus...)
        ├── sh_*.lua            code partagé
        ├── models/             modèles de joueurs
        └── taunts/             taunts des props
```

Convention GMod : `sv_` = serveur, `cl_` = client, `sh_` = les deux.

## Tester en local

Ce dossier est relié au dossier `addons` de Garry's Mod (jonction Windows) :
GMod charge directement ce qui est ici, il n'y a rien à copier.

1. Lancer GMod, créer une partie sur une map `ph_` avec le gamemode **Prop Hunt RUSH**.
2. Ajouter des joueurs factices avec la commande console `bot`.
3. `ph_endround` termine le round en cours (admin ou `sv_cheats 1`).
4. Erreurs : rouges = serveur, jaunes = client.

## Git

- `master` = version publiée sur le Workshop.
- `v1.0` = la grosse mise à jour en cours. On fusionne dans `master` à la sortie.

Pour envoyer sur GitHub : GitHub Desktop → File → Add local repository → ce dossier → Push origin.

## Publier sur le Workshop

Avec `gmad` et `gmpublish` (dans `GarrysMod/bin`) :

```
gmad.exe create -folder "C:\Users\ackli\Desktop\PropHunt RUSH" -out prophunt_rush.gma
gmpublish.exe update -addon prophunt_rush.gma -id 3725319521 -changes "message"
```

## Crédits

Prop Hunt RUSH est un fork de **Prop Hunters - Ultimate Edition** (DataNext),
lui-même basé sur **Prop Hunters** (Mechanical Mind).
Le système de spawnpoints est adapté de **TTT**, la caméra 3e personne s'inspire de **ulx-commands** (Timmy).
