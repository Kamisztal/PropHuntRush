<div align="center">

<img src="assets/banner.svg" alt="Prop Hunt RUSH" width="100%">

<br>

### Le Prop Hunt classique, entièrement reconstruit.

<sub>Nouvelles capacités pour les deux équipes · interface redessinée · plus de 30 bugs corrigés</sub>

<br><br>

[![Steam Workshop](https://img.shields.io/badge/Steam_Workshop-S'abonner-1b2838?style=for-the-badge&logo=steam&logoColor=white)](https://steamcommunity.com/sharedfiles/filedetails/?id=3725319521)
&nbsp;
![Version](https://img.shields.io/badge/version-1.0_·_hors_bêta-d4a017?style=for-the-badge)
&nbsp;
![Lua](https://img.shields.io/badge/Lua-2C2D72?style=for-the-badge&logo=lua&logoColor=white)

</div>

<br>

## Pourquoi RUSH

Garry's Mod a beau prendre de l'âge, son Prop Hunt reste indémodable : peu de modes égalent le plaisir de se cacher en chaise pendant que ses potes retournent toute la map pour vous trouver.

**Prop Hunt RUSH** est un fork de *Prop Hunters – Ultimate Edition* de DataNext. Il redonne un coup de frais à ce classique avec de nouvelles mécaniques pour les deux équipes, une interface moderne et une base solide, entièrement reconstruite : chaque ligne de code a été relue et nettoyée.

<br>

## 🎭 Props

| Capacité | Commande | Recharge |
|---|:-:|:-:|
| 🗑️ **Suppression d'objet** : fait disparaître un objet de la map. Fini les joueurs qui connaissent chaque map par cœur. Les objets reviennent au round suivant. | Maintenir `Recharger` 2 s | 50 s |
| 🪤 **Leurre** : pose une copie de votre objet pour tromper les hunters. | Maintenir `Sprint` | 40 s |
| 👀 **Vue d'un allié** : voyez à travers les yeux d'un coéquipier pour découvrir sa cachette. Votre prop reste immobile, les sons partent toujours de vous, et le moindre dégât vous ramène à votre vue. | `F4` | — |
| 💨 **Retour en humain** : reprenez votre forme normale. | Maintenir `Accroupi` 3 s | — |
| 🔦 **Coéquipiers visibles** : vos alliés sont surlignés à travers les murs. | Passif | — |
| 💀 **Spectateur** : une fois mort, suivez aussi les hunters. | Passif | — |

<br>

## 🔫 Hunters

| Capacité | Commande | Recharge |
|---|:-:|:-:|
| 💥 **Onde de choc** : projette les objets devant vous. Les vrais objets volent, les joueurs déguisés ne bougent pas. Repérez celui qui est resté immobile ! *Coûte 10 PV.* | `Sprint` | 30 s |
| 📡 **Ping** : le prop le plus proche émet un son. | `C` | 50 s |
| 🔄 **Rotation équitable** : les joueurs qui ont le moins chassé deviennent toujours les prochains hunters. | Automatique | — |

> [!NOTE]
> La *Stare Detection* de la bêta était trop lente et trop situationnelle. Elle est remplacée par l'Onde de choc et le Ping.

<br>

## 🎨 Interface

Tous les menus et le HUD ont été redessinés aux couleurs de RUSH : **doré** pour les hunters, **bleu** pour les props.

- **Tableau des scores** : map, round, chrono, avatars Steam et statistiques
- **Menu des taunts**, **écran de fin de round** avec récompenses et **vote de map**
- **Menu d'aide** accessible avec `F1`
- **HUD épuré**, qui affiche toutes vos capacités et leurs temps de recharge

<br>

## 🛠️ Corrections et sécurité

<details>
<summary><b>Plus de 30 corrections</b>, dont une faille de sécurité. Cliquer pour voir le détail.</summary>

<br>

- 🔒 **Faille de sécurité** : un pseudo piégé pouvait exécuter du code chez les autres joueurs
- 💥 Plusieurs **plantages** (HUD, ragdolls, menus) et un possible **gel du serveur**
- 🔇 L'option « hunters sourds » coupait en réalité **tous les sons pour tout le monde**
- 👥 Les spectateurs étaient **forcés dans une équipe** à chaque round
- ⚙️ Des **réglages qui ne servaient à rien** (vitesse, voix, nombre de hunters…)

</details>

<br>

## 📥 Installation

**Via le Workshop (recommandé)** : abonnez-vous sur la [page Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3725319521), puis sélectionnez *Prop Hunt RUSH* dans la liste des modes de jeu.

**Manuellement** : téléchargez ce dépôt et placez le dossier dans `garrysmod/gamemodes/`.

<br>

## 🔧 Et ensuite ?

Prop Hunt RUSH est **activement maintenu**. Des correctifs suivront cette sortie, et les mécaniques pourront être ajustées, rééquilibrées ou retravaillées selon vos retours.

Un bug ou une idée ? Ouvrez une [issue](../../issues) ou laissez un commentaire sur le Workshop.

<br>

## 🙏 Crédits

Un immense merci à l'équipe de l'Ultimate Edition, ainsi qu'à la Huskles Edition avant elle. Ce fork repose sur leur travail remarquable.

| | |
|---|---|
| Mode de jeu original | **Prop Hunters** par Mechanical Mind |
| Huskles Edition | **Zikaeroh** |
| Ultimate Edition | **DataNext** |
| Prop Hunt RUSH | **Gribouillage** · [@Kamisztal](https://github.com/Kamisztal) |
| Artiste et identité visuelle | **Canardo** |

<br>

<div align="center">
<sub>Fait avec ❤️ et un peu trop de LUA :<</sub>
</div>
