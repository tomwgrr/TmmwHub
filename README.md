# TmmwHub

Mirage est un faux menu de triche pour Roblox : uniquement une interface, aucun effet en jeu.

## Lancer hors de Studio (`loadstring`)

Depuis un exécuteur. Ne marche pas dans Studio, même en mode Play : utilise l'installation ci-dessous.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/tomwgrr/TmmwHub/main/loader.luau"))()
```

Relancer la commande remplace proprement le menu existant. Maj droite ouvre ou ferme le menu.

## Installer dans Roblox Studio

Dans Roblox Studio (mode Edit), colle cette ligne dans la barre de commande :

```lua
local H = game:GetService("HttpService") H.HttpEnabled = true loadstring(H:GetAsync("https://raw.githubusercontent.com/tomwgrr/TmmwHub/main/install.luau"))()
```

Si `install.luau` est lancé en jeu ou via un exécuteur, il bascule automatiquement sur `loader.luau`.

## Fichiers

- `loader.luau` : lance Mirage directement côté client via `loadstring` (sans serveur ni Roblox Studio)
- `install.luau` : télécharge le code et l'installe dans la place (mode Edit) ou délègue à `loader.luau`
- `src/build.luau` : dessine l'interface dans StarterGui
- `src/MirageLoader.server.luau` : télécharge les JSON au lancement du jeu (serveur)
- `src/MirageConfigs.server.luau` : garde les configs de chaque joueur (DataStore, une fois le jeu publié)
- `src/client/init.client.luau` : construit les onglets, gère la navigation et la recherche (client)
- `src/client/Rows.luau` : interrupteurs, curseurs, menus déroulants, touches, couleurs, gestion des configs
- `src/client/Window.luau` : ouverture, fermeture et déplacement
- `src/client/Preview.luau` : avatar 3D et repères
- `src/client/Notify.luau` : notifications et liste des modules actifs
- `src/client/Anim.luau`, `src/client/Theme.luau` : animations et couleurs communes
- `data/manifest.json` : liste le thème et les onglets à charger
- `data/theme.json` : couleurs
- `data/tabs/*.json` : un fichier par onglet

## Ajouter un onglet

Crée un fichier dans `data/tabs/` et ajoute son chemin dans `manifest.json`. Aucune réinstallation n'est nécessaire.

Types de ligne : `toggle`, `slider`, `choice`, `key`, `swatches`, `roles`, `button`, `textbox`, `heading`, `note`, `banners`, `changelog`, `configList`, `configEdit`, `preview`.

GitHub garde les fichiers en cache environ 5 minutes : une modification peut mettre un peu de temps à apparaître.
