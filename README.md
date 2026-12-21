# TmmwHub

Mirage est un faux menu de triche pour Roblox : uniquement une interface, aucun effet en jeu.

## Installer

Dans Roblox Studio, colle cette ligne dans la barre de commande :

```lua
local H = game:GetService("HttpService") H.HttpEnabled = true loadstring(H:GetAsync("https://raw.githubusercontent.com/tomwgrr/TmmwHub/main/install.luau"))()
```

La relancer met le menu à jour en remplaçant l'ancienne installation. Maj droite ouvre ou ferme le menu.

## Fichiers

- `install.luau` : télécharge le code et l'installe dans la place
- `src/build.luau` : dessine l'interface dans StarterGui
- `src/MirageLoader.server.luau` : télécharge les JSON au lancement du jeu (serveur)
- `src/MirageClient.client.luau` : anime l'interface (client)
- `data/manifest.json` : liste le thème et les onglets à charger
- `data/theme.json` : couleurs
- `data/tabs/*.json` : un fichier par onglet

## Ajouter un onglet

Crée un fichier dans `data/tabs/` et ajoute son chemin dans `manifest.json`. Aucune réinstallation n'est nécessaire.

Types de ligne : `toggle`, `slider`, `choice`, `key`, `swatches`, `preview`.

GitHub garde les fichiers en cache environ 5 minutes : une modification peut mettre un peu de temps à apparaître.
