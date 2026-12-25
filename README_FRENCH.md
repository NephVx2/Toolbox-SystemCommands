# Toolbox-SystemCommands-FRENCH

🇬🇧 [English version](README.md)


Un lanceur WinForms à thème sombre pour les commandes système Windows 11. Un clic exécute une commande de diagnostic ou de maintenance dans sa propre fenêtre console — plus besoin de chercher la bonne formule `DISM`/`SFC`/`netsh` ou de la retaper de mémoire à chaque fois.

> Version 2.7.2 : 159 commandes réparties en 9 catégories, chacune avec une description en langage clair, une confirmation sur tout ce qui modifie le système, un historique des lancements et un autotest intégré qui ne demande ni droits administrateur ni fenêtre.

---

## Sommaire

- [Présentation](#présentation)
- [Structure des dossiers : EN vs FRENCH](#structure-des-dossiers--en-vs-french)
- [Captures d'écran](#captures-décran)
- [Fonctionnalités de l'interface](#fonctionnalités-de-linterface)
- [Catalogue de commandes](#catalogue-de-commandes)
- [Modèle de sécurité des commandes](#modèle-de-sécurité-des-commandes)
- [Prérequis](#prérequis)
- [Premier lancement](#premier-lancement-pas-à-pas)
- [Où placer l'outil](#où-placer-loutil)
- [Raccourci bureau](#raccourci-bureau)
- [Paramètres en ligne de commande](#paramètres-en-ligne-de-commande)
- [Fichiers écrits par le script](#fichiers-écrits-par-le-script)
- [Étendre le catalogue](#étendre-le-catalogue)
- [Déploiement multi-machines](#déploiement-multi-machines)
- [Dépannage](#dépannage)

---

## Présentation

`Toolbox-SystemCommands-FRENCH.ps1` est un lanceur graphique (WinForms, thème sombre) pour les commandes PowerShell/cmd du quotidien servant à diagnostiquer et entretenir une machine Windows 11 : santé des disques, réseau, réparation de Windows Update, pilotes, posture de sécurité, confidentialité et télémétrie, etc.

Chaque commande s'exécute dans **sa propre console** (`cmd.exe /k`) : vous voyez la sortie brute, que l'outil ne capture pas.

L'application **s'élève automatiquement** au lancement ; chaque console ouverte en hérite. Une seule instance peut tourner à la fois (les versions française et anglaise comprises).

Le catalogue **`Commands-FRENCH.psd1`** doit rester dans le même dossier que le script. Un **`Commands_Personnel-FRENCH.psd1`** facultatif ajoute vos propres commandes.

---

## Structure des dossiers : EN vs FRENCH

| Dossier | Contenu |
|---|---|
| **`Toolbox-SystemCommands-EN/`** | `Toolbox-SystemCommands.ps1` + `Commands.psd1`, version 2.7.2 |
| **`Toolbox-SystemCommands-FRENCH/`** | `Toolbox-SystemCommands-FRENCH.ps1` + `Commands-FRENCH.psd1`, version 2.7.2, documentée ici |

Les deux versions ont les mêmes commandes et le même comportement. Copiez toujours ensemble les deux fichiers d'un **même** dossier.

---

## Captures d'écran

<p float="left">
  <img src="https://raw.githubusercontent.com/NephVx2/Toolbox-SystemCommands/main/screenshots-FRENCH/01-int%C3%A9grit%C3%A9-syst%C3%A8me.png" width="48%" />
  <img src="https://raw.githubusercontent.com/NephVx2/Toolbox-SystemCommands/main/screenshots-FRENCH/11-html-preview.png" width="48%" />
</p>

À gauche : la fenêtre principale (catégorie Intégrité système dépliée, barre favoris/recherche/export, panneau de description fixe) avec le popup d'aide du Pack Intégrité complet ouvert. À droite : le rapport HTML d'historique exporté.

D'autres captures (Disque, Réseau avec le détail de Reset pile TCP/IP, Windows Update/Performance, une vérification live de l'état de virtualisation, Pilotes/Matériel, Sécurité rapide avec les certificats Secure Boot 2023, Confidentialité/Télémétrie, et Divers) sont dans le dossier [`screenshots-FRENCH`](https://github.com/NephVx2/Toolbox-SystemCommands/tree/main/screenshots-FRENCH).

---

## Fonctionnalités de l'interface

| Fonction | Détail |
|---|---|
| **Catégories repliables** | Cliquez sur un en-tête pour replier ou déplier |
| **Favoris** | Étoile à côté de chaque commande, enregistrée par identifiant dans `Favoris.txt`. Filtre « Favoris uniquement » |
| **Recherche** | `Ctrl+F` pour y accéder, `Échap` pour la vider. Porte sur le libellé, la description et l'aide |
| **Bouton `?`** | Bleu : aide détaillée (96 commandes sur 159). Discret : description |
| **Clavier** | `Tab` passe d'un bouton à l'autre ; la description suit |
| **Clic droit** | Copier ou voir la commande réellement lancée, en clair |
| **Confirmations** | Demandées pour les commandes qui modifient le système |
| **Historique** | Date et décalage UTC, machine, utilisateur, version de Windows, PID et identifiant de la commande |
| **Export HTML** | Rapport groupé par jour, filtre instantané, commandes confirmées en orange, colonne Utilisateur s'il y en a plusieurs |
| **Export JSON** | Le même historique en JSON. Le fichier exporté est sélectionné dans l'Explorateur, sans être ouvert en administrateur |
| **Protection du dossier** | Une ligne orange signale des fichiers modifiables sans droits administrateur |

<img src="https://raw.githubusercontent.com/NephVx2/Toolbox-SystemCommands/main/screenshots-FRENCH/09-check-services-t%C3%A9l%C3%A9m%C3%A9trie.png" width="70%" />

*La fenêtre d'aide du bouton `?`.*

---

## Catalogue de commandes

**159 commandes** réparties en **9 catégories**. Les descriptions et les aides s'affichent dans l'application.

| Catégorie | Commandes | Exemples |
|---|---|---|
| **Intégrité système** | 12 | SFC, DISM, points de restauration, CBS.log |
| **Disque** | 11 | CHKDSK, TRIM, état SMART, erreurs disque |
| **Réseau** | 17 | DNS, Winsock/TCP-IP, adresse IP, Wi-Fi, diagnostic de connectivité |
| **Windows Update** | 9 | Reset des composants, historique, cache |
| **Performance** | 16 | Démarrage, processus, virtualisation, HVCI/VBS |
| **Pilotes / Matériel** | 12 | Périphériques en erreur, GPU, export des pilotes |
| **Sécurité rapide** | 37 | Defender, pare-feu, UAC, BitLocker, accès distant, résolution de noms |
| **Confidentialité / Télémétrie** | 28 | Télémétrie, Recall, Copilot, widgets, OneDrive |
| **Divers** | 17 | Batterie, alimentation, redémarrage, imprimantes, rapports |

---

## Modèle de sécurité des commandes

- **Chaque commande déclare un niveau de risque** : `ReadOnly`, `Maintenance`, `Modify` ou `Disruptive`.
- **35 commandes demandent confirmation.** Les `Modify` et `Disruptive` toujours ; une valeur `Confirm` absente ou invalide vaut « demander ».
- **Annuler un réglage** revient souvent aux valeurs par défaut de Windows, pas forcément à votre état d'avant : vérifiez l'état actuel d'abord et lisez l'aide `?`.
- **L'autotest contrôle le catalogue** : identifiants et libellés uniques, pas de `wmic`, pas de `C:` en dur, scripts analysables en PowerShell 5.1, erreurs non masquées sur les commandes qui modifient.
- **Les scripts sont stockés en clair** dans le catalogue et encodés seulement au lancement.

---

## Prérequis

- Windows 10 ou 11, avec Windows PowerShell 5.1.
- Droits administrateur (invite UAC au lancement). `-SelfTest` n'en demande pas.
- `Commands-FRENCH.psd1` dans le même dossier ; sans lui, l'outil affiche une erreur et ne démarre pas.
- Si votre politique d'exécution exige des scripts signés, le certificat doit être approuvé sur la machine.

---

## Premier lancement (pas à pas)

1. Copier **à la fois** `Toolbox-SystemCommands-FRENCH.ps1` **et** `Commands-FRENCH.psd1` — issus du même dossier de langue, voir [Structure des dossiers](#structure-des-dossiers--en-vs-french) — sur la machine cible, dans le même dossier (voir [Où placer l'outil](#où-placer-loutil)). Le script ne trouvera pas ses commandes si `Commands-FRENCH.psd1` est laissé de côté.

2. Ouvrir un terminal PowerShell, puis se placer dans le dossier qui contient les deux fichiers (adapter le chemin ; garder les guillemets s'il contient des espaces) :

   ```powershell
   cd "$HOME\Downloads"
   ```

3. **Débloquer les deux fichiers** s'ils ont été téléchargés depuis Internet. Windows marque les fichiers téléchargés, et la politique d'exécution de PowerShell (`RemoteSigned`, par exemple) refuse de lancer un script marqué :

   ```powershell
   Unblock-File .\Toolbox-SystemCommands-FRENCH.ps1
   Unblock-File .\Commands-FRENCH.psd1
   ```

   Si PowerShell indique plutôt que l'exécution de scripts est désactivée sur ce système (la politique par défaut de Windows est `Restricted`), autoriser d'abord les scripts pour le compte courant (la modification ne s'applique qu'à ce compte, pas à toute la machine) :

   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
   ```

   Toujours bloque ? Voir le [guide pas à pas](https://github.com/NephVx2/Script-blocked-Look-at-this/blob/main/README_POWERSHELL_FRENCH.md).

4. Valider le catalogue et les fonctions internes **sans ouvrir l'interface et sans droits admin** :

   ```powershell
   .\Toolbox-SystemCommands-FRENCH.ps1 -SelfTest
   ```

   La version 2.7.2 exécute 89 contrôles sous Windows (90 avec un catalogue personnel). Code de sortie `0` si tout réussit, `1` sinon. Les avertissements sur un catalogue personnel ne le font pas échouer.

5. Lancer la toolbox normalement (accepter le prompt UAC) :

   ```powershell
   .\Toolbox-SystemCommands-FRENCH.ps1
   ```

6. Parcourir par catégorie, ou appuyer sur `Ctrl+F` et rechercher ce dont vous avez besoin (ex : "DNS", "BitLocker", "télémétrie").

7. Cliquer sur une commande. Si elle modifie le système, confirmer le prompt Oui/Non. Une fenêtre console s'ouvre et l'exécute — lisez sa sortie directement la.

8. Marquer d'une étoile (⭐) les commandes que vous utilisez souvent — elles seront ensuite rapidement filtrables sans avoir à fouiller dans les catégories.

9. Pour consulter ce qui a été lancé, utiliser le bouton d'export HTML ou JSON dans la barre supérieure.

---

## Où placer l'outil

L'outil s'exécute en administrateur. Si un programme sans ces droits peut modifier le script ou un catalogue (c'est le cas sur le Bureau ou dans Téléchargements), sa modification s'exécutera en administrateur au lancement suivant.

- **Conseillé :** **copiez** le dossier dans `C:\Program Files` (ne le déplacez pas, un déplacement garde les anciennes permissions), supprimez l'ancien et mettez à jour le raccourci.
- Historique et favoris restent à leur place.
- Mettre à jour le script ou un catalogue demandera ensuite les droits administrateur.

L'outil se contente d'avertir : il ne modifie aucune permission et ne bloque jamais le lancement.

---

## Raccourci bureau

Un raccourci sur le Bureau permet de lancer l'outil d'un double-clic.

1. Clic droit sur le Bureau → **Nouveau → Raccourci**.

2. Dans l'emplacement, saisir (en adaptant le chemin du script à l'endroit où vous l'avez placé) — choisir la variante qui correspond à ce qui est installé sur la machine :

   **Windows PowerShell 5.1** (intégré à toute installation Windows, toujours disponible) :

   ```
   powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Program Files\Toolbox-SystemCommands\Toolbox-SystemCommands-FRENCH.ps1"
   ```

   **PowerShell 7+** (uniquement si installé séparément) :

   ```
   pwsh.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "C:\Program Files\Toolbox-SystemCommands\Toolbox-SystemCommands-FRENCH.ps1"
   ```

   | Paramètre | Pourquoi |
   |---|---|
   | `-NoProfile` | Ignore le chargement de votre profil PowerShell, donc la toolbox démarre plus vite et n'est pas affectée par un contenu personnalisé dans ce profil |
   | `-ExecutionPolicy Bypass` | S'applique uniquement à ce processus — permet au script de s'exécuter même si la politique d'exécution par défaut du système le bloquerait sinon, sans modifier cette politique à l'échelle de la machine |
   | `-WindowStyle Hidden` | Supprime la fenêtre console du processus de lancement, pour que seule l'interface propre de la toolbox apparaisse |

   Les deux variantes se comportent en pratique de façon identique : la toolbox s'auto-élève au démarrage via `Start-Process powershell.exe -Verb RunAs` (voir le bloc d'auto-élévation du script), qui relance toujours sous Windows PowerShell 5.1 une fois le prompt UAC accepte — que le raccourci ait démarré avec `powershell.exe` ou `pwsh.exe`. Le choix entre les deux n'affecte que ce tout premier instant, bref et non élevé, avant que l'UAC ne se déclenche ; choisissez celui que vous avez effectivement installé.

3. Nommer le raccourci (ex : "Toolbox Commandes Système"), puis terminer.

4. *(Optionnel)* Clic droit sur le nouveau raccourci → **Propriétés** → **Changer d'icône...** pour choisir quelque chose de plus reconnaissable que l'icône PowerShell par défaut.

5. *(Optionnel)* Sur le même onglet **Propriétés**, régler **Exécuter** sur **Réduite** en sécurité supplémentaire — avec `-WindowStyle Hidden` déjà présent dans la commande, c'est normalement inutile, mais c'est une option sans risque sur les systèmes où un outil de sécurité intercepte et neutralise `-WindowStyle`.

L'invite d'élévation UAC continue de s'afficher au lancement — `-WindowStyle Hidden` masque uniquement la fenêtre console, elle ne supprime pas (et ne doit pas supprimer) la confirmation administrateur.

---

## Paramètres en ligne de commande

| Paramètre | Description |
|---|---|
| `-SelfTest` | Lance les contrôles intégrés puis quitte, sans droits administrateur ni fenêtre. Code `0` = réussite, `1` = au moins un échec |

---

## Fichiers écrits par le script

Tout se trouve dans `Bureau\Rapports_Maintenance\ToolboxCommandes\` (le Bureau peut être redirigé, par exemple vers OneDrive).

| Fichier | Contenu |
|---|---|
| `Historique.log` | Une ligne par lancement ; les anciennes lignes restent lues |
| `Favoris.txt` | Un identifiant par ligne ; les favoris de la 2.5.7 sont convertis |
| `Erreurs.log` | Erreurs internes, créé seulement en cas de besoin |
| `Historique.html` / `Historique.json` | Exports, à la demande |

---

## Étendre le catalogue

Ajoutez vos commandes dans **`Commands_Personnel-FRENCH.psd1`**, à côté du script : une mise à jour du catalogue principal ne l'écrase pas.

```powershell
@{
    SchemaVersion = 2
    Categories = @(
        @{
            Name = 'Mes commandes'
            Commands = @(
                @{ Id      = 'mon-ipconfig'
                   Label   = "Ma configuration IP"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'ipconfig /all'
                   Desc    = "Texte affiché dans le panneau de description." }
            )
        }
    )
}
```

- `Cmd` pour une commande native (syntaxe cmd.exe, sans guillemet double), ou `Script` pour du PowerShell 5.1 dans un here-string à apostrophes (`@' ... '@`). L'un des deux seulement.
- `Desc` et `Help` sont entre guillemets doubles : écrivez un `$` littéral `` `$ ``.
- Ne changez jamais un `Id` déjà utilisé. Pour renommer un bouton, ajoutez `OldLabels = @('ancien texte')`.
- Enregistrez le fichier en UTF-8 avec BOM pour conserver les accents sous PowerShell 5.1.
- Lancez `-SelfTest` après modification.

---

## Déploiement multi-machines

1. Copiez ensemble le script et `Commands-FRENCH.psd1` (et votre catalogue personnel), de préférence sous `C:\Program Files`.
2. Approuvez le certificat de signature si nécessaire.
3. Lancez `-SelfTest` sur chaque machine.
4. C'est un outil interactif, pas prévu pour des tâches planifiées.

---

## Dépannage

<details>
<summary><strong>« Déjà en cours d'exécution » sans fenêtre visible</strong></summary>

Un autre processus PowerShell tient encore l'outil, par exemple laissé par une ancienne version. Fermez vos consoles PowerShell, ou repérez-le avec `Get-Process powershell, pwsh`.
</details>

<details>
<summary><strong>L'outil ne démarre pas</strong></summary>

Lisez le message : un `Commands-FRENCH.psd1` absent ou invalide bloque le lancement. `-SelfTest` donne le détail.
</details>

<details>
<summary><strong>Une commande manque ou un avertissement apparaît au démarrage</strong></summary>

Le message nomme l'entrée rejetée et la raison.
</details>

<details>
<summary><strong>L'historique ne montre pas ce qu'une commande a affiché</strong></summary>

C'est voulu : chaque commande a sa console, sa sortie n'est pas capturée.
</details>

---

<sub>Toolbox-SystemCommands-FRENCH 2.7.2 : lanceur WinForms avec confirmations, historique et autotest.</sub>
