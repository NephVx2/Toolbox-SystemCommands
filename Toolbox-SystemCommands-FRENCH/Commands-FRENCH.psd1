# ==============================================================================
# Commands.psd1 - command catalog for Toolbox-SystemCommands.ps1 (schema 2)
# ==============================================================================
# PowerShell data file (restricted language: literals only, no code is executed
# when it is loaded). Must sit in the same folder as Toolbox-SystemCommands.ps1.
#
# Each command is a hashtable with these keys:
#   Id        Stable identifier (lowercase letters, digits, hyphens; unique). NEVER
#             change it once published: favorites are stored by Id. Optional for
#             personal catalogs (derived from the Label when missing).
#   Label     Text of the button. May be renamed freely; put the previous text in
#             OldLabels = @('old text') so saved favorites keep working.
#   Risk      ReadOnly    reads or reports only
#             Maintenance standard repair/maintenance action (no setting changed)
#             Modify      changes a setting or system state        -> Confirm required
#             Disruptive  interrupts the network/session, needs a reboot, or is
#                         irreversible                              -> Confirm required
#   Confirm   $true = Yes/No dialog before launching. Missing = $true (fail-safe).
#   Cmd       A native command line, cmd.exe syntax (sfc, dism, ipconfig...).
#             Do not use double quotes; use %SystemDrive% instead of C:.
#   Script    PowerShell source (Windows PowerShell 5.1 syntax: no ternary, no ??,
#             no && or ||). Stored as readable text in a single-quoted here-string;
#             the toolbox encodes it at launch, so no cmd.exe escaping is needed.
#             Exactly one of Cmd / Script per command.
#   Desc      Short description (shown in the bottom panel). Double-quoted: escape
#             a literal $ as `$ and a literal " as `".
#   Help      Optional long explanation (the ? button). Same quoting rules.
#
# Scripts run in a separate console as administrator. $env:TOOLBOX_REPORTS points
# to the Rapports_Maintenance folder chosen by the toolbox.
# ==============================================================================
@{
    SchemaVersion  = 2
    CatalogVersion = '2.7.2'
    Categories = @(
        @{
            Name = 'Intégrité système'
            Commands = @(
                @{ Id      = 'sys-sfc-scannow'
                   Label   = "SFC /scannow"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'sfc /scannow'
                   Desc    = "Vérifie l'intégrité de tous les fichiers système protégés et remplace automatiquement les versions corrompues par une copie saine (cache local). Durée : 10-20 min." }

                @{ Id      = 'sys-sfc-verifyonly'
                   Label   = "SFC /verifyonly"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'sfc /verifyonly'
                   Desc    = "Même vérification que /scannow mais sans rien réparer : plus rapide, utile pour un simple diagnostic avant d'agir." }

                @{ Id      = 'sys-dism-checkhealth'
                   Label   = "DISM CheckHealth"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /CheckHealth'
                   Desc    = "Contrôle rapide (quelques secondes) qui indique si l'image Windows (magasin de composants) est signalée comme corrompue, sans analyse approfondie." }

                @{ Id      = 'sys-dism-scanhealth'
                   Label   = "DISM ScanHealth"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /ScanHealth'
                   Desc    = "Analyse approfondie du magasin de composants Windows (WinSxS) pour détecter une corruption. Plus longue que CheckHealth (5-10 min), mais plus fiable." }

                @{ Id      = 'sys-dism-restorehealth'
                   Label   = "DISM RestoreHealth"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /RestoreHealth'
                   Desc    = "Répare le magasin de composants en téléchargeant des fichiers sains via Windows Update. À lancer si ScanHealth signale une corruption. Connexion Internet requise." }

                @{ Id      = 'sys-dism-startcomponentcleanup'
                   Label   = "DISM StartComponentCleanup"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /StartComponentCleanup'
                   Desc    = "Supprime les anciennes versions de composants (mises à jour remplacées, etc.) de WinSxS pour libérer de l'espace disque. Sans risque, ne touche pas aux composants actifs." }

                @{ Id      = 'sys-repair-windowsimage-restorehealth-ps'
                   Label   = "Repair-WindowsImage RestoreHealth (PS)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
Repair-WindowsImage -Online -RestoreHealth
'@
                   Desc    = "Équivalent PowerShell natif de DISM RestoreHealth. Même résultat, simplement une autre commande si vous préférez rester dans un contexte PowerShell." }

                @{ Id      = 'sys-full-integrity-pack-chkdsk-dism-sfc'
                   Label   = "Pack Intégrité complet (CHKDSK+DISM+SFC)"
                   OldLabels = @('Pack Integrite complet (CHKDSK+DISM+SFC)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Write-Host
Write-Host
Write-Host '=== CHKDSK disque système /scan ===' -ForegroundColor Cyan
chkdsk $env:SystemDrive /scan
Write-Host
Write-Host
Write-Host '=== DISM CheckHealth ===' -ForegroundColor Cyan
DISM /Online /Cleanup-Image /CheckHealth
Write-Host
Write-Host
Write-Host '=== DISM ScanHealth ===' -ForegroundColor Cyan
DISM /Online /Cleanup-Image /ScanHealth
Write-Host
Write-Host
Write-Host '=== SFC /verifyonly ===' -ForegroundColor Cyan
sfc /verifyonly
Write-Host
Write-Host
Write-Host 'Si CHKDSK, DISM ou SFC a signalé une anomalie ci-dessus : lancez DISM RestoreHealth (commande séparée du catalogue) si le magasin de composants est corrompu, puis SFC /scannow pour réparer les fichiers système.' -ForegroundColor Yellow
'@
                   Desc    = "Enchaîne 4 vérifications de pur diagnostic, sans réparation automatique : CHKDSK du disque système /scan, DISM CheckHealth, DISM ScanHealth puis SFC /verifyonly (vérifie les fichiers système SANS les modifier, contrairement à /scannow). Si l'une des 4 étapes signale une anomalie, un message jaune final rappelle la suite à donner (DISM RestoreHealth puis SFC /scannow, à lancer à la main avec leurs commandes du catalogue). Chaque étape est annoncée par un titre cyan précédé de 2 lignes vides. Durée : 10-20 min selon la machine."
                   Help    = "Ce pack est volontairement 100 % diagnostic : aucune des 4 étapes ne modifie le système, y compris SFC, lancé ici en /verifyonly (vérification) et non en /scannow (réparation).`n`nPourquoi /verifyonly : SFC /scannow puise dans le magasin de composants (WinSxS) pour remplacer les fichiers corrompus. Si ce magasin est lui-même corrompu (ce que DISM ScanHealth peut détecter juste avant), une réparation automatique risquerait de puiser dans une source non fiable, sans erreur visible. En restant en /verifyonly, ce risque n'existe plus : rien n'est réparé automatiquement. La réparation (DISM RestoreHealth puis SFC /scannow) reste une décision humaine, prise après lecture des résultats, avec les commandes séparées.`n`nCHKDSK, DISM et SFC sont les outils natifs de Windows (chkdsk.exe, dism.exe, sfc.exe) appelés directement : PowerShell ne sert qu'à l'affichage (titres cyan et 2 lignes vides entre les étapes, pour s'y retrouver dans le long défilement)." }

                @{ Id      = 'sys-existing-restore-points'
                   Label   = "Points de restauration existants"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try {
    $points = @(Get-ComputerRestorePoint -ErrorAction Stop)
    if ($points.Count -eq 0) {
        Write-Host 'Aucun point de restauration (la protection du système est peut-être désactivée sur le disque système, ou aucun point n''a encore été créé).' -ForegroundColor Yellow
    } else {
        # CreationTime is a WMI date string (yyyymmddHHMMSS.ffffff+offset): show it as a local date.
        $created = @{ Name = 'CreationTime'; Expression = {
            if ([string]$_.CreationTime -match '^(\d{14})\.\d{6}([+-])(\d{3})$') {
                $minutes = [int]$Matches[3]
                if ($Matches[2] -eq '+') { $minutes = -$minutes }
                $utc = [datetime]::ParseExact($Matches[1], 'yyyyMMddHHmmss', [cultureinfo]::InvariantCulture).AddMinutes($minutes)
                [datetime]::SpecifyKind($utc, 'Utc').ToLocalTime().ToString('yyyy-MM-dd HH:mm')
            } else { $_.CreationTime }
        } }
        $points | Select-Object SequenceNumber,Description,$created,RestorePointType | Format-Table -AutoSize
    }
} catch {
    Write-Host ('Lecture des points de restauration impossible : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Liste les points de restauration disponibles. Utile avant une opération risquée (CHKDSK /f, DISM RestoreHealth, reset Winsock/TCP-IP...) pour savoir si un retour arrière est possible. Affiche un message clair si la protection du système est désactivée sur le disque système, au lieu d'une erreur bloquante." }

                @{ Id      = 'sys-create-a-restore-point'
                   Label   = "Créer un point de restauration"
                   OldLabels = @('Creer un point de restauration')
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
try {
    $before = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Sort-Object SequenceNumber -Descending | Select-Object -First 1)
    $lastBefore = 0
    if ($before.Count -gt 0) { $lastBefore = [int]$before[0].SequenceNumber }
    Checkpoint-Computer -Description 'Toolbox_manual' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop -WarningAction SilentlyContinue
    $after = @(Get-ComputerRestorePoint -ErrorAction SilentlyContinue | Sort-Object SequenceNumber -Descending | Select-Object -First 1)
    $lastAfter = 0
    if ($after.Count -gt 0) { $lastAfter = [int]$after[0].SequenceNumber }
    if ($lastAfter -gt $lastBefore) {
        Write-Host ('Point de restauration créé (numéro ' + $lastAfter + ').') -ForegroundColor Green
    } else {
        Write-Host 'Aucun nouveau point créé : Windows en autorise un par 24 heures, ou la protection du système est désactivée. Vérifiez avec « Points de restauration existants ».' -ForegroundColor Yellow
    }
} catch {
    Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Crée un point de restauration avant une opération risquée. Non destructif, sans confirmation. À noter : Windows limite nativement la création à un point par 24 h (SystemRestorePointCreationFrequency) ; un nouvel appel dans ce délai est ignoré par Windows. La commande vérifie qu'un nouveau point est bien apparu et vous signale quand Windows l'a ignoré." }

                @{ Id      = 'sys-trustedinstaller-service-state'
                   Label   = "État du service TrustedInstaller"
                   OldLabels = @('Etat service TrustedInstaller')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$svc = Get-Service TrustedInstaller
Write-Host ('État actuel : ' + $svc.Status + ' - Type de démarrage : ' + $svc.StartType) -ForegroundColor Cyan
if ($svc.StartType -eq 'Manual' -and $svc.Status -eq 'Stopped') { Write-Host 'État normal : ce service démarre à la demande (SFC, DISM, Windows Update) puis s''arrête seul. Rester arrêté en dehors de ces opérations est attendu, pas une anomalie.' -ForegroundColor Green } elseif ($svc.StartType -eq 'Disabled') { Write-Host 'ANOMALIE : ce service est désactivé. SFC, DISM et Windows Update échoueront tant qu''il le reste.' -ForegroundColor Red } else { Write-Host 'État à examiner au cas par cas (voir le bouton ? pour les états possibles).' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie l'état du service TrustedInstaller (Programme d'installation pour les modules Windows), dont SFC, DISM et Windows Update dépendent pour modifier les fichiers système protégés. Indique clairement si l'état observé (arrêté/manuel) est normal ou anormal (service désactivé) : une bonne première vérification quand le Pack Intégrité ou une mise à jour échoue sans raison apparente."
                   Help    = "Le service TrustedInstaller (« Programme d'installation pour les modules Windows ») installe, modifie et supprime les composants protégés de Windows et applique les mises à jour : il détient l'accès en écriture aux fichiers système les plus sensibles, au-delà même d'un compte Administrateur.`n`nSon démarrage normal est « Manuel » et non « Automatique » : il ne tourne que le temps d'une opération SFC, DISM ou Windows Update, puis s'arrête seul. Un état « Arrêté » au repos est donc parfaitement normal, et même l'état attendu la plupart du temps.`n`nCe qui est anormal : un démarrage réglé sur « Désactivé ». SFC /scannow, DISM RestoreHealth et l'installation des mises à jour échouent alors avec des erreurs peu claires, sans lien visible avec ce service. Si un Pack Intégrité ou une mise à jour échoue sans raison, vérifiez d'abord cet état." }

                @{ Id      = 'sys-filtered-cbs-log-sfc-repairs'
                   Label   = "CBS.log filtré (réparations SFC)"
                   OldLabels = @('CBS.log filtre (reparations SFC)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$path = Join-Path $env:windir 'Logs\CBS\CBS.log'
if (Test-Path $path) { $lines = Select-String -Path $path -Pattern '\[SR\]' -ErrorAction SilentlyContinue; if ($lines) { $lines | Select-Object -Last 30 | ForEach-Object { Write-Host $_.Line } } else { Write-Host 'Aucune ligne [SR] dans CBS.log (aucune réparation SFC récente).' -ForegroundColor Green } } else { Write-Host 'Fichier CBS.log introuvable.' -ForegroundColor Yellow }
'@
                   Desc    = "Filtre le journal CBS.log (Component-Based Servicing) sur les lignes marquées [SR] (Servicing Repair), qui détaillent les fichiers que SFC a réparés ou tenté de réparer lors de sa dernière exécution : plus précis que le résultat global de « SFC /scannow ». Affiche les 30 dernières lignes correspondantes."
                   Help    = "CBS.log est le journal complet de la maintenance des composants Windows (SFC, DISM, mises à jour...) : un fichier qui grossit sans cesse, de plusieurs dizaines de Mo, avec des milliers de lignes sans rapport avec SFC. Le marqueur [SR] (Servicing Repair) isole les lignes du sous-système de réparation utilisé par SFC et montre précisément quel fichier a été identifié comme corrompu et si son remplacement a réussi, là où « SFC /scannow » ne donne qu'un total.`n`nÀ lancer juste après « SFC /scannow » ou « SFC /verifyonly » pour le détail complet, au lieu d'ouvrir à la main ce gros fichier. Aucune ligne [SR] signifie soit que SFC n'a jamais été lancé sur cette machine, soit qu'aucune corruption n'a été détectée." }

            )
        }
        @{
            Name = 'Disque'
            Commands = @(
                @{ Id      = 'disk-chkdsk-system-drive-read-only'
                   Label   = "CHKDSK disque système (lecture seule)"
                   OldLabels = @('CHKDSK C: (lecture seule)', "CHKDSK C: (read-only)")
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'chkdsk %SystemDrive%'
                   Desc    = "Analyse le système de fichiers du disque système SANS rien corriger et sans démonter le volume. Sans risque, s'exécute immédiatement."
                   Help    = "Utilise le moteur CHKDSK historique (présent depuis les débuts de Windows NT) : vérifie la structure de base du système de fichiers (enregistrements MFT, index de dossiers, descripteurs de sécurité) en trois étapes. Sans /f ni /scan, aucune correction n'est écrite, même si une erreur est détectée : diagnostic pur.`n`nDifférence avec « CHKDSK disque système /scan » juste en dessous : cette version n'utilise PAS le moteur de vérification « en ligne » (apparu avec Windows 8) et ne s'intègre pas à l'auto-réparation NTFS. Plus simple et plus rapide, mais moins approfondi : un contrôle de surface." }

                @{ Id      = 'disk-chkdsk-system-drive-scan'
                   Label   = "CHKDSK disque système /scan"
                   OldLabels = @('CHKDSK C: /scan', "CHKDSK C: /scan")
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'chkdsk %SystemDrive% /scan'
                   Desc    = "Analyse en ligne du volume (le disque reste utilisable) qui signale les erreurs trouvées, sans les corriger ni demander de redémarrage."
                   Help    = "Utilise le moteur de vérification « en ligne » apparu avec Windows 8/Server 2012, celui que Windows emploie en arrière-plan pour surveiller les volumes NTFS. Plus approfondi et plus moderne que CHKDSK classique, il s'intègre à l'auto-réparation NTFS.`n`nDifférence avec « CHKDSK disque système (lecture seule) » juste au-dessus : /scan est aujourd'hui le mode conseillé pour un diagnostic sérieux sans correction, sans les inconvénients de /f /r (ni démontage ni redémarrage).`n`nEn plus : les corruptions détectées sont notées dans une liste interne pour être corrigées plus tard. La suite logique serait « chkdsk <lecteur> /spotfix » (absent de ce catalogue), une correction ciblée qui ne demande qu'un très bref démontage, au lieu du long « CHKDSK disque système /f /r (au redémarrage) »." }

                @{ Id      = 'disk-chkdsk-system-drive-f-r-on-reboot'
                   Label   = "CHKDSK disque système /f /r (au redémarrage)"
                   OldLabels = @('CHKDSK C: /f /r (au reboot)', "CHKDSK C: /f /r (on reboot)")
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'chkdsk %SystemDrive% /f /r'
                   Desc    = "ATTENTION : planifie une vérification complète AVEC réparation du disque (secteurs défectueux compris) au PROCHAIN REDÉMARRAGE. Le PC redémarrera en mode texte et l'opération peut durer de 30 min à plusieurs heures selon la taille du disque."
                   Help    = "Ce que fait la commande : /f vérifie et corrige les erreurs du système de fichiers (entrées corrompues, index incohérents) ; /r fait tout ce que fait /f PLUS une analyse physique de chaque secteur pour repérer les secteurs défectueux et déplacer les données touchées. Le disque système étant utilisé par Windows, l'opération ne peut pas se faire à chaud : elle est planifiée (BootExecute) et se déclenche au prochain redémarrage, avant le chargement de Windows.`n`nConcrètement : le PC redémarre en mode texte, affiche un pourcentage par étape (4 à 5 étapes), et la machine est INUTILISABLE pendant toute la durée : de quelques minutes sur un petit SSD sain à plusieurs heures sur un gros disque.`n`nSi vous changez d'avis : au début du redémarrage, Windows affiche un compte à rebours de quelques secondes pendant lequel une touche annule l'opération. Une fois l'analyse commencée, laissez-la finir plutôt que de forcer l'arrêt (risque d'aggraver une corruption en cours de réparation)." }

                @{ Id      = 'disk-fsutil-dirty-query-system-drive'
                   Label   = "fsutil dirty query (disque système)"
                   OldLabels = @('fsutil dirty query C:', "fsutil dirty query C:")
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'fsutil dirty query %SystemDrive%'
                   Desc    = "Indique si le volume système est marqué « dirty », c'est-à-dire qu'un CHKDSK est déjà prévu au prochain démarrage. Pratique à vérifier avant de relancer /f /r." }

                @{ Id      = 'disk-optimize-volume-retrim-ssd'
                   Label   = "Optimize-Volume ReTrim (SSD)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
$letter = $env:SystemDrive.TrimEnd(':')
Optimize-Volume -DriveLetter $letter -ReTrim -Verbose
'@
                   Desc    = "Envoie la commande TRIM au SSD pour lui signaler les blocs libres à effacer en interne (maintient les performances dans la durée). Pour un SSD, pas pour un disque dur." }

                @{ Id      = 'disk-optimize-volume-defrag-hdd'
                   Label   = "Optimize-Volume Defrag (HDD)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
try { $letter = (Read-Host -Prompt 'Lettre du lecteur à défragmenter (par ex. D, sans les deux-points)').Trim().TrimEnd(':'); $mediaType = (Get-Partition -DriveLetter $letter -ErrorAction Stop | Get-Disk | Get-PhysicalDisk).MediaType; if ($mediaType -eq 'HDD') { Write-Host ($letter + ' : détecté comme HDD, défragmentation en cours...') -ForegroundColor Green; Optimize-Volume -DriveLetter $letter -Defrag -Verbose } else { Write-Host ($letter + ' : détecté comme ' + $mediaType + ' - défragmentation refusée par sécurité. Seul un HDD confirmé est accepté ; pour un SSD, utilisez la commande ReTrim.') -ForegroundColor Red } } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Demande la lettre du lecteur à défragmenter, vérifie son type réel (SSD/HDD/Unspecified) avec Get-PhysicalDisk et refuse de défragmenter s'il ne s'agit pas d'un HDD confirmé : protection contre la défragmentation accidentelle d'un SSD, sans bénéfice et qui use inutilement ses cycles d'écriture. Durée variable selon la taille et la fragmentation (de quelques minutes à plus d'une heure)."
                   Help    = "Le type de support est déterminé par la chaîne Get-Partition -> Get-Disk -> Get-PhysicalDisk, qui lit la propriété MediaType du disque physique derrière la lettre choisie.`n`nTrois cas :`n- HDD : la défragmentation s'exécute normalement.`n- SSD : refusée ; utilisez plutôt « Optimize-Volume ReTrim (SSD) ».`n- Unspecified : refusée par prudence. Cet état apparaît parfois sur des disques externes/USB dont Windows ne peut déterminer le type ; vérifiez à la main (Gestion des disques, fiche du fabricant) avant de forcer.`n`nUne lettre de lecteur inexistante affiche un message d'erreur clair." }

                @{ Id      = 'disk-smart-status-of-disks'
                   Label   = "État SMART des disques"
                   OldLabels = @('Etat SMART des disques')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_DiskDrive | Select-Object Model,Status,Size | Format-Table -AutoSize
'@
                   Desc    = "Affiche le modèle, la taille et l'état SMART de chaque disque physique (« OK » si sain). Une première alerte simple pour un disque en fin de vie. (Remplace wmic, retiré par défaut depuis Windows 11 24H2)." }

                @{ Id      = 'disk-detailed-disk-status'
                   Label   = "État détaillé des disques"
                   OldLabels = @('Etat disques detaille')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-PhysicalDisk | Select-Object FriendlyName,MediaType,Size,HealthStatus,OperationalStatus | Format-Table -AutoSize
'@
                   Desc    = "Vue plus complète que le simple état SMART : type de support (SSD/HDD détecté automatiquement), taille et surtout HealthStatus + OperationalStatus, qui distinguent un disque dégradé mais fonctionnel d'un disque en panne." }

                @{ Id      = 'disk-real-time-disk-latency'
                   Label   = "Latence disque en temps réel"
                   OldLabels = @('Latence disque en temps reel')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk | Where-Object { $_.Name -eq '_Total' } | Select-Object Name,AvgDisksecPerTransfer,AvgDiskQueueLength,PercentDiskTime | Format-List
'@
                   Desc    = "Mesure instantanée des performances disque sous la charge actuelle (et non la santé SMART, voir « État détaillé des disques ») : AvgDisksecPerTransfer = latence moyenne par opération (un SSD sain est généralement bien sous 0,005 s), AvgDiskQueueLength = opérations en attente (proche de 0-1 = sain), PercentDiskTime = % du temps où le disque est occupé. Utilise une classe WMI (noms de propriétés fixes en anglais) au lieu de Get-Counter, dont les chemins de compteurs sont traduits et échoueraient sur un Windows français." }

                @{ Id      = 'disk-check-active-trim-support'
                   Label   = "Vérifier que le TRIM est actif"
                   OldLabels = @('Verifier support TRIM actif')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$output = @(fsutil behavior query DisableDeleteNotify)
$found = $false
foreach ($line in $output) {
    if ($line -match '(\S+) DisableDeleteNotify\s*=\s*(\d)') {
        $found = $true
        $fs = $Matches[1]
        $value = $Matches[2]
        $state = if ($value -eq '0') { 'TRIM actif (Windows signale au SSD les blocs à effacer)' } else { 'TRIM DÉSACTIVÉ (déconseillé sur un SSD)' }
        Write-Host ($fs + ' : ' + $state)
    }
}
if (-not $found) {
    Write-Host 'Sortie de fsutil non interprétable. Sortie brute :' -ForegroundColor Yellow
    $output | ForEach-Object { Write-Host $_ }
}
'@
                   Desc    = "Vérifie que le TRIM est actif au niveau du système (NTFS et ReFS séparément) : Windows signale-t-il en continu au SSD les blocs supprimés à effacer, en arrière-plan, et non en une passe ponctuelle comme « Optimize-Volume ReTrim (SSD) » juste au-dessus. Traduit les valeurs 0/1 de fsutil, dont le sens est contre-intuitif (0 = actif, 1 = désactivé)."
                   Help    = "Le nom du paramètre fsutil (DisableDeleteNotify) est trompeur : 0 signifie que la désactivation n'est PAS appliquée, donc que les notifications de suppression (TRIM) sont bien envoyées au SSD ; 1 signifie que le TRIM est désactivé. La commande traduit directement en « actif »/« DÉSACTIVÉ ».`n`nDifférence avec « Optimize-Volume ReTrim (SSD) » juste au-dessus : ReTrim lance une passe manuelle et ponctuelle sur un lecteur. Ici on vérifie le comportement permanent : Windows envoie-t-il ces notifications à chaque suppression de fichier, sans action de votre part ? Les deux sont complémentaires : un TRIM système actif rend le ReTrim moins nécessaire, mais une passe reste utile après une grosse suppression ou la restauration d'une image disque.`n`nSur un SSD standard (SATA ou NVMe), le TRIM est normalement actif par défaut : « DÉSACTIVÉ » indiquerait une modification antérieure, à la main ou par un logiciel tiers." }

                @{ Id      = 'disk-disk-error-history-ids-7-11-51'
                   Label   = "Historique des erreurs disque (IDs 7/11/51)"
                   OldLabels = @('Historique erreurs disque (IDs 7/11/51)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='disk'; Id=7,11,51} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,@{N='Type';E={switch($_.Id){7{'ID 7 - Secteur défectueux détecté'} 11{'ID 11 - Erreur signalée par le contrôleur disque'} 51{'ID 51 - Erreur de lecture ou d''écriture (fichier d''échange ou fichier normal)'} default{'ID ' + $_.Id}}}},Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'Aucune erreur disque (ID 7/11/51) dans le journal Système (bon signe).' -ForegroundColor Green } else { Write-Host ('Lecture du journal impossible : ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Liste les 10 dernières erreurs disque de bas niveau (IDs 7, 11, 51, source « disk ») du journal Système : secteurs défectueux, erreurs du contrôleur, échecs de lecture/écriture. Un signal précoce distinct de l'état SMART global (« État SMART des disques ») : SMART peut encore afficher OK alors que ces événements s'accumulent déjà. Message clair si aucune erreur n'est trouvée, au lieu d'une erreur bloquante."
                   Help    = "Ces trois identifiants comptent parmi les erreurs disque les plus anciennes et les plus fiables de Windows, bien avant que les outils modernes n'exposent SMART :`n`n- ID 7 : le pilote a détecté un secteur défectueux pendant une lecture ou une écriture. Un événement isolé peut arriver sur un disque sain (secteur réalloué automatiquement) ; des répétitions rapprochées indiquent une vraie dégradation physique.`n`n- ID 11 : erreur signalée par le contrôleur (erreur d'E/S générique) : câble ou connexion, alimentation instable ou contrôleur SATA/NVMe, pas forcément le disque.`n`n- ID 51 : erreur lors d'une opération de pagination ou sur un fichier ; possible sur un disque en fin de vie, mais aussi après un arrêt brutal pendant une écriture.`n`nAucun de ces événements isolé n'est alarmant : c'est leur FRÉQUENCE et leur RÉPÉTITION sur plusieurs jours qui comptent, comme pour l'« Historique des arrêts/redémarrages inattendus ». En cas de doute, croisez avec « État SMART des disques » et « État détaillé des disques » (HealthStatus/OperationalStatus)." }

            )
        }
        @{
            Name = 'Réseau'
            Commands = @(
                @{ Id      = 'net-flush-dns'
                   Label   = "Flush DNS"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'ipconfig /flushdns'
                   Desc    = "Vide le cache DNS local. Utile après un changement de serveur DNS (service de filtrage DNS, par exemple) ou en cas de résolution de noms erronée ou périmée." }

                @{ Id      = 'net-show-full-ip-config'
                   Label   = "Afficher la config IP complète"
                   OldLabels = @('Afficher config IP complete')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'ipconfig /all'
                   Desc    = "Affiche la configuration réseau détaillée de toutes les interfaces : adresses IP, passerelle, serveurs DNS, adresses MAC, bail DHCP." }

                @{ Id      = 'net-reset-winsock'
                   Label   = "Reset Winsock"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'netsh winsock reset'
                   Desc    = "ATTENTION : réinitialise la pile Winsock (catalogue des protocoles réseau). À utiliser en cas de problèmes de connectivité persistants. NÉCESSITE UN REDÉMARRAGE pour prendre effet."
                   Help    = "Le catalogue Winsock est la liste ordonnée des « fournisseurs de services » (LSP) que Windows utilise pour chaque connexion : la couche juste au-dessus de la carte réseau. Certains logiciels (VPN, antivirus avec « bouclier réseau », contrôle parental) s'insèrent dans cette chaîne, et un LSP mal désinstallé ou corrompu peut couper TOUTE la connectivité, même si la carte fonctionne.`n`nLa commande reconstruit ce catalogue dans son état par défaut et retire tous les LSP tiers.`n`nConcrètement : si vous utilisez un VPN, un antivirus avec filtrage réseau ou un logiciel qui s'accroche à la pile réseau, il faudra probablement le réinstaller ou le réactiver. Ne répare PAS un problème matériel (carte, câble, pilote) ni de box : seulement cette couche logicielle de Windows." }

                @{ Id      = 'net-reset-tcp-ip-stack'
                   Label   = "Reset de la pile TCP/IP"
                   OldLabels = @('Reset pile TCP/IP')
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'netsh int ip reset'
                   Desc    = "ATTENTION : réinitialise complètement la configuration TCP/IP à son état par défaut (équivaut à réinstaller la pile réseau). À utiliser en dernier recours. NÉCESSITE UN REDÉMARRAGE."
                   Help    = "Différent de « Reset Winsock » (qui vise le catalogue LSP) : ici on réinitialise le protocole TCP/IP lui-même, le mécanisme qui découpe et achemine les données. Une couche plus profonde.`n`nConcrètement : toute configuration réseau personnalisée (IP fixe, serveurs DNS manuels, passerelle, réglages avancés) est effacée et revient à la configuration automatique (DHCP). Une IP fixe ou un DNS tiers configuré à la main devront être ressaisis. Aucun effet sur le matériel (carte, pilote).`n`nÀ n'utiliser que si « Reset Winsock » n'a pas suffi : c'est un outil plus radical." }

                @{ Id      = 'net-renew-ip-lease'
                   Label   = "Renouveler bail IP"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'ipconfig /release & ipconfig /renew'
                   Desc    = "Libère puis redemande une adresse IP au serveur DHCP. Utile si l'IP actuelle semble en conflit ou périmée. ATTENTION : la connexion réseau est coupée quelques secondes ; le renouvellement est toujours tenté, même si la libération signale une erreur." }

                @{ Id      = 'net-active-connections-netstat'
                   Label   = "Connexions actives (netstat)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'netstat -ano'
                   Desc    = "Liste toutes les connexions réseau actives avec le PID du processus associé. Utile pour identifier ce qui communique sur le réseau." }

                @{ Id      = 'net-arp-table'
                   Label   = "Table ARP"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'arp -a'
                   Desc    = "Affiche la table de correspondance IP <-> adresse MAC des appareils contactés récemment sur le réseau local." }

                @{ Id      = 'net-dns-configured-per-interface'
                   Label   = "DNS configuré par interface"
                   OldLabels = @('DNS configure par interface')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-DnsClientServerAddress | Format-Table -AutoSize
'@
                   Desc    = "Affiche le ou les serveurs DNS déclarés sur chaque interface réseau. Utile pour un diagnostic général ; ne détecte pas l'interception transparente par un logiciel de filtrage DNS qui redirige le trafic à un niveau plus bas." }

                @{ Id      = 'net-network-adapter-status'
                   Label   = "État des adaptateurs réseau"
                   OldLabels = @('Etat des adaptateurs reseau')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetAdapter | Format-Table -AutoSize
'@
                   Desc    = "Liste les interfaces réseau avec leur état (Up/Down) et leur débit de liaison." }

                @{ Id      = 'net-current-dns-cache'
                   Label   = "Cache DNS actuel"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'ipconfig /displaydns'
                   Desc    = "Affiche le contenu actuel du cache DNS local, entrée par entrée, avant de décider de le vider avec Flush DNS. Utile pour repérer une entrée périmée ou erronée." }

                @{ Id      = 'net-saved-wi-fi-networks'
                   Label   = "Réseaux Wi-Fi enregistrés"
                   OldLabels = @('Reseaux Wifi enregistres')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'netsh wlan show profiles'
                   Desc    = "Liste les profils Wi-Fi enregistrés sur la machine, sans afficher les mots de passe (il faudrait l'option explicite « key=clear », absente ici par sécurité). Renvoie une erreur normale si le service Wi-Fi (wlansvc) est désactivé ou s'il n'y a pas d'adaptateur sans fil." }

                @{ Id      = 'net-current-wi-fi-speed'
                   Label   = "Vitesse Wi-Fi actuelle"
                   OldLabels = @('Vitesse Wifi actuelle')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'netsh wlan show interfaces'
                   Desc    = "Affiche l'état de la connexion Wi-Fi active : signal, bande (2,4/5 GHz), débit actuel. Complète « Réseaux Wi-Fi enregistrés » (qui liste les profils connus, pas la connexion en cours). Message d'erreur normal sans interface sans fil active." }

                @{ Id      = 'net-public-ip-address'
                   Label   = "Adresse IP publique"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$ip = ((curl.exe -s -m 10 https://api.ipify.org) | Out-String).Trim()
if ($LASTEXITCODE -eq 0 -and $ip -match '^[0-9a-fA-F:.]+$') {
    Write-Host ('Adresse IP publique : ' + $ip) -ForegroundColor Cyan
} else {
    Write-Host 'Impossible d''obtenir l''adresse IP publique (pas d''Internet, ou pas de réponse du service en 10 secondes).' -ForegroundColor Red
}
'@
                   Desc    = "Affiche l'adresse IP publique actuelle de la machine, par une requête HTTPS au service tiers api.ipify.org (requête externe : ce service voit votre adresse IP). Utile après un changement de réseau ou de VPN pour confirmer avec quelle IP vous sortez réellement." }

                @{ Id      = 'net-multi-level-connectivity-diagnostic'
                   Label   = "Diagnostic de connectivité multi-niveaux"
                   OldLabels = @('Diagnostic connectivite multi-niveaux')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$gateway = (Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1 -ExpandProperty NextHop)
if (-not $gateway) { $gateway = 'introuvable' }
$targets = @(
    @{ Name = 'Passerelle locale (ping)';         Address = $gateway;             Port = 0 },
    @{ Name = 'DNS public 1.1.1.1 (ping)';    Address = '1.1.1.1';            Port = 0 },
    @{ Name = 'DNS public 1.1.1.1 (TCP 443)'; Address = '1.1.1.1';            Port = 443 },
    @{ Name = 'Site externe (TCP 443)';      Address = 'www.microsoft.com';  Port = 443 }
)
$results = foreach ($t in $targets) {
    $reachable = $false
    if ($t.Address -ne 'introuvable') {
        if ($t.Port -gt 0) {
            $reachable = [bool](Test-NetConnection -ComputerName $t.Address -Port $t.Port -InformationLevel Quiet -WarningAction SilentlyContinue)
        } else {
            $reachable = [bool](Test-NetConnection -ComputerName $t.Address -InformationLevel Quiet -WarningAction SilentlyContinue)
        }
    }
    [PSCustomObject]@{ Target = $t.Name; Host = $t.Address; Reachable = $reachable }
}
$dnsOk = $false
try {
    $null = Resolve-DnsName -Name 'www.microsoft.com' -Type A -DnsOnly -ErrorAction Stop
    $dnsOk = $true
} catch { }
$results += [PSCustomObject]@{ Target = 'Résolution DNS'; Host = 'www.microsoft.com'; Reachable = $dnsOk }
$results | Format-Table -AutoSize
'@
                   Desc    = "Teste plusieurs niveaux (passerelle locale, DNS public 1.1.1.1 par ping et par TCP 443, un site externe en TCP 443 et la résolution de noms) pour localiser vite l'origine d'une coupure : passerelle injoignable = problème local (Wi-Fi/câble/carte réseau), passerelle OK mais 1.1.1.1 injoignable = problème côté fournisseur ou box, 1.1.1.1 OK mais site externe ou résolution DNS en échec = problème de DNS ou de filtrage plutôt que coupure générale. Certains routeurs et pare-feu bloquent le ping : les tests TCP 443 sont les plus fiables."
                   Help    = "Ce diagnostic teste la chaîne de connexion couche par couche :`n`n1. Passerelle locale (lue dans la table de routage) : injoignable, le problème est avant même de sortir du réseau local (carte, câble, Wi-Fi, box éteinte ou en panne).`n`n2. 1.1.1.1 (DNS public de Cloudflare, testé par son IP, sans résolution de noms) : si la passerelle répond mais pas cette cible, le problème est chez le fournisseur ou entre la box et Internet.`n`n3. www.microsoft.com (cible testée par son nom, donc avec résolution DNS) : si 1.1.1.1 répond mais pas celle-ci, le problème vient probablement de la résolution DNS (serveur en panne, filtrage trop agressif, cache corrompu) ; croisez avec « Voir le cache DNS actuel » et « Flush DNS ».`n`nUne passerelle « introuvable » signifie qu'aucune route par défaut n'existe (carte désactivée, aucune interface connectée) : ce n'est pas une erreur de la commande." }

                @{ Id      = 'net-tcp-connections-with-process'
                   Label   = "Connexions TCP avec processus"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetTCPConnection -State Established,Listen -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,State,@{N='Process';E={(Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName}},OwningProcess | Sort-Object State,Process | Format-Table -AutoSize
'@
                   Desc    = "Équivalent de « netstat » pour les connexions actives, avec le nom du processus déjà résolu dans une colonne (Process) au lieu d'un simple PID à chercher dans le Gestionnaire des tâches. Limité aux connexions établies et en écoute (Established/Listen), pour éviter le bruit des connexions transitoires (TimeWait, CloseWait)."
                   Help    = "Get-NetTCPConnection est le remplaçant PowerShell natif de netstat, avec un avantage exploité ici : chaque connexion donne directement son PID (OwningProcess), traduit en nom de processus par Get-Process, alors que netstat -ano n'affiche que le PID.`n`nLe filtre sur les états Established (connexion active) et Listen (port en écoute) exclut les états transitoires (TimeWait, CloseWait), des connexions en cours de fermeture qui ajoutent surtout du bruit.`n`nUtile pour voir vite quel logiciel a ouvert quel port, en cas de conflit de port ou de comportement réseau suspect." }

                @{ Id      = 'net-mtu-of-network-interfaces'
                   Label   = "MTU des interfaces réseau"
                   OldLabels = @('MTU des interfaces reseau')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetIPInterface -ErrorAction SilentlyContinue | Where-Object ConnectionState -eq 'Connected' | Select-Object InterfaceAlias,AddressFamily,NlMtu,ConnectionState | Sort-Object InterfaceAlias | Format-Table -AutoSize
'@
                   Desc    = "Affiche la taille MTU (Maximum Transmission Unit) configurée sur chaque interface connectée, en IPv4 et IPv6. Utile pour des symptômes précis : pages web chargées partiellement, VPN instable ou transferts qui échouent sur les gros paquets alors que les petites requêtes passent."
                   Help    = "La MTU définit la taille maximale (en octets) d'un paquet sur une interface avant qu'il soit fragmenté. La valeur standard Ethernet est 1500 ; une autre valeur n'est pas forcément anormale (VPN, adaptateurs virtuels, ancienne configuration manuelle).`n`nConcrètement, avec une MTU mal adaptée sur le chemin (surtout avec un tunnel VPN, qui ajoute sa propre encapsulation) : les petits paquets (DNS, début de connexion) passent, mais les gros (images, transferts, vidéo) échouent ou se bloquent : un symptôme caractéristique.`n`nÀ croiser avec le « Diagnostic de connectivité multi-niveaux » : si la connexion fonctionne mais que certains usages à gros volumes échouent, la MTU est une piste pertinente." }

                @{ Id      = 'net-hosts-file-content'
                   Label   = "Contenu du fichier hosts"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $p = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'; if (Test-Path $p) { $lines = @(Get-Content -Path $p); $active = @($lines | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') }); Write-Host ('Fichier : ' + $p) -ForegroundColor Cyan; Write-Host ('Lignes actives (hors commentaires et vides) : ' + $active.Count) -ForegroundColor Cyan; Write-Host '---' -ForegroundColor Gray; $lines | ForEach-Object { Write-Host $_ } } else { Write-Host 'Fichier hosts introuvable.' -ForegroundColor Red } } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Affiche le contenu complet du fichier hosts (C:\Windows\System32\drivers\etc\hosts) avec, en résumé, le nombre de lignes actives (hors commentaires et lignes vides). Permet de vérifier vite qu'aucune entrée n'a été ajoutée, modifiée ou retirée."
                   Help    = "Le fichier hosts est une table de correspondance nom de domaine -> adresse IP, consultée par Windows avant toute requête DNS : une entrée présente court-circuite la résolution normale pour ce domaine. C'est une technique de blocage courante (publicité, pistage, télémétrie), indépendante du navigateur, mais facile à oublier ou à désynchroniser entre plusieurs machines.`n`nSur une installation propre, le fichier ne contient que des commentaires (préfixés par #). Deux signaux à surveiller : un nombre de lignes actives anormalement élevé, ou au contraire nul si un blocage est censé être en place.`n`nLecture seule : le fichier n'est pas modifié. Toute correction se fait à la main (avec les droits administrateur)." }

            )
        }
        @{
            Name = 'Windows Update'
            Commands = @(
                @{ Id      = 'wu-reset-wu-components'
                   Label   = "Reset des composants WU"
                   OldLabels = @('Reset composants WU')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$names = 'wuauserv','bits'
$folder = Join-Path $env:windir 'SoftwareDistribution'
$ok = $true
$wasRunning = @{}
Write-Host 'Lecture de l''état des services Windows Update...' -ForegroundColor Cyan
foreach ($name in $names) {
    try {
        $svc = Get-Service -Name $name -ErrorAction Stop
        $wasRunning[$name] = ($svc.Status -eq 'Running')
        Write-Host ($name + ' : ' + $svc.Status + ' / démarrage ' + $svc.StartType) -ForegroundColor Gray
    } catch {
        Write-Host ($name + ' : lecture du service impossible - ' + $_.Exception.Message) -ForegroundColor Red
        $wasRunning[$name] = $false
        $ok = $false
    }
}
if ($ok) {
    foreach ($name in $names) {
        if (-not $wasRunning[$name]) { continue }
        try {
            Stop-Service -Name $name -Force -ErrorAction Stop
        } catch {
            Write-Host ($name + ' : arrêt impossible - ' + $_.Exception.Message) -ForegroundColor Red
            $ok = $false
        }
    }
}
try {
    if (-not $ok) {
        Write-Host 'Dossier de cache non modifié : les services n''ont pas pu être gérés sans risque.' -ForegroundColor Yellow
    } elseif (Test-Path -LiteralPath $folder) {
        $backup = $folder + '.bak'
        if (Test-Path -LiteralPath $backup) { $backup = $folder + '.bak-' + (Get-Date -Format 'yyyyMMdd-HHmmss') }
        $candidate = $backup
        $suffix = 2
        while (Test-Path -LiteralPath $candidate) { $candidate = $backup + '-' + $suffix; $suffix++ }
        $backup = $candidate
        Rename-Item -LiteralPath $folder -NewName (Split-Path -Leaf $backup) -ErrorAction Stop
        Write-Host ('Cache des mises à jour renommé en ' + (Split-Path -Leaf $backup)) -ForegroundColor Green
    } else {
        Write-Host 'Dossier SoftwareDistribution introuvable : rien à renommer.' -ForegroundColor Yellow
    }
} catch {
    Write-Host ('Échec du renommage : ' + $_.Exception.Message) -ForegroundColor Red
    $ok = $false
} finally {
    foreach ($name in $names) {
        if (-not $wasRunning[$name]) {
            Write-Host ($name + ' : arrêté auparavant, laissé ainsi.') -ForegroundColor Gray
            continue
        }
        try {
            Start-Service -Name $name -ErrorAction Stop
            Write-Host ($name + ' : redémarré') -ForegroundColor Green
        } catch {
            Write-Host ($name + ' : redémarrage impossible - ' + $_.Exception.Message) -ForegroundColor Red
            $ok = $false
        }
    }
}
if ($ok) {
    Write-Host 'Réinitialisation des composants Windows Update terminée.' -ForegroundColor Green
} else {
    Write-Host 'Réinitialisation incomplète : voir les messages ci-dessus.' -ForegroundColor Yellow
}
'@
                   Desc    = "ATTENTION : arrête les services Windows Update, renomme le dossier du cache (il sera recréé vide) puis redémarre les services. Résout la plupart des blocages de Windows Update, mais efface l'historique des téléchargements en cours. Si un dossier SoftwareDistribution.bak existe déjà, l'ancien cache est renommé avec un horodatage ; les services qui tournaient sont toujours redémarrés à la fin (ceux qui étaient arrêtés le restent) et le résultat de chaque étape est affiché."
                   Help    = "Le dossier SoftwareDistribution est le cache local de Windows Update : fichiers déjà téléchargés (en tout ou partie) et métadonnées. Il est souvent à l'origine d'un Windows Update bloqué ou en boucle : un fichier corrompu bloque la suite.`n`nÉtape par étape : arrêt des services wuauserv (Windows Update) et bits (transfert en arrière-plan), renommage du dossier en .bak (il n'est PAS supprimé), puis redémarrage des services ; Windows recrée alors un dossier vide.`n`nConcrètement : une mise à jour en cours de téléchargement repart de zéro. Les mises à jour déjà installées ne sont pas affectées. L'ancien dossier .bak reste sur le disque : supprimez-le à la main une fois que tout fonctionne, sinon il s'accumule à chaque utilisation." }

                @{ Id      = 'wu-analyze-the-component-store'
                   Label   = "Analyser le magasin de composants"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'DISM /Online /Cleanup-Image /AnalyzeComponentStore'
                   Desc    = "Analyse le dossier WinSxS et indique si un nettoyage (StartComponentCleanup) est conseillé, avec l'espace récupérable estimé." }

                @{ Id      = 'wu-force-a-windows-update-scan'
                   Label   = "Forcer un scan Windows Update"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'UsoClient StartScan'
                   Desc    = "Lance immédiatement une recherche de mises à jour, sans toucher aux services ni au cache. Plus léger qu'un reset complet." }

                @{ Id      = 'wu-reset-microsoft-store'
                   Label   = "Reset Microsoft Store"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Cmd     = 'wsreset.exe'
                   Desc    = "Vide le cache du Microsoft Store (aucune fenêtre n'apparaît, l'application se ferme puis se rouvre après quelques secondes). Résout les blocages de téléchargement ou de mise à jour d'applications du Store." }

                @{ Id      = 'wu-last-installed-updates'
                   Label   = "Dernières mises à jour installées"
                   OldLabels = @('Dernieres mises a jour installees')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 10 | Format-Table -AutoSize
'@
                   Desc    = "Liste les 10 dernières mises à jour Windows installées avec leur date. Pratique pour voir ce qui a changé juste avant l'apparition d'un problème." }

                @{ Id      = 'wu-windows-update-registry-values'
                   Label   = "Commande Regedit Windows Update"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$key = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
if (Test-Path $key) { Get-ItemProperty $key | Format-List * } else { Write-Host 'Clé de stratégie Windows Update absente (aucune stratégie appliquée).' -ForegroundColor Yellow }
'@
                   Desc    = "Affiche toutes les valeurs de registre de la clé de stratégie Windows Update, pour vérifier qu'un changement (GPO, script, réglage manuel) est bien actif. Message clair si la clé n'existe pas (aucune stratégie appliquée), au lieu d'une erreur bloquante." }

                @{ Id      = 'wu-windows-update-error-history'
                   Label   = "Historique des erreurs Windows Update"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-WindowsUpdateClient/Operational';Level=2} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Id,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'Aucune erreur Windows Update dans le journal.' -ForegroundColor Green } else { Write-Host ('Lecture du journal impossible : ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Liste les 10 dernières erreurs (niveau Erreur uniquement) du journal Windows Update, avec leur message complet. Complète « Dernières mises à jour installées » : l'une dit ce qui a réussi, l'autre ce qui a échoué et pourquoi. Message clair si aucune erreur n'est trouvée, au lieu d'une erreur sur un journal vide." }

                @{ Id      = 'wu-softwaredistribution-cache-size'
                   Label   = "Taille du cache SoftwareDistribution"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$folder = Join-Path $env:windir 'SoftwareDistribution'
if (Test-Path -LiteralPath $folder) {
    $size = (Get-ChildItem -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    $sizeMb = [math]::Round($size / 1MB, 1)
    Write-Host ('Cache SoftwareDistribution actuel : ' + $sizeMb + ' Mo') -ForegroundColor Cyan
} else {
    Write-Host 'Dossier SoftwareDistribution introuvable.' -ForegroundColor Yellow
}
$backups = @(Get-ChildItem -LiteralPath $env:windir -Directory -Filter 'SoftwareDistribution.bak*' -ErrorAction SilentlyContinue)
foreach ($backup in $backups) {
    $backupSize = (Get-ChildItem -LiteralPath $backup.FullName -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    $backupSizeMb = [math]::Round($backupSize / 1MB, 1)
    Write-Host ('Ancien dossier ' + $backup.Name + ' trouvé : ' + $backupSizeMb + ' Mo - laissé par une réinitialisation précédente des composants WU, supprimable à la main si tout fonctionne depuis') -ForegroundColor Yellow
}
'@
                   Desc    = "Calcule la taille actuelle du cache SoftwareDistribution (fichiers de mise à jour déjà téléchargés, en tout ou partie, et métadonnées) et signale un éventuel ancien dossier .bak (laissé par un précédent « Reset des composants WU »). Utile avant un reset pour savoir ce qui serait perdu, et pour repérer un dossier .bak oublié qui occupe de la place."
                   Help    = "SoftwareDistribution peut légitimement peser plusieurs Go, surtout après une grosse mise à jour de version (comme 24H2). Une grande taille n'est donc pas forcément un problème : c'est une information avant de décider de lancer « Reset des composants WU » (qui renomme ce dossier et oblige Windows à tout retélécharger).`n`nLa seconde partie vérifie l'existence de SoftwareDistribution.bak, le nom que « Reset des composants WU » donne à l'ancien dossier. Ce .bak n'est jamais nettoyé automatiquement et peut s'accumuler si vous ne le supprimez pas de temps en temps." }

                @{ Id      = 'wu-restart-pending-required'
                   Label   = "Redémarrage en attente requis ?"
                   OldLabels = @('Redemarrage en attente requis ?')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$patterns = @()
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $patterns += 'Composants Windows (CBS) en attente de finalisation' }
if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $patterns += 'Windows Update demande un redémarrage' }
$pfro = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name PendingFileRenameOperations -ErrorAction SilentlyContinue
if ($pfro -and $pfro.PendingFileRenameOperations) { $patterns += 'Renommages de fichiers en attente (PendingFileRenameOperations)' }
if ($patterns.Count -gt 0) { Write-Host 'Redémarrage requis : OUI' -ForegroundColor Red; foreach ($m in $patterns) { Write-Host ('  - ' + $m) -ForegroundColor Yellow } } else { Write-Host 'Redémarrage requis : NON (aucun indicateur d''attente)' -ForegroundColor Green }
'@
                   Desc    = "Vérifie d'un coup d'œil si la machine attend un redémarrage pour finaliser des changements, en croisant trois indicateurs : composants Windows (CBS) en attente, redémarrage demandé par Windows Update, et renommages de fichiers en attente (PendingFileRenameOperations, utilisé aussi par les installeurs classiques). Fréquent après un Pack Intégrité, SFC/DISM ou une mise à jour : répond directement à la question au lieu de redémarrer à l'aveugle."
                   Help    = "Trois emplacements sont vérifiés, car aucun n'est fiable à 100 % à lui seul :`n`n1. Component Based Servicing\RebootPending (présence de la clé) : le magasin de composants (WinSxS) a des changements qui exigent un redémarrage, typiquement après DISM RestoreHealth ou une mise à jour cumulative.`n`n2. WindowsUpdate\Auto Update\RebootRequired : indicateur posé par le service Windows Update après une mise à jour.`n`n3. PendingFileRenameOperations (Session Manager) : fichiers qu'un installeur n'a pas pu remplacer car verrouillés, renommés au prochain démarrage. Utilisé par beaucoup d'installeurs : une valeur ici peut aussi venir d'un logiciel récent.`n`nSi les trois sont négatifs, aucun redémarrage n'est nécessaire pour l'instant, sans garantir qu'aucun processus n'utilise encore une ancienne version d'un fichier." }

            )
        }
        @{
            Name = 'Performance'
            Commands = @(
                @{ Id      = 'perf-startup-applications'
                   Label   = "Applications au démarrage"
                   OldLabels = @('Applications au demarrage')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_StartupCommand | Select-Object Name,Command,Location | Format-Table -AutoSize
'@
                   Desc    = "Liste les programmes configurés pour se lancer automatiquement au démarrage de Windows. Utile pour repérer ce qui ralentit le démarrage." }

                @{ Id      = 'perf-detailed-boot-time'
                   Label   = "Temps de démarrage détaillé"
                   OldLabels = @('Temps de demarrage detaille')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Diagnostics-Performance/Operational';Id=100} -MaxEvents 5 -ErrorAction Stop | Select-Object TimeCreated,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'Aucun temps de démarrage dans le journal.' -ForegroundColor Yellow } else { Write-Host ('Lecture du journal impossible : ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Affiche la durée détaillée des 5 derniers démarrages de Windows (journal Diagnostics-Performance), en complément d'« Applications au démarrage » qui liste ce qui se lance. Message clair si le journal ne contient aucun événement correspondant, au lieu d'une erreur bloquante." }

                @{ Id      = 'perf-overall-pc-score-winsat'
                   Label   = "Score global du PC (WinSAT)"
                   Risk    = 'Maintenance'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_WinSAT | Select-Object CPUScore,D3DScore,DiskScore,GraphicsScore,MemoryScore,WinSPRLevel,@{N='State';E={switch($_.WinSATAssessmentState){0{'Inconnu'};1{'Valide'};2{'Non valide (matériel modifié)'};3{'Indisponible'};4{'Non valide'};default{'Inconnu'}}}} | Format-List
'@
                   Desc    = "Scores WinSAT par composant (CPU, D3D = 3D/jeu, Disk, Graphics = rendu 2D du bureau, Memory) et score global WinSPRLevel (= le plus bas des sous-scores, le vrai goulot d'étranglement). Le champ « State » est traduit en clair : « Valide » signifie une évaluation à jour et cohérente avec le matériel actuel. Sur une machine hybride Intel/NVIDIA, un écart entre D3DScore et GraphicsScore est normal (deux puces graphiques). Se met rarement à jour tout seul (depuis Windows 8.1) : relancez « winsat formal » après un changement matériel important si le score semble incohérent ou si State n'est pas « Valide »." }

                @{ Id      = 'perf-recent-system-errors'
                   Label   = "Erreurs système récentes"
                   OldLabels = @('Erreurs systeme recentes')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Id,LevelDisplayName,ProviderName,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'Aucune erreur ou alerte critique récente dans le journal Système.' -ForegroundColor Green } else { Write-Host ('Lecture du journal impossible : ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Liste les 10 derniers événements de niveau Critique ou Erreur du journal Système. Un complément léger et rapide, qui ne remplace pas un outil d'analyse dédié (correspondance MITRE, détection de pics, filtrage des sources bruyantes connues). Message clair si aucun événement n'est trouvé." }

                @{ Id      = 'perf-startup-applications-scheduled-tasks'
                   Label   = "Applications au démarrage (tâches planifiées)"
                   OldLabels = @('Applications au demarrage (taches planifiees)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-ScheduledTask | Where-Object { $_.State -eq 'Ready' -and $_.Triggers.CimClass.CimClassName -contains 'MSFT_TaskLogonTrigger' } | Select-Object TaskName,TaskPath | Format-Table -AutoSize
'@
                   Desc    = "Liste les tâches planifiées configurées pour se lancer à l'ouverture de session. Complète « Applications au démarrage » (qui ne couvre que le dossier Démarrage et les clés Run) : beaucoup de logiciels (programmes de mise à jour, agents divers) passent par une tâche planifiée, un angle mort fréquent." }

                @{ Id      = 'perf-active-scheduled-tasks-excluding-logon'
                   Label   = "Tâches planifiées actives (hors démarrage)"
                   OldLabels = @('Taches planifiees actives (hors demarrage)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $tasks = Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.State -eq 'Ready' -and $_.TaskPath -notlike '\Microsoft\Windows\*' -and $_.Triggers.CimClass.CimClassName -notcontains 'MSFT_TaskLogonTrigger' }; if ($tasks) { $tasks | Select-Object TaskName,TaskPath,@{N='NextRunTime';E={(Get-ScheduledTaskInfo -TaskName $_.TaskName -TaskPath $_.TaskPath -ErrorAction SilentlyContinue).NextRunTime}} | Sort-Object TaskPath | Format-Table -AutoSize -Wrap } else { Write-Host 'Aucune tâche planifiée active hors ouverture de session et hors tâches internes de Microsoft.' -ForegroundColor Green } } catch { Write-Host 'Impossible d''obtenir la liste des tâches planifiées.' -ForegroundColor Red }
'@
                   Desc    = "Liste les tâches planifiées actives (état Ready) qui ne se déclenchent PAS à l'ouverture de session (déjà couvertes juste au-dessus) et qui ne font pas partie des tâches internes de Microsoft (dossier Microsoft\Windows, plusieurs centaines par défaut, exclues pour éviter le bruit). Il reste les tâches tierces planifiées (horaire, quotidien ou sur événement), généralement installées par des logiciels (mises à jour automatiques, synchronisation, télémétrie tierce) et parfois oubliées."
                   Help    = "Une installation standard de Windows contient des centaines de tâches internes sous Microsoft\Windows (maintenance, diagnostics, télémétrie), normales et à ne pas modifier : elles sont exclues pour ne montrer que les tâches ajoutées par des logiciels tiers ou par vous.`n`nLes tâches déclenchées à l'ouverture de session sont aussi exclues (déjà couvertes), pour viser celles qui tournent indépendamment : horaire fixe, démarrage du système, événement ou tâche de fond périodique, souvent les moins visibles.`n`nLa colonne NextRunTime indique la prochaine exécution ; vide ou très lointaine, elle peut signaler un déclencheur désactivé ou mal configuré.`n`nPour désactiver une tâche inutile, utilisez le Planificateur de tâches (taskschd.msc). Cette commande ne modifie rien." }

                @{ Id      = 'perf-hardware-virtualization-state-hypervisor-vbs'
                   Label   = "État de la virtualisation matérielle (Hyperviseur / VBS)"
                   OldLabels = @('Etat virtualisation materielle (Hyperviseur / VBS)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$hv = if ((Get-CimInstance Win32_ComputerSystem).HypervisorPresent) { 'Oui' } else { 'Non' }
Write-Host ('Hyperviseur présent : ' + $hv) -ForegroundColor Green
try { $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop; Write-Host ('VirtualizationBasedSecurityStatus (VBS): ' + $dg.VirtualizationBasedSecurityStatus + ' (0=VBS désactivée, 1=configurée non démarrée, 2=active)') -ForegroundColor Green; Write-Host ('SecurityServicesConfigured: ' + ($dg.SecurityServicesConfigured -join ', ') + ' (0=aucun, 1=Credential Guard, 2=HVCI/intégrité mémoire, 3=System Guard, 4=SMM Firmware Measurement)') -ForegroundColor Green; Write-Host ('SecurityServicesRunning: ' + ($dg.SecurityServicesRunning -join ', ') + ' (0=aucun, 1=Credential Guard, 2=HVCI/intégrité mémoire, 3=System Guard, 4=SMM Firmware Measurement)') -ForegroundColor Green } catch { Write-Host 'Infos VBS (Device Guard) indisponibles sur cette édition de Windows.' -ForegroundColor Yellow }
'@
                   Desc    = "Indique si un hyperviseur (Hyper-V, VBS...) est actif (Oui/Non), l'état natif VirtualizationBasedSecurityStatus (VBS) avec sa légende, et le détail des services de sécurité configurés et actifs par-dessus (Credential Guard, HVCI, System Guard...). Important : VirtualizationBasedSecurityStatus=2 confirme seulement que la couche VBS de base tourne, pas que HVCI (valeur 2 dans SecurityServicesRunning) en fait partie : la première est un niveau (0/1/2), les autres sont des listes d'identifiants de services distincts. System Guard Secure Launch (valeur 3) peut être absent sur un matériel au firmware antérieur à 2019, même si VBS et HVCI fonctionnent normalement. Message clair si la classe DeviceGuard n'existe pas sur cette édition de Windows."
                   Help    = "SecurityServicesConfigured / SecurityServicesRunning ne sont PAS une échelle : chaque numéro désigne un service DIFFÉRENT, et plusieurs peuvent apparaître (« 1, 2 » = Credential Guard ET HVCI).`n`n1 = Credential Guard`nIsole le processus qui gère les identifiants Windows dans un conteneur virtualisé. Protège contre le vol d'identifiants (pass-the-hash). Surtout utile en domaine d'entreprise.`n`n2 = HVCI / Intégrité de la mémoire`nVérifie que le code en mode noyau est signé et non modifié. Bloque l'injection de code via un pilote compromis.`n`n3 = System Guard Secure Launch`nVérifie par le TPM, avant même VBS, que le firmware n'a pas été altéré. Peut être absent sur un firmware antérieur à 2019 (échec de liaison PCR 7).`n`n4 = SMM Firmware Measurement`nSurveille le SMM, un mode très privilégié du processeur utilisé par le firmware. Plutôt pour le matériel d'entreprise certifié." }

                @{ Id      = 'perf-disable-memory-integrity-hvci'
                   Label   = "Désactiver Memory Integrity (HVCI)"
                   OldLabels = @('Desactiver Memory Integrity (HVCI)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity /v Enabled /t REG_DWORD /d 0 /f'
                   Desc    = "ATTENTION : désactive Memory Integrity (HVCI), la protection qui isole le noyau Windows contre les rootkits et malwares de bas niveau. Même réglage que Sécurité Windows > Sécurité des appareils > Isolation du noyau > Intégrité de la mémoire, via le registre. NÉCESSITE UN REDÉMARRAGE : rien ne change avant. But : récupérer les quelques pourcents de FPS perdus (environ 8 % en moyenne sur du matériel récent, variable selon le jeu) sur un jeu solo dont l'anti-triche n'exige pas HVCI. Réactivable avec « Réactiver Memory Integrity (HVCI) » juste en dessous. N'affecte pas VBS dans son ensemble : Credential Guard et les autres services restent inchangés."
                   Help    = "Mécanisme : HVCI s'appuie sur l'hyperviseur pour empêcher qu'une même page mémoire soit à la fois modifiable ET exécutable, ce qui bloque une large classe d'attaques injectant du code dans le noyau via un pilote vulnérable.`n`nDésactivé, le noyau n'est plus protégé que par les mécanismes plus anciens (signature des pilotes). Le risque reste mesuré : on retire une couche de défense en profondeur, sans rendre la machine vulnérable à elle seule.`n`nLa clé de registre ne prend effet qu'au prochain redémarrage. « Réactiver Memory Integrity (HVCI) » juste en dessous permet de revenir, avec le même redémarrage." }

                @{ Id      = 'perf-re-enable-memory-integrity-hvci'
                   Label   = "Réactiver Memory Integrity (HVCI)"
                   OldLabels = @('Reactiver Memory Integrity (HVCI)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity /v Enabled /t REG_DWORD /d 1 /f'
                   Desc    = "Réactive Memory Integrity (HVCI) après un test de performance en jeu, et rétablit la protection contre les rootkits et malwares de bas niveau. NÉCESSITE UN REDÉMARRAGE. À lancer une fois le test de FPS terminé, pour ne pas laisser la machine sans cette protection plus longtemps que nécessaire."
                   Help    = "Remet la même clé de registre sur active (Enabled=1). Rien ne change avant le prochain redémarrage : la protection reste absente d'ici là. Aucun effet de bord ni perte de données : un interrupteur entièrement réversible." }

                @{ Id      = 'perf-disable-vbs-virtualization-based-security'
                   Label   = "Désactiver VBS (Virtualization-Based Security)"
                   OldLabels = @('Desactiver VBS (Virtualization-Based Security)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard /v EnableVirtualizationBasedSecurity /t REG_DWORD /d 0 /f'
                   Desc    = "ATTENTION : désactive VBS dans son ensemble (la couche hyperviseur dont dépendent HVCI et d'autres services de sécurité), pas seulement HVCI. Revient à empêcher le chargement de l'hyperviseur au démarrage. NÉCESSITE UN REDÉMARRAGE. Casse ou désactive Hyper-V, WSL2, l'accélération VMware/VirtualBox, les émulateurs Android et Docker Desktop s'ils sont utilisés. Gain potentiellement supérieur à HVCI seul (jusqu'à 15 % mesurés sur certaines tâches selon Tom's Hardware), mais une bonne partie est déjà obtenue en désactivant HVCI seul : testez et comparez avant de conclure. Réactivable avec « Réactiver VBS » juste en dessous."
                   Help    = "Mécanisme : cette clé coupe la couche hyperviseur (extensions VT-x), la base sur laquelle reposent VBS et donc HVCI. Sans elle, aucun service de sécurité qui en dépend ne fonctionne.`n`nAu-delà de HVCI : cela empêche aussi Hyper-V, WSL2, l'accélération VMware/VirtualBox, les émulateurs Android (BlueStacks en mode matériel) et Docker Desktop, qui refuseront de démarrer. Vérifiez avant qu'ils ne sont pas utilisés.`n`nAttention : sur certaines configurations, ce réglage se réactive après redémarrage à cause d'une stratégie de groupe ou d'un verrou du fabricant (plus fréquent en domaine). Si le réglage ne « tient » pas, c'est de là qu'il faut chercher." }

                @{ Id      = 'perf-re-enable-vbs-virtualization-based-security'
                   Label   = "Réactiver VBS (Virtualization-Based Security)"
                   OldLabels = @('Reactiver VBS (Virtualization-Based Security)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Cmd     = 'reg add HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard /v EnableVirtualizationBasedSecurity /t REG_DWORD /d 1 /f'
                   Desc    = "Réactive VBS dans son ensemble après un test de performance en jeu, et rétablit la base dont dépendent HVCI et d'autres protections. NÉCESSITE UN REDÉMARRAGE. Si HVCI était actif avant la désactivation de VBS, il le redevient automatiquement (sa propre clé de registre n'est pas touchée par cette commande)."
                   Help    = "Remet EnableVirtualizationBasedSecurity à 1 et rétablit l'hyperviseur, donc la possibilité pour VBS/HVCI de fonctionner. Aucun effet avant le redémarrage. La clé propre à HVCI n'étant pas touchée, son état précédent revient automatiquement." }

                @{ Id      = 'perf-top-ram-processes'
                   Label   = "Top processus RAM"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 15 Name,Id,@{N='RAM_Mo';E={[math]::Round($_.WorkingSet64/1MB,1)}} | Format-Table -AutoSize
'@
                   Desc    = "Liste les 15 processus qui consomment le plus de RAM (Working Set, en Mo), par ordre décroissant. Diagnostic rapide en cas de ralentissements ou de mémoire saturée, sans passer par le Gestionnaire des tâches."
                   Help    = "Le Working Set (WorkingSet64) mesure la mémoire physique réellement occupée par le processus, et non la mémoire virtuelle allouée ni la mémoire partagée comptée plusieurs fois. C'est la métrique de la colonne « Mémoire » du Gestionnaire des tâches. Un processus dont le Working Set grossit d'une exécution à l'autre est à surveiller (fuite mémoire possible)." }

                @{ Id      = 'perf-top-cpu-processes'
                   Label   = "Top processus CPU"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$cores = [Environment]::ProcessorCount
$before = Get-Process | Select-Object Id,ProcessName,CPU
Write-Host 'Mesure en cours (1 seconde)...' -ForegroundColor Cyan
Start-Sleep -Seconds 1
$after = Get-Process | Select-Object Id,ProcessName,CPU
$results = foreach ($p in $after) { $prec = $before | Where-Object { $_.Id -eq $p.Id }; if ($prec -and $p.CPU -and $prec.CPU) { $delta = $p.CPU - $prec.CPU; $pct = [math]::Round(($delta / $cores) * 100, 1); [PSCustomObject]@{ Name = $p.ProcessName; PID = $p.Id; CPU_Percent = $pct } } }
$results | Sort-Object CPU_Percent -Descending | Select-Object -First 15 | Format-Table -AutoSize
'@
                   Desc    = "Liste les 15 processus qui consomment le plus de CPU, en pourcentage instantané mesuré sur une seconde (et non le temps CPU cumulé depuis le lancement, qui serait trompeur). Diagnostic rapide quand les ventilateurs s'emballent ou que la machine rame."
                   Help    = "La propriété .CPU de Get-Process n'est PAS un pourcentage instantané : c'est le temps processeur cumulé depuis le lancement, qui ne fait qu'augmenter et représente de moins en moins l'activité actuelle.`n`nLa commande prend donc deux mesures à une seconde d'écart, calcule le temps CPU consommé entre les deux et le divise par le nombre de cœurs logiques, pour une échelle de 0 à 100 % comparable au Gestionnaire des tâches.`n`nUn processus lancé ou fermé pendant cette seconde est simplement exclu du résultat." }

                @{ Id      = 'perf-processes-by-handles-threads'
                   Label   = "Processus par handles/threads"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Process | Sort-Object HandleCount -Descending | Select-Object -First 15 Name,Id,HandleCount,@{N='Threads';E={$_.Threads.Count}} | Format-Table -AutoSize
'@
                   Desc    = "Liste les 15 processus ayant le plus de handles système ouverts (fichiers, clés de registre, événements...) et de threads, triés par nombre de handles. Un angle différent du classement RAM/CPU : un nombre de handles ou de threads qui augmente sans cesse est un signe classique de fuite de ressources, même quand la mémoire consommée semble normale."
                   Help    = "Chaque fichier ouvert, clé de registre lue, événement ou objet de synchronisation consomme un handle, géré par le noyau. Un processus sain ouvre et ferme ses handles, avec un nombre à peu près stable. Un nombre qui monte sans jamais redescendre, même au repos, indique généralement une fuite de ressources qui finit par dégrader les performances ou provoquer un plantage, souvent avant que la RAM ne le montre.`n`nMême logique pour les threads.`n`nCe n'est qu'un instantané : pour détecter une fuite, comparez les valeurs du même processus à plusieurs heures ou jours d'écart." }

                @{ Id      = 'perf-check-the-wsearch-service'
                   Label   = "Vérification du service WSearch"
                   OldLabels = @('Verification service WSearch')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Service WSearch | Select-Object Name,Status,StartType | Format-Table -AutoSize
'@
                   Desc    = "Vérifie l'état du service Windows Search (indexation), qui permet la recherche rapide dans le menu Démarrer et l'Explorateur. Ni un enjeu de sécurité ni de confidentialité : un pur compromis de performance, distinct des services de télémétrie de la catégorie Confidentialité / Télémétrie." }

                @{ Id      = 'perf-disable-wsearch-indexing'
                   Label   = "Désactiver WSearch (indexation)"
                   OldLabels = @('Desactiver WSearch (indexation)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try { Stop-Service -Name WSearch -Force -ErrorAction Stop; Set-Service -Name WSearch -StartupType Disabled -ErrorAction Stop; Write-Host 'WSearch : désactivé' -ForegroundColor Green } catch { Write-Host ('WSearch : échec - ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "ATTENTION : arrête et désactive le service d'indexation Windows Search. Libère un peu de CPU et de disque en arrière-plan, au prix d'une recherche de fichiers bien plus lente dans le menu Démarrer et l'Explorateur (recherche brute au lieu d'un index). À réserver à une machine où la rapidité de recherche importe peu, ou à un test de performance temporaire."
                   Help    = "Windows Search maintient en permanence un index du contenu du disque pour rendre la recherche quasi instantanée ; cette indexation consomme du CPU et des accès disque, surtout après l'ajout de nombreux fichiers.`n`nDésactiver ce service n'a aucun enjeu de sécurité ou de confidentialité : c'est un pur compromis de performance. La recherche fonctionne encore, mais parcourt les fichiers à chaque fois (bien plus lent, surtout sur un disque mécanique).`n`nPour réactiver : Set-Service -Name WSearch -StartupType Automatic puis Start-Service -Name WSearch (l'index se reconstruit en arrière-plan).`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

            )
        }
        @{
            Name = 'Pilotes / Matériel'
            Commands = @(
                @{ Id      = 'hw-devices-in-error'
                   Label   = "Périphériques en erreur"
                   OldLabels = @('Peripheriques en erreur')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$err = Get-PnpDevice | Where-Object Status -eq 'Error'
if ($err) { $err | Format-Table -AutoSize } else { Write-Host 'Aucun périphérique en erreur.' -ForegroundColor Green }
'@
                   Desc    = "Liste les périphériques signalés en erreur dans le Gestionnaire de périphériques (pilote manquant ou défaillant). Diagnostic rapide, sans audit complet des pilotes. Affiche un message s'il n'y en a aucun (au lieu de planter)." }

                @{ Id      = 'hw-nvidia-gpu-status-nvidia-smi'
                   Label   = "État GPU NVIDIA (nvidia-smi)"
                   OldLabels = @('Etat GPU NVIDIA (nvidia-smi)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) { nvidia-smi } else { Write-Host 'nvidia-smi introuvable : aucun GPU NVIDIA détecté, ou pilote NVIDIA non installé.' -ForegroundColor Yellow }
'@
                   Desc    = "Affiche l'état du GPU NVIDIA : température, utilisation, VRAM utilisée, version du pilote. Seulement pour les machines avec un GPU NVIDIA et son pilote (nvidia-smi dans le PATH) ; message clair sinon." }

                @{ Id      = 'hw-detected-gpus'
                   Label   = "GPU détectés"
                   OldLabels = @('GPU detectes')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,AdapterRAM | Format-Table -AutoSize
'@
                   Desc    = "Liste tous les GPU détectés par Windows, quel que soit le fabricant (Intel, AMD, NVIDIA), utile sur une machine hybride (iGPU + carte dédiée). À noter : AdapterRAM est un champ WMI limité à 32 bits, qui peut afficher une valeur fausse ou négative avec 4 Go de VRAM ou plus (limite connue, pas un bug) : pour la VRAM réelle d'une carte NVIDIA, fiez-vous à « État GPU NVIDIA (nvidia-smi) » ci-dessus." }

                @{ Id      = 'hw-bios-motherboard-info'
                   Label   = "Info BIOS / carte mère"
                   OldLabels = @('Info BIOS / carte mere')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_BIOS | Select-Object Manufacturer,SMBIOSBIOSVersion,ReleaseDate | Format-List
'@
                   Desc    = "Affiche le fabricant, la version et la date du BIOS/UEFI installé. Pratique pour comparer avec la dernière version proposée sur le site du fabricant." }

                @{ Id      = 'hw-installed-ram-modules'
                   Label   = "RAM installée (barrettes)"
                   OldLabels = @('RAM installee (barrettes)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_PhysicalMemory | Select-Object Manufacturer,@{N='Capacité(Go)';E={[math]::Round($_.Capacity/1GB,1)}},Speed,DeviceLocator | Format-Table -AutoSize
'@
                   Desc    = "Liste chaque barrette de RAM installée avec sa capacité (en Go), sa fréquence réelle (MHz) et son emplacement (DeviceLocator). Utile pour savoir combien d'emplacements sont occupés et si la fréquence correspond à l'attendu (parfois inférieure au maximum XMP/JEDEC sans profil activé)." }

                @{ Id      = 'hw-recently-installed-drivers'
                   Label   = "Pilotes récemment installés"
                   OldLabels = @('Pilotes recemment installes')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DriverDate } | Sort-Object DriverDate -Descending | Select-Object -First 15 DeviceName,DriverVersion,DriverDate | Format-Table -AutoSize
'@
                   Desc    = "Liste les 15 pilotes installés le plus récemment, triés par date. Complète « Périphériques en erreur » : l'une dit ce qui ne va pas maintenant, l'autre aide à relier un problème récent à une mise à jour de pilote." }

                @{ Id      = 'hw-connected-usb-devices'
                   Label   = "Périphériques USB connectés"
                   OldLabels = @('Peripheriques USB connectes')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -like 'USB\*' } | Select-Object FriendlyName,Status,Class | Sort-Object Class | Format-Table -AutoSize
'@
                   Desc    = "Liste tout ce qui est connecté sur le bus USB (filtre sur InstanceId et pas seulement sur la classe « USB »), donc les concentrateurs comme les souris, claviers ou disques externes, qu'un filtre par classe manquerait." }

                @{ Id      = 'hw-audio-devices'
                   Label   = "Périphériques audio"
                   OldLabels = @('Peripheriques audio')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_SoundDevice | Select-Object Name,Manufacturer,Status | Format-Table -AutoSize
'@
                   Desc    = "Liste les périphériques audio détectés (carte son intégrée, casque ou DAC USB, etc.) avec leur état. Les problèmes de pilotes audio sont fréquents." }

                @{ Id      = 'hw-current-display-resolution-and-refresh-rate'
                   Label   = "Résolution et fréquence d'affichage actuelles"
                   OldLabels = @('Resolution et frequence d''affichage actuelles')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_VideoController | Where-Object { $_.CurrentHorizontalResolution } | Select-Object Name,CurrentHorizontalResolution,CurrentVerticalResolution,CurrentRefreshRate | Format-Table -AutoSize
'@
                   Desc    = "Affiche la résolution et la fréquence d'affichage en cours. Le filtre ne garde que le contrôleur graphique réellement actif (avec plusieurs GPU, celui qui ne pilote pas l'écran renvoie des valeurs vides et disparaît). Reflète le mode actif au niveau du GPU, pas forcément le détail de chaque écran en multi-écran." }

                @{ Id      = 'hw-export-installed-drivers'
                   Label   = "Export des pilotes installés"
                   OldLabels = @('Export des pilotes installes')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $root = $env:TOOLBOX_REPORTS
    if (-not $root) { $root = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Rapports_Maintenance' }
    $dest = Join-Path (Join-Path $root 'Export_Drivers') (Get-Date -Format 'yyyyMMdd_HHmmss')
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Write-Host ('Export vers ' + $dest + '...') -ForegroundColor Cyan
    Export-WindowsDriver -Online -Destination $dest | Out-Null
    $folders = @(Get-ChildItem -Path $dest -Directory)
    if ($folders.Count -eq 0) {
        Write-Host 'Aucun pilote exporté (rien à exporter).' -ForegroundColor Yellow
    } else {
        $drivers = @(Get-WindowsDriver -Online)
        $manifest = foreach ($f in $folders) {
            $inf = ($f.Name -split '\.inf_')[0] + '.inf'
            $d = $null
            $m = 'NoMatch'
            $x = @($drivers | Where-Object { $_.OriginalFileName -like ('*\' + $f.Name + '\*') })
            if ($x.Count) { $d = $x[0]; $m = 'Exact' } else {
                $x = @($drivers | Where-Object { $_.OriginalFileName -like ('*' + $inf) })
                if ($x.Count -eq 1) { $d = $x[0]; $m = 'ByName' } elseif ($x.Count) { $m = 'Ambiguous' }
            }
            $u = if ($m -eq 'Ambiguous') { 'Ambiguous' } else { 'Unknown' }
            [PSCustomObject]@{ Folder = $f.Name; Manufacturer = if ($d) { $d.ProviderName } else { $u }; Category = if ($d) { $d.ClassName } else { $u }; Version = if ($d) { $d.Version } else { $u }; Date = if ($d.Date) { '{0:yyyy-MM-dd}' -f $d.Date } else { '' }; Match = $m }
        }
        $sorted = @($manifest | Sort-Object Category, Manufacturer)
        $txt = Join-Path $dest 'Drivers_Manifest.txt'
        $csv = Join-Path $dest 'Drivers_Manifest.csv'
        $sorted | Format-Table -AutoSize | Out-String -Width 200 | Set-Content -Path $txt -Encoding UTF8
        $sorted | Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8 -Delimiter ';'
        if (-not ((Test-Path -LiteralPath $txt) -and (Test-Path -LiteralPath $csv))) { throw 'Manifestes non créés.' }
        $n = { param($k) @($sorted | Where-Object { $_.Match -eq $k }).Count }
        Write-Host ('Export fini : ' + $folders.Count + ' dossier(s) + manifeste (.txt/.csv) dans ' + $dest) -ForegroundColor Green
        Write-Host ('Bilan : ' + (& $n 'Exact') + ' exacts, ' + (& $n 'ByName') + ' par nom, ' + (& $n 'Ambiguous') + ' ambigus, ' + (& $n 'NoMatch') + ' inconnus') -ForegroundColor Cyan
        $bad = (& $n 'Ambiguous') + (& $n 'NoMatch')
        if ($bad -gt 0) { Write-Host ($bad.ToString() + ' dossier(s) non identifié(s) (rien deviné) : valides, réinstallables.') -ForegroundColor Yellow }
        explorer $dest
    }
} catch {
    Write-Host ('Échec de l''export : ' + $_.Exception.Message + ' (droits admin requis ?).') -ForegroundColor Red
}
'@
                   Desc    = "Exporte tous les pilotes tiers installés (hors pilotes natifs de Windows) dans un dossier horodaté sous Bureau\Rapports_Maintenance\Export_Drivers\, avec un manifeste (Drivers_Manifest.txt/.csv) qui relie chaque dossier, nommé d'après son fichier .inf, à son fabricant et à sa catégorie. Sauvegarde préventive utile avant une réinstallation de Windows ou un changement matériel important. Nécessite généralement les droits administrateur."
                   Help    = "Export-WindowsDriver copie, pour chaque pilote tiers installé et signé (hors pilotes natifs de Windows), tous ses fichiers (.inf, .sys, .cat, .dll) dans un sous-dossier dédié : une sauvegarde complète, réinstallable avec « pnputil /add-driver *.inf /subdirs /install ».`n`nNon inclus : les pilotes intégrés à Windows et les applications associées (NVIDIA App, AMD Software, Intel Graphics Command Center).`n`nNOMS DE DOSSIERS OBSCURS : chaque sous-dossier porte le nom du fichier .inf d'origine (par exemple « acer_s271hl.inf_amd64_f829e28ddd19503b »), un nom technique interne. Il est normal de n'en reconnaître aucun : beaucoup de pilotes sont certifiés sous un nom qui ne correspond ni au fabricant de la machine ni au périphérique.`n`nC'est pourquoi la commande génère aussi un manifeste (Drivers_Manifest.txt et .csv) qui relie chaque dossier à son fabricant (ProviderName), sa catégorie (ClassName) et sa version. La colonne « Match » indique comment : Exact (nom du dossier retrouvé dans le chemin d'origine d'un pilote), ByName (un seul paquet porte ce nom .inf), Ambiguous (plusieurs paquets, rien n'est deviné) ou NoMatch (« Unknown »). Un dossier Ambiguous ou Unknown reste valide et réinstallable.`n`nUn nouveau sous-dossier horodaté (AAAAMMJJ_HHMMSS) est créé à chaque fois : nettoyez Rapports_Maintenance\Export_Drivers\ à la main si besoin.`n`nSi la commande échoue pour un accès refusé : Export-WindowsDriver exige une session PowerShell élevée (administrateur)." }

                @{ Id      = 'hw-manually-disabled-devices'
                   Label   = "Périphériques désactivés manuellement"
                   OldLabels = @('Peripheriques desactives manuellement')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$disabled = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -eq 22 }
if ($disabled) { $disabled | Select-Object Name,DeviceID | Format-Table -AutoSize } else { Write-Host 'Aucun périphérique désactivé à la main.' -ForegroundColor Green }
'@
                   Desc    = "Liste les périphériques désactivés volontairement dans le Gestionnaire de périphériques (code 22 = CM_PROB_DISABLED), à distinguer des périphériques en panne ou sans pilote couverts par « Périphériques en erreur ». Évite de confondre une désactivation voulue (webcam, Bluetooth inutilisé...) avec un vrai problème matériel."
                   Help    = "Le champ Status de Get-PnpDevice (utilisé par « Périphériques en erreur ») regroupe sous « Error » des situations très différentes : un pilote manquant ou défaillant, ET un périphérique simplement désactivé à la main, ce qui peut donner une fausse alerte.`n`nCette commande interroge la classe CIM Win32_PnPEntity et son champ ConfigManagerErrorCode : le code 22 signifie « CM_PROB_DISABLED » (désactivé volontairement), à distinguer des codes 28 (pilote non installé) ou 31 (périphérique qui refuse de démarrer).`n`nUtile après avoir désactivé une webcam, une seconde carte réseau ou un Bluetooth inutilisé : on confirme qu'il s'agit bien d'un choix." }

                @{ Id      = 'hw-devices-on-a-microsoft-driver'
                   Label   = "Périphériques sur pilote Microsoft"
                   OldLabels = @('Peripheriques sur pilote Microsoft')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $classes = @('Display','Net','MEDIA','HDC','SCSIAdapter'); $exclusions = 'WAN Miniport|Wi-Fi Direct Virtual Adapter|Kernel Debug Network Adapter|Storage Spaces Controller|Streaming Service Proxy|ISATAP Adapter|Teredo Tunneling|6to4 Adapter|RAS Async Adapter|Hyper-V Virtual|Virtual WiFi Miniport|Bluetooth Device \(Personal Area Network\)'; $drivers = Get-CimInstance Win32_PnPSignedDriver -ErrorAction Stop | Where-Object { $_.DriverProviderName -eq 'Microsoft' -and $classes -contains $_.DeviceClass -and $_.DeviceName -notmatch $exclusions }; if ($drivers) { $drivers | Select-Object DeviceName,DeviceClass,DriverVersion | Format-Table -AutoSize -Wrap } else { Write-Host 'Aucun périphérique physique (graphique, réseau, audio, stockage) sur un pilote Microsoft générique : tous ont un pilote du fabricant.' -ForegroundColor Green } } catch { Write-Host 'Impossible d''interroger Win32_PnPSignedDriver.' -ForegroundColor Red }
'@
                   Desc    = "Cherche les périphériques PHYSIQUES graphiques, réseau, audio ou de stockage (classes Display/Net/MEDIA/HDC/SCSIAdapter) qui utilisent un pilote Microsoft au lieu de celui du fabricant. Les adaptateurs virtuels du système (WAN Miniport, Wi-Fi Direct, Espaces de stockage...) sont exclus : ils sont Microsoft par nature. Signal différent de « Périphériques en erreur » : le matériel fonctionne, mais peut-être en mode dégradé (fonctions réduites, performances moindres)."
                   Help    = "Chaque pilote déclare un fournisseur (DriverProviderName) : le fabricant (NVIDIA, Realtek, Intel...) ou Microsoft pour les pilotes génériques intégrés à Windows (utilisés par défaut, ou juste après une réinstallation).`n`nLa commande vise les classes où un pilote fabricant apporte un vrai bénéfice (Display, Net, MEDIA, HDC/SCSIAdapter) : une souris ou un clavier sur pilote Microsoft est normal, alors qu'une carte graphique y perdrait l'accélération 3D, le contrôle des ventilateurs, etc.`n`nUne liste d'exclusion retire les adaptateurs virtuels créés par Windows (WAN Miniport, Wi-Fi Direct, débogage noyau, Espaces de stockage, proxy de diffusion, tunnels ISATAP, Teredo et 6to4) qui noieraient les signaux utiles.`n`nNuance : voir Microsoft ici n'est pas forcément un problème. Certains contrôleurs AHCI/NVMe utilisent volontairement le pilote générique, parfois plus stable. À vérifier surtout pour le GPU (voir « GPU détectés » et « État GPU NVIDIA (nvidia-smi) ») et la carte réseau physique." }

            )
        }
        @{
            Name = 'Sécurité rapide'
            Commands = @(
                @{ Id      = 'sec-windows-defender-status'
                   Label   = "État de Windows Defender"
                   OldLabels = @('Etat Windows Defender')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-MpComputerStatus | Format-List AntivirusEnabled,RealTimeProtectionEnabled,AntivirusSignatureLastUpdated,QuickScanAge
'@
                   Desc    = "Vue rapide de l'état de Windows Defender (protection active, date des signatures, ancienneté de la dernière analyse rapide), sans audit de sécurité complet." }

                @{ Id      = 'sec-is-smbv1-active'
                   Label   = "SMBv1 actif ?"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $smb = Get-SmbServerConfiguration -ErrorAction Stop; $state = if ($smb.EnableSMB1Protocol) { 'ACTIF - protocole obsolète et vulnérable (EternalBlue/WannaCry), à désactiver sauf besoin explicite avec un matériel très ancien' } else { 'Inactif (état recommandé)' }; Write-Host ('SMBv1: ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Vérification de SMBv1 impossible (Get-SmbServerConfiguration indisponible).' -ForegroundColor Red }
'@
                   Desc    = "Vérifie si le protocole SMBv1 est actif : un protocole de partage de fichiers obsolète, remplacé depuis longtemps par SMBv2/v3 et vecteur d'attaque historique majeur (EternalBlue, exploité par le rançongiciel WannaCry en 2017). Désactivé par défaut depuis plusieurs versions de Windows, mais parfois réactivé à la main pour un très vieux NAS ou une imprimante réseau."
                   Help    = "SMBv1 date des années 1990 et souffre de faiblesses de conception connues (pas de chiffrement, authentification faible, attaques comme EternalBlue exploitée par WannaCry et NotPetya en 2017). Windows 10/11 le désactive par défaut pour cette raison.`n`nS'il apparaît ACTIF, la cause la plus fréquente est une réactivation manuelle pour un vieil appareil réseau (NAS, imprimante très ancienne) qui ne connaît que ce protocole : le risque est limité au réseau local, mais réel si un autre appareil du réseau est compromis.`n`nLecture seule. Pour désactiver : Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol (redémarrage requis). La commande n'est pas proposée ici par prudence : vérifiez d'abord ce qui en dépend sur votre réseau." }

                @{ Id      = 'sec-active-network-profile'
                   Label   = "Profil réseau actif"
                   OldLabels = @('Profil reseau actif')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-NetConnectionProfile -ErrorAction Stop | Select-Object Name,InterfaceAlias,NetworkCategory | Format-Table -AutoSize } catch { Write-Host 'Profil réseau impossible à lire.' -ForegroundColor Red }
'@
                   Desc    = "Affiche la catégorie réseau (Public/Private/Domain) appliquée à chaque interface connectée. Une catégorie « Private » sur un réseau qui devrait être « Public » (café, hôtel, Wi-Fi d'aéroport) expose bien plus que nécessaire : découverte réseau, partage simplifié, règles de pare-feu plus permissives. Complète « Partages réseau actifs », qui montre CE QUI est partagé sans dire sur QUEL type de réseau."
                   Help    = "Windows applique des règles de pare-feu et de découverte différentes selon la catégorie de chaque réseau :`n`n- Public : le profil le plus restrictif, pour les réseaux non fiables (Wi-Fi public, partage de connexion). Découverte désactivée, partage bloqué par défaut.`n`n- Private : réseau de confiance (maison, travail). Découverte activée, partage simplifié.`n`n- Domain : attribué automatiquement en entreprise avec Active Directory, règles gérées par GPO.`n`nLa catégorie est demandée à la première connexion, mais peut être erronée (réponse par erreur, ou box remplacée par un partage mobile portant le même nom de réseau).`n`nPour la corriger : Paramètres > Réseau et Internet > le réseau concerné > Public/Privé. Cette commande ne modifie rien." }

                @{ Id      = 'sec-firewall-check'
                   Label   = "Vérification du pare-feu"
                   OldLabels = @('Verification Pare-feu')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-NetFirewallProfile | Select-Object Name,Enabled,DefaultInboundAction,DefaultOutboundAction | Format-Table -AutoSize
netsh advfirewall show allprofiles state
Get-Service MpsSvc | Select-Object Name,Status | Format-Table -AutoSize
'@
                   Desc    = "Vérifie le pare-feu Windows à trois niveaux : profils actifs (Domaine/Privé/Public), politique par défaut réelle via netsh (plus fiable que le « NotConfigured » de Get-NetFirewallProfile) et état du service MpsSvc. Les trois doivent être cohérents pour confirmer que la protection est réellement active." }

                @{ Id      = 'sec-secure-boot-tpm-state'
                   Label   = "État Secure Boot / TPM"
                   OldLabels = @('Etat Secure Boot / TPM')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $sb = Confirm-SecureBootUEFI; Write-Host 'Secure Boot :' $sb } catch { Write-Host 'Secure Boot : sans objet (BIOS Legacy, pas UEFI).' -ForegroundColor Yellow }
Get-Tpm | Select-Object TpmPresent,TpmReady,TpmEnabled | Format-Table -AutoSize
'@
                   Desc    = "Vérifie rapidement l'état de Secure Boot et du TPM, sans audit de sécurité complet. Message clair si la machine est en BIOS Legacy (Confirm-SecureBootUEFI échoue sur un système non UEFI). TpmPresent = False signale l'absence de puce TPM active ou fonctionnelle : à rapprocher d'un éventuel échec structurel de BitLocker." }

                @{ Id      = 'sec-2023-secure-boot-certificates-db-kek'
                   Label   = "Certificats Secure Boot 2023 (DB / KEK)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $sbEnabled = Confirm-SecureBootUEFI; Write-Host ('Secure Boot actif : ' + $sbEnabled) -ForegroundColor Green; $dbText = [System.Text.Encoding]::ASCII.GetString((Get-SecureBootUEFI db).bytes); $db2023uefi = $dbText -match 'Microsoft UEFI CA 2023'; Write-Host ('DB contient Microsoft UEFI CA 2023 (chargeurs tiers) : ' + $db2023uefi) -ForegroundColor Green; $db2023win = $dbText -match 'Windows UEFI CA 2023'; Write-Host ('DB contient Windows UEFI CA 2023 (Gestionnaire de démarrage) : ' + $db2023win) -ForegroundColor Green; $kekText = [System.Text.Encoding]::ASCII.GetString((Get-SecureBootUEFI KEK).bytes); $kek2023 = ($kekText -match 'KEK') -and ($kekText -match 'CA 2023'); Write-Host ('KEK contient Microsoft Corporation KEK 2K CA 2023 : ' + $kek2023) -ForegroundColor Green } catch { Write-Host 'Secure Boot inactif ou non pris en charge (BIOS Legacy ou Secure Boot désactivé).' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie que les TROIS certificats UEFI 2023 (remplaçants des certificats 2011 qui expirent entre juin et octobre 2026) sont bien présents dans les bases DB et KEK de Secure Boot. Complète « État Secure Boot / TPM », qui confirme seulement que Secure Boot est actif. Message clair si Secure Boot est inactif ou non pris en charge."
                   Help    = "En 2026, Microsoft renouvelle trois certificats Secure Boot émis en 2011, à des dates d'expiration différentes :`n- Microsoft Corporation KEK CA 2011 (24 juin 2026) : autorise les mises à jour DB/DBX`n- Microsoft Corporation UEFI CA 2011 (27 juin 2026) : signe les chargeurs tiers et ROM optionnelles`n- Microsoft Windows Production PCA 2011 (19 octobre 2026) : signe le Gestionnaire de démarrage Windows (le plus critique)`n`nSans les certificats 2023, la machine continue de démarrer, mais risque de ne plus recevoir les futures mises à jour de sécurité du démarrage (« sécurité dégradée » selon Microsoft).`n`nVérifications, une ligne par certificat :`n- DB doit contenir « Microsoft UEFI CA 2023 » (remplace UEFI CA 2011)`n- DB doit AUSSI contenir « Windows UEFI CA 2023 » (remplace Production PCA 2011 ; noms proches, certificats distincts)`n- KEK doit contenir « Microsoft Corporation KEK 2K CA 2023 » (remplace KEK CA 2011)`n`nUn « False » signifie que la mise à jour n'a pas encore eu lieu. Windows Update l'applique en général si le firmware le permet ; certains firmwares anciens exigent une action du fabricant." }

                @{ Id      = 'sec-bitlocker-status'
                   Label   = "État BitLocker"
                   OldLabels = @('Etat BitLocker')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-BitLockerVolume | Select-Object MountPoint,VolumeStatus,ProtectionStatus,EncryptionPercentage | Format-Table -AutoSize
'@
                   Desc    = "Affiche l'état du chiffrement BitLocker de chaque volume (protégé ou non, pourcentage chiffré). Utile pour un audit rapide ; le résultat varie beaucoup selon la présence d'un TPM fonctionnel." }

                @{ Id      = 'sec-local-accounts-and-administrators'
                   Label   = "Comptes locaux et administrateurs"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-LocalUser | Select-Object Name,Enabled,LastLogon | Format-Table -AutoSize
Get-LocalGroupMember -SID 'S-1-5-32-544' | Select-Object Name,PrincipalSource | Format-Table -AutoSize
'@
                   Desc    = "Liste les comptes locaux (activé/désactivé, dernière connexion) puis les membres du groupe Administrateurs via son SID fixe (S-1-5-32-544) et non son nom traduit, ce qui fonctionne quelle que soit la langue de Windows. Vérifie qu'aucun compte inattendu n'a les droits administrateur." }

                @{ Id      = 'sec-failed-logon-attempts'
                   Label   = "Tentatives de connexion échouées"
                   OldLabels = @('Tentatives de connexion echouees')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='Security';Id=4625} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Message | Format-List } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'Aucune tentative de connexion échouée dans le journal Sécurité.' -ForegroundColor Green } else { Write-Host ('Lecture du journal impossible : ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Liste les 10 dernières tentatives de connexion échouées (événement 4625 du journal Sécurité). Complète « Comptes locaux et administrateurs » : l'une montre qui a accès, l'autre qui a essayé et échoué, un indice simple de tentative par force brute. Message clair s'il n'y a aucun événement." }

                @{ Id      = 'sec-defender-asr-rules-status'
                   Label   = "État des règles ASR de Defender"
                   OldLabels = @('Etat des regles ASR de Defender')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$asr = Get-MpPreference
if ($asr.AttackSurfaceReductionRules_Ids) { $actionLegend = @{ '0'='Désactivée'; '1'='Blocage'; '2'='Audit (journal seul, rien bloqué)'; '6'='Avertissement (contournable)' }; $ruleNames = @{ '01443614-cd74-433a-b99e-2ecdc07bfc25'='Block executable files from running unless they meet a prevalence, age, or trusted list criterion'; '26190899-1602-49e8-8b27-eb1d0a1ce869'='Block Office communication application from creating child processes'; '33ddedf1-c6e0-47cb-833e-de6133960387'='Block rebooting machine in Safe Mode (preview)'; '3b576869-a4ec-4529-8536-b80a7769e899'='Block Office applications from creating executable content'; '56a863a9-875e-4185-98a7-b882c64b5ce5'='Block abuse of exploited vulnerable signed drivers'; '5beb7efe-fd9a-4556-801d-275e5ffc04cc'='Block execution of potentially obfuscated scripts'; '75668c1f-73b5-4cf0-bb93-3ecf5cb7cc84'='Block Office applications from injecting code into other processes'; '7674ba52-37eb-4a4f-a9a1-f0f9a1619a2c'='Block Adobe Reader from creating child processes'; '92e97fa1-2edf-4476-bdd6-9dd0b4dddc7b'='Block Win32 API calls from Office macros'; '9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2'='Block credential stealing from the Windows local security authority subsystem (lsass.exe)'; 'b2b3f03d-6a65-4f7b-a9c7-1c7ef74a9ba4'='Block untrusted and unsigned processes that run from USB'; 'be9ba2d9-53ea-4cdc-84e5-9b1eeee46550'='Block executable content from email client and webmail'; 'c0033c00-d16d-4114-a5a0-dc9b3a7d2ceb'='Block use of copied or impersonated system tools (preview)'; 'c1db55ab-c21a-4637-bb3f-a12568109d35'='Use advanced protection against ransomware'; 'd1e49aac-8f56-4280-b9ba-993a6d77406c'='Block process creations originating from PSExec and WMI commands'; 'd3e037e1-3eb8-44c8-a917-57927947596d'='Block JavaScript or VBScript from launching downloaded executable content'; 'd4f940ab-401b-4efc-aadc-ad5f3c50688a'='Block all Office applications from creating child processes'; 'e6db77e5-3df2-4cf1-b95a-636979351e5b'='Block persistence through WMI event subscription' }; for ($i = 0; $i -lt $asr.AttackSurfaceReductionRules_Ids.Count; $i++) { $id = $asr.AttackSurfaceReductionRules_Ids[$i]; $idKey = $id.ToLower(); $action = [string]$asr.AttackSurfaceReductionRules_Actions[$i]; $actionLabel = if ($actionLegend.ContainsKey($action)) { $actionLegend[$action] } else { 'Inconnu' }; $ruleName = if ($ruleNames.ContainsKey($idKey)) { $ruleNames[$idKey] } else { 'Règle non répertoriée (GUID : ' + $id + ')' }; Write-Host ($ruleName + ' : ' + $actionLabel + ' (code ' + $action + ')') } } else { Write-Host 'Aucune règle ASR (réduction de la surface d''attaque) configurée.' -ForegroundColor Yellow }
'@
                   Desc    = "Affiche l'état des règles ASR (Attack Surface Reduction) de Windows Defender : nom et action actuelle de chaque règle configurée (Désactivée/Blocage/Audit/Avertissement). Les règles ASR bloquent des comportements précis (macros Office lançant du code, vol d'identifiants dans LSASS...). Message clair si aucune règle n'est configurée."
                   Help    = "Les règles ASR (réduction de la surface d'attaque) sont 19 règles définies par Microsoft (18 listées ici ; la 19e, contre la création de webshells, ne concerne que les serveurs Exchange), identifiées par un GUID. La commande traduit chaque GUID en nom grâce à une table vérifiée sur la documentation Microsoft. Un GUID inconnu (nouvelle règle) est affiché tel quel avec « Règle non répertoriée ».`n`nCodes d'action :`n- 0 = Désactivée`n- 1 = Blocage`n- 2 = Audit (rien n'est bloqué, seulement journalisé : utile pour tester)`n- 6 = Avertissement (bloqué, avec possibilité de passer outre)`n`nSur une machine personnelle, il est normal qu'aucune règle ne soit configurée : un message le dit, ce n'est pas une anomalie." }

                @{ Id      = 'sec-uac-status'
                   Label   = "État UAC"
                   OldLabels = @('Etat UAC')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $uac = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -ErrorAction Stop; $luaState = if ($uac.EnableLUA -eq 1) { 'Actif' } else { 'INACTIF - UAC totalement désactivé (fortement déconseillé)' }; Write-Host ('EnableLUA (UAC actif) : ' + $luaState) -ForegroundColor Cyan; $key = [string]$uac.ConsentPromptBehaviorAdmin + '-' + [string]$uac.PromptOnSecureDesktop; $level = switch ($key) { '2-1' { 'Toujours notifier (niveau le plus élevé)' } '5-1' { 'Notifier seulement quand une application veut modifier - défaut de Windows' } '5-0' { 'Notifier quand une application veut modifier, sans assombrir le bureau' } '0-0' { 'Ne jamais notifier (niveau le plus bas - fortement déconseillé)' } default { 'Combinaison non standard (ConsentPromptBehaviorAdmin=' + $uac.ConsentPromptBehaviorAdmin + ', PromptOnSecureDesktop=' + $uac.PromptOnSecureDesktop + ')' } }; Write-Host ('Niveau du curseur UAC : ' + $level) -ForegroundColor Cyan } catch { Write-Host 'Clé de registre UAC introuvable (EnableLUA est actif par défaut sur un Windows standard).' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie si l'UAC (Contrôle de compte d'utilisateur) est actif (EnableLUA) et identifie le niveau exact du curseur (Toujours notifier / seulement lors de changements / idem sans assombrir le bureau / Jamais notifier), en combinant ConsentPromptBehaviorAdmin et PromptOnSecureDesktop. Message clair si la clé n'existe pas (UAC actif par défaut dans ce cas)."
                   Help    = "L'UAC repose sur deux clés sous HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System, et la position du curseur résulte de leur COMBINAISON :`n`n- EnableLUA : interrupteur global (1 = actif, 0 = UAC désactivé : tout s'exécute avec les droits administrateur sans confirmation).`n`n- ConsentPromptBehaviorAdmin + PromptOnSecureDesktop :`n  - 2/1 = Toujours notifier`n  - 5/1 = Notifier seulement quand une application veut apporter des modifications, bureau assombri (défaut)`n  - 5/0 = Idem SANS assombrir le bureau (le bureau sécurisé empêche un malware de cliquer à votre place : protection légèrement réduite)`n  - 0/0 = Ne jamais notifier (en pratique proche de EnableLUA=0)`n`nUne combinaison hors de ces 4 positions est affichée telle quelle : généralement une modification manuelle du registre." }

                @{ Id      = 'sec-exploit-protection-system-mitigations'
                   Label   = "Exploit Protection (mitigations système)"
                   OldLabels = @('Exploit Protection (mitigations systeme)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $m = Get-ProcessMitigation -System -ErrorAction Stop; Write-Host ('DEP (Data Execution Prevention): ' + $m.DEP.Enable) -ForegroundColor Cyan; Write-Host ('SEHOP: ' + $m.SEHOP.Enable) -ForegroundColor Cyan; Write-Host ('CFG (Control Flow Guard): ' + $m.CFG.Enable) -ForegroundColor Cyan; Write-Host ('ASLR BottomUp: ' + $m.ASLR.BottomUp) -ForegroundColor Cyan; Write-Host ('ASLR ForceRelocateImages: ' + $m.ASLR.ForceRelocateImages) -ForegroundColor Cyan; Write-Host ('ASLR HighEntropy: ' + $m.ASLR.HighEntropy) -ForegroundColor Cyan } catch { Write-Host 'Réglages Exploit Protection illisibles (Get-ProcessMitigation indisponible).' -ForegroundColor Red }
'@
                   Desc    = "Affiche les principales mitigations système d'Exploit Protection (DEP, SEHOP, CFG, ASLR et ses trois variantes) configurées globalement. Complète les règles ASR : ASR bloque des comportements d'applications, Exploit Protection agit plus bas, sur les mécanismes mémoire exploités par la plupart des techniques d'attaque, indépendamment de toute signature."
                   Help    = "Exploit Protection (ancien EMET, intégré à Windows Defender depuis Windows 10) applique des mitigations système qui rendent plus difficile l'exploitation de failles mémoire, quel que soit le malware :`n`n- DEP : interdit l'exécution de code depuis les zones de données, la mitigation la plus ancienne.`n`n- SEHOP : protège la chaîne de gestion des exceptions contre le détournement (systèmes 32 bits).`n`n- CFG (Control Flow Guard) : vérifie que les appels indirects visent une destination légitime, ce qui complique les détournements (ROP/JOP).`n`n- ASLR (trois variantes) : place code et données à des adresses aléatoires à chaque exécution.`n`n« NOTSET » ne veut pas dire désactivé : aucune configuration explicite, le défaut de Windows (généralement actif) s'applique. Un « OFF » explicite signalerait une désactivation volontaire, problématique si elle ne l'est pas." }

                @{ Id      = 'sec-active-network-shares'
                   Label   = "Partages réseau actifs"
                   OldLabels = @('Partages reseau actifs')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-SmbShare -ErrorAction Stop | Select-Object Name,Path,@{N='Type';E={if ($_.Special) { 'Administratif (cache, système)' } else { 'Partage utilisateur' }}} | Format-Table -AutoSize } catch { Write-Host 'Liste des partages SMB impossible à lire.' -ForegroundColor Red }
'@
                   Desc    = "Liste tous les partages SMB actifs (partages créés à la main et partages administratifs par défaut comme C`$, ADMIN`$, IPC`$) avec leur chemin local. Un audit rapide de ce qui est exposé sur le réseau local, à vérifier en particulier sur une machine qui ne devrait rien partager."
                   Help    = "Windows crée au démarrage des partages administratifs cachés (colonne Type : Administratif) : C`$ (racine des lecteurs), ADMIN`$ (dossier Windows), IPC`$. Ils sont normaux, réservés aux administrateurs, et les désactiver casse l'administration à distance.`n`nÀ surveiller : les partages « Partage utilisateur », tout dossier partagé par vous ou par un logiciel (jeu, sauvegarde réseau...), affiché avec son chemin. Sur une machine qui ne devrait rien partager, un partage inattendu mérite enquête." }

                @{ Id      = 'sec-lsa-protection-runasppl'
                   Label   = "LSA Protection (RunAsPPL)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $lsa = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -ErrorAction Stop; $val = $lsa.RunAsPPL; $state = if ($null -eq $val -or $val -eq 0) { 'INACTIVE - LSASS non protégé contre l''extraction d''identifiants (déconseillé)' } elseif ($val -eq 1) { 'Active' } elseif ($val -eq 2) { 'Active avec verrou UEFI (protection renforcée, non désactivable à distance)' } else { 'Valeur non standard (' + $val + ')' }; Write-Host ('RunAsPPL (protection LSASS) : ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Lecture de la clé de registre LSA impossible.' -ForegroundColor Red }
'@
                   Desc    = "Vérifie si la protection LSA (RunAsPPL) est active : le processus LSASS devient protégé (PPL), ce qui empêche même un compte administrateur d'y injecter du code ou de lire sa mémoire. Complète la règle ASR contre le vol d'identifiants dans LSASS : ASR bloque un comportement d'attaque, RunAsPPL protège le processus au niveau du noyau."
                   Help    = "LSASS est le processus qui garde en mémoire les identifiants de la session (empreintes de mots de passe, tickets Kerberos) : la cible classique des outils d'extraction (Mimikatz), même avec de simples droits administrateur.`n`nRunAsPPL fait de LSASS un processus protégé (PPL) : seuls des processus protégés et signés peuvent accéder à sa mémoire.`n`nTrois états :`n- 0 ou absent : protection inactive (encore fréquent).`n- 1 : active, mais désactivable par le registre par un administrateur (ou un malware avec ces droits).`n- 2 : active avec verrou UEFI, inscrite dans le firmware : modifier le registre ne suffit plus, il faut un accès physique et un outil dédié.`n`nElle peut gêner d'anciens pilotes ou logiciels de sécurité qui accèdent à LSASS : à tester si vous utilisez un autre logiciel que Defender." }

                @{ Id      = 'sec-credential-guard-active'
                   Label   = "Credential Guard actif ?"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $dg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace 'root\Microsoft\Windows\DeviceGuard' -ErrorAction Stop; if ($dg.SecurityServicesRunning -contains 1) { Write-Host 'Credential Guard : ACTIF' -ForegroundColor Green } else { Write-Host 'Credential Guard : INACTIF' -ForegroundColor Yellow; Write-Host 'État normal sur un PC personnel hors domaine - voir le bouton ? pour le détail.' -ForegroundColor Yellow } } catch { Write-Host 'Interrogation de Win32_DeviceGuard impossible (espace WMI absent, édition Famille, ou matériel non compatible).' -ForegroundColor Red }
'@
                   Desc    = "Vérifie si Credential Guard est actif. ATTENTION : fonction orientée entreprise/domaine, qui protège les identifiants de domaine (secrets NTLM/Kerberos en cache) contre des outils comme Mimikatz, sur une machine jointe à un Active Directory local ou à Entra ID. Sur une machine personnelle avec des comptes locaux uniquement, un état INACTIF est normal : il n'y a aucun identifiant de domaine à protéger."
                   Help    = "Credential Guard isole les identifiants de domaine en cache (empreintes NTLM, tickets Kerberos) dans un conteneur virtualisé (VBS), pour qu'un attaquant, même administrateur, ne puisse pas les extraire et rebondir vers d'autres machines du domaine.`n`nIl vise les entreprises (Active Directory ou Entra ID), où il est déployé par GPO ou Intune.`n`nSur une machine personnelle avec des comptes locaux ou Microsoft, il n'y a aucun identifiant de domaine à protéger : un état INACTIF est donc normal, contrairement à la protection LSA (RunAsPPL), utile partout.`n`nSi la commande échoue au lieu d'afficher ACTIF/INACTIF, la cause la plus fréquente est l'édition de Windows : la classe WMI Win32_DeviceGuard et Credential Guard n'existent que sur Pro, Enterprise et Education." }

                @{ Id      = 'sec-autoplay-autorun-current-state'
                   Label   = "AutoPlay / AutoRun - état actuel"
                   OldLabels = @('AutoPlay / AutoRun - etat actuel')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
try { $val = (Get-ItemProperty -Path $path -Name NoDriveTypeAutoRun -ErrorAction Stop).NoDriveTypeAutoRun; $state = switch ($val) { 255 { 'AutoRun désactivé sur tous les lecteurs (durcissement explicite maximal)' } 145 { 'Valeur par défaut de Windows (0x91) - AutoRun désactivé sur les lecteurs réseau seulement' } 0 { 'AutoRun autorisé sur tous les lecteurs (aucune restriction explicite)' } default { 'Valeur non standard : ' + $val } }; Write-Host ('NoDriveTypeAutoRun = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Aucune valeur NoDriveTypeAutoRun définie : comportement natif de Windows (voir le bouton ?), pas de durcissement manuel.' -ForegroundColor Yellow }
'@
                   Desc    = "Affiche la valeur de registre NoDriveTypeAutoRun, qui contrôle l'ouverture ou l'exécution automatique des supports amovibles (clé USB, CD/DVD) : AutoRun (exécution silencieuse d'un programme, déjà bloquée par défaut depuis Windows 7) et AutoPlay (ouverture automatique du contenu ou boîte de dialogue, active par défaut sur Windows 10/11, voir l'aide pour la différence). Absente ou 0 = comportement par défaut (AutoPlay actif) ; 255 (0xFF) = tout automatisme désactivé sur tous les types de lecteurs."
                   Help    = "Deux mécanismes distincts, souvent confondus sous « autorun » :`n`n- AutoRun : exécution silencieuse d'un programme référencé par autorun.inf, grand vecteur de propagation dans les années 2000-2010 (ver Conficker). Depuis Windows 7, désactivée par défaut sur les clés USB, indépendamment de NoDriveTypeAutoRun.`n`n- AutoPlay : reste actif par défaut sur Windows 10/11. À l'insertion d'un support, Windows propose une boîte de choix ou ouvre le contenu dans l'Explorateur (réglage dans Paramètres > Appareils > Exécution automatique, ou par cette clé). D'où une fenêtre qui s'ouvre toute seule sur une machine à jour, sans contradiction avec la protection AutoRun.`n`nLa commande vérifie NoDriveTypeAutoRun, qui permet de couper AutoPlay par type de lecteur. 255 (0xFF) supprime toute ouverture automatique ; absente, AutoPlay suit son comportement par défaut (actif), l'exécution restant protégée." }

                @{ Id      = 'sec-scheduled-tasks-with-a-non-microsoft-author'
                   Label   = "Tâches planifiées à auteur non-Microsoft"
                   OldLabels = @('Taches planifiees a auteur non-Microsoft')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.Author -notmatch '(?i)^Microsoft' } | Select-Object TaskName,TaskPath,Author,State | Sort-Object TaskPath,TaskName | Format-Table -AutoSize
'@
                   Desc    = "Liste les tâches planifiées dont l'auteur déclaré ne commence pas par Microsoft (y compris sans auteur), pour repérer vite celles ajoutées par des logiciels tiers ou, au pire, une persistance malveillante. Complète « Tâches planifiées actives (hors démarrage) » : ici le filtre porte sur l'origine et non sur l'état."
                   Help    = "Une tâche planifiée est l'un des mécanismes de persistance les plus courants, pour les logiciels légitimes (mises à jour, synchronisation) comme pour les malwares qui veulent se relancer sans passer par le dossier Démarrage ou la clé Run.`n`nLe champ Author est fixé par le créateur de la tâche et n'est ni vérifié ni signé : un malware peut y écrire « Microsoft ». La commande est donc un tri rapide et un point de départ, pas une preuve.`n`nUn auteur vide n'est pas forcément suspect (beaucoup d'installeurs ou schtasks.exe ne le remplissent pas). Ce qui mérite attention : un auteur absent, générique ou incohérent ET une action (Planificateur de tâches, onglet Actions) qui pointe vers un emplacement inhabituel (dossier temporaire, AppData avec un nom aléatoire)." }

                @{ Id      = 'sec-remote-desktop-rdp-state'
                   Label   = "Bureau à distance (RDP) - état"
                   OldLabels = @('Bureau a distance (RDP) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $reg = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -ErrorAction SilentlyContinue; $allowed = ($reg -and $reg.fDenyTSConnections -eq 0); Write-Host ('Connexions Bureau à distance : ' + $(if ($allowed) { 'AUTORISÉES' } else { 'BLOQUÉES' })) -ForegroundColor $(if ($allowed) { 'Yellow' } else { 'Green' }); $rules = @(Get-NetFirewallRule -Group '@FirewallAPI.dll,-28752' -ErrorAction SilentlyContinue); if ($rules.Count -eq 0) { $rules = @(Get-NetFirewallRule -DisplayGroup 'Remote Desktop' -ErrorAction SilentlyContinue) }; $active = @($rules | Where-Object { $_.Enabled -eq 'True' }); Write-Host ('Règles de pare-feu associées actives : ' + $active.Count + ' / ' + $rules.Count) -ForegroundColor Cyan; $svc = Get-Service -Name TermService -ErrorAction SilentlyContinue; $serviceState = if ($svc) { $svc.Status } else { 'introuvable' }; Write-Host ('Service TermService : ' + $serviceState) -ForegroundColor Cyan } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Vérifie d'un coup d'œil si les connexions Bureau à distance sont autorisées (clé fDenyTSConnections), combien de règles de pare-feu associées sont actives et l'état du service TermService."
                   Help    = "Trois vérifications complémentaires, aucune ne suffisant seule :`n`nfDenyTSConnections (registre)`nL'interrupteur principal : 0 = connexions autorisées, 1 = bloquées. C'est ce que modifient les Paramètres ou les stratégies.`n`nRègles de pare-feu`nMême avec 0, des règles désactivées empêchent toute connexion entrante. Le nom du groupe étant traduit, la commande essaie « Remote Desktop » puis « Bureau a distance ».`n`nService TermService`nArrêté, il empêche toute connexion.`n`nLÉGENDE (1re ligne) : AUTORISÉES = RDP accessible en théorie (à confirmer avec les deux autres) ; BLOQUÉES = désactivé au niveau système, la façon la plus fiable. RDP étant très visé (force brute, failles), BLOQUÉES est conseillé si vous n'avez pas besoin d'accès à distance." }

                @{ Id      = 'sec-controlled-folder-access-state'
                   Label   = "Accès contrôlé aux dossiers - état"
                   OldLabels = @('Acces controle aux dossiers - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $pref = Get-MpPreference; $state = $pref.EnableControlledFolderAccess; $legend = switch ($state) { 0 { 'Désactivé' } 1 { 'Actif (bloque les modifications suspectes des dossiers protégés)' } 2 { 'Audit (journalise sans bloquer)' } default { 'Valeur non standard (' + $state + ')' } }; Write-Host ('Accès contrôlé aux dossiers : ' + $legend) -ForegroundColor Cyan; $folders = @($pref.ControlledFolderAccessProtectedFolders); Write-Host ('Dossiers protégés supplémentaires : ' + $folders.Count) -ForegroundColor Cyan } catch { Write-Host ('Erreur (module Defender indisponible ?) : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Vérifie l'état de l'Accès contrôlé aux dossiers, la protection anti-rançongiciel de Windows Defender qui bloque les modifications non autorisées dans les dossiers protégés (Documents, Images, Bureau... par défaut)."
                   Help    = "L'Accès contrôlé aux dossiers surveille les dossiers protégés par défaut (Documents, Images, Bureau, Musique, Vidéos, Favoris) et empêche les applications non autorisées d'y modifier ou chiffrer des fichiers : la protection clé contre les rançongiciels.`n`nVALEURS :`n0 = Désactivé (défaut de Windows).`n1 = Actif : les modifications suspectes sont bloquées.`n2 = Audit : journalise sans bloquer (pour repérer les applications à autoriser avant d'activer).`n`nLe nombre de « dossiers protégés supplémentaires » montre si des dossiers ont été ajoutés.`n`nAttention : une fois actif, toute application légitime qui écrit dans ces dossiers (éditeurs peu courants, sauvegardes, jeux qui enregistrent dans Documents) devra être autorisée dans Sécurité Windows > Protection contre les virus et menaces > Gérer la protection contre les rançongiciels, sinon ses écritures sont bloquées." }

                @{ Id      = 'sec-enable-controlled-folder-access'
                   Label   = "Activer l'accès contrôlé aux dossiers"
                   OldLabels = @('Activer acces controle aux dossiers')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try { Set-MpPreference -EnableControlledFolderAccess Enabled -ErrorAction Stop; Write-Host 'Accès contrôlé aux dossiers activé.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "ATTENTION : active l'Accès contrôlé aux dossiers (EnableControlledFolderAccess = Enabled). Peut bloquer des applications légitimes non reconnues qui écrivent dans les dossiers protégés : à tester avant un déploiement large, ou à activer d'abord en mode audit (non couvert par cette commande) pour repérer les applications à autoriser."
                   Help    = "Applique Set-MpPreference -EnableControlledFolderAccess Enabled. Voir « Accès contrôlé aux dossiers - état » juste au-dessus pour le détail et les effets possibles.`n`nSi une application légitime est bloquée ensuite (écriture qui échoue dans Documents, Images ou Bureau) : autorisez-la dans Sécurité Windows > Protection contre les virus et menaces > Gérer la protection contre les rançongiciels, ou revenez en arrière avec la commande de désactivation juste en dessous." }

                @{ Id      = 'sec-disable-controlled-folder-access'
                   Label   = "Désactiver l'accès contrôlé aux dossiers"
                   OldLabels = @('Desactiver acces controle aux dossiers')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try { Set-MpPreference -EnableControlledFolderAccess Disabled -ErrorAction Stop; Write-Host 'Accès contrôlé aux dossiers désactivé.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Désactive l'Accès contrôlé aux dossiers (EnableControlledFolderAccess = Disabled). Sert en général à contourner le blocage d'une application légitime le temps d'enquêter, ou si cette protection n'est pas souhaitée."
                   Help    = "Applique Set-MpPreference -EnableControlledFolderAccess Disabled. La liste des dossiers protégés supplémentaires n'est pas effacée : elle reste inactive et reprendra si vous réactivez la protection." }

                @{ Id      = 'sec-active-firewall-rules-summary'
                   Label   = "Résumé des règles de pare-feu actives"
                   OldLabels = @('Resume regles pare-feu actives')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $allRules = @(Get-NetFirewallRule -ErrorAction Stop); $active = @($allRules | Where-Object { $_.Enabled -eq 'True' }); $inbound = @($active | Where-Object { $_.Direction -eq 'Inbound' }); $outbound = @($active | Where-Object { $_.Direction -eq 'Outbound' }); $allowing = @($active | Where-Object { $_.Action -eq 'Allow' }); $blocking = @($active | Where-Object { $_.Action -eq 'Block' }); Write-Host ('Règles au total : ' + $allRules.Count) -ForegroundColor Cyan; Write-Host ('Règles actives : ' + $active.Count) -ForegroundColor Cyan; Write-Host ('  dont entrantes : ' + $inbound.Count) -ForegroundColor Cyan; Write-Host ('  dont sortantes : ' + $outbound.Count) -ForegroundColor Cyan; Write-Host ('  dont autorisations : ' + $allowing.Count) -ForegroundColor Cyan; Write-Host ('  dont blocages : ' + $blocking.Count) -ForegroundColor Cyan } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Compte les règles de pare-feu actives par sens (entrant/sortant) et par action (autoriser/bloquer). Complète la « Vérification du pare-feu » (profils et politique par défaut) avec une vue d'ensemble des règles elles-mêmes."
                   Help    = "« Vérification du pare-feu » répond à « le pare-feu est-il actif et quelle est sa politique par défaut ? » ; cette commande répond à « combien de règles sont actives, et dans quel sens ? ».`n`nUtile pour repérer une dérive (par exemple un nombre anormal de règles entrantes autorisées par rapport à une machine identique, signe possible de ports ouverts par une application).`n`nElle ne détaille pas les règles (plusieurs centaines sur une installation standard) : seulement les totaux. Pour une règle précise, utilisez Get-NetFirewallRule avec un filtre." }

                @{ Id      = 'sec-automatic-ipv6-tunnels-state'
                   Label   = "Tunnels IPv6 automatiques - état"
                   OldLabels = @('Tunnels IPv6 automatiques - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Write-Host '=== Teredo ===' -ForegroundColor Cyan
netsh interface teredo show state
Write-Host
Write-Host '=== 6to4 ===' -ForegroundColor Cyan
netsh interface 6to4 show state
Write-Host
Write-Host '=== ISATAP ===' -ForegroundColor Cyan
netsh interface isatap show state
'@
                   Desc    = "Affiche l'état des trois tunnels IPv6 automatiques (Teredo, 6to4, ISATAP). Ces mécanismes transportent le trafic IPv6 dans de l'IPv4 et peuvent contourner un filtrage réseau ou DNS qui ne surveille que le chemin normal : à vérifier lors d'un audit de sécurité. Lecture seule."
                   Help    = "CE QUE SONT CES TUNNELS`nTeredo, 6to4 et ISATAP sont des « tunnels de transition », conçus pour transporter l'IPv6 sur un réseau IPv4.`n`n- Teredo : créé par Microsoft, encapsule l'IPv6 dans des paquets UDP IPv4 pour traverser la box (NAT), via les serveurs Microsoft (win1910.ipv6.microsoft.com). Utilisé autrefois par certains jeux et Xbox Live.`n- 6to4 : encapsule l'IPv6 directement dans l'IPv4 (protocole 41). Ne fonctionne qu'avec une IPv4 PUBLIQUE sur la carte. Technique abandonnée.`n- ISATAP : pour les réseaux internes d'entreprise ; ne s'active que si le nom « isatap » est résolu.`n`nPOURQUOI LES DÉSACTIVER`n1) Surface d'attaque inutile si votre fournisseur offre l'IPv6 natif ou si vous n'en avez pas besoin.`n2) Contournement : le trafic encapsulé peut échapper à un pare-feu ou un filtre DNS qui ne surveille que le chemin normal.`n3) Exposition : Teredo laisse des connexions entrantes traverser la box ; seul le pare-feu Windows protège alors.`n4) Détournement : un faux nom « isatap » ou un relais 6to4 non maîtrisé peut détourner le trafic.`n`nLIRE LE RÉSULTAT`n- Teredo : « Type : disabled » et « offline » = inactif.`n- 6to4 : « disabled » = inactif ; « default » = Windows décide, en pratique actif seulement avec une IPv4 publique sur la carte.`n- ISATAP : « disabled » = inactif ; « default » = actif seulement si « isatap » est résolu (réseau d'entreprise).`n`n« default » n'est donc pas alarmant derrière une box, mais peut passer à « disabled » avec la commande juste en dessous.`n`nL'IPv6 natif de votre fournisseur n'est PAS concerné." }

                @{ Id      = 'sec-disable-automatic-ipv6-tunnels'
                   Label   = "Désactiver les tunnels IPv6 automatiques"
                   OldLabels = @('Desactiver les tunnels IPv6 automatiques')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
Write-Host 'Désactivation de Teredo, 6to4 et ISATAP...' -ForegroundColor Cyan
$failed = @()
foreach ($tunnel in 'teredo', '6to4', 'isatap') {
    netsh interface $tunnel set state disabled
    if ($LASTEXITCODE -ne 0) { $failed += $tunnel }
}
Write-Host
Write-Host 'État obtenu :' -ForegroundColor Cyan
netsh interface teredo show state
netsh interface 6to4 show state
netsh interface isatap show state
if ($failed.Count -gt 0) { Write-Host ('netsh a signalé un échec pour : ' + ($failed -join ', ') + '. Ces tunnels sont peut-être encore actifs.') -ForegroundColor Red }
else { Write-Host 'netsh a accepté les trois changements (voir l''état ci-dessus).' -ForegroundColor Green }
'@
                   Desc    = "ATTENTION : désactive les trois tunnels IPv6 automatiques (Teredo, 6to4, ISATAP) via netsh, puis affiche l'état obtenu. L'IPv6 natif de votre fournisseur continue de fonctionner. Réversible : voir l'aide (?). Lancez d'abord « Tunnels IPv6 automatiques - état » pour savoir où vous en êtes."
                   Help    = "Applique « netsh interface teredo|6to4|isatap set state disabled ». Droits administrateur requis (la Toolbox les a). Effet immédiat, sans redémarrage.`n`nPourquoi : voir l'aide de « Tunnels IPv6 automatiques - état ».`n`nIMPACT : aucun sur une connexion normale. Seul un montage qui dépend d'un tunnel (réseau d'entreprise DirectAccess/ISATAP, vieux jeu pair à pair Teredo sur une ligne IPv4) pourrait le remarquer.`n`nPOUR ANNULER, dans une console administrateur :`nnetsh interface teredo set state default`nnetsh interface 6to4 set state default`nnetsh interface isatap set state default`n`nTeredo peut aussi être restreint par une stratégie ou un réglage antérieur : « default » ne le fera alors pas revenir.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'sec-legacy-name-resolution-llmnr-netbios-mdns'
                   Label   = "Résolution de noms héritée (LLMNR / NetBIOS / mDNS) - état"
                   OldLabels = @('Resolution de noms heritee (LLMNR / NetBIOS / mDNS) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $dns = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'; Write-Host '=== LLMNR ===' -ForegroundColor Cyan; $mc = $null; if (Test-Path $dns) { $mc = (Get-ItemProperty -Path $dns -ErrorAction SilentlyContinue).EnableMulticast }; if ($mc -eq 0) { Write-Host 'LLMNR : DÉSACTIVÉ par stratégie (EnableMulticast = 0)' -ForegroundColor Green } elseif ($null -eq $mc) { Write-Host 'LLMNR : ACTIVÉ (aucune stratégie - défaut de Windows)' -ForegroundColor Yellow } else { Write-Host ('LLMNR : ACTIVÉ, EnableMulticast = ' + $mc) -ForegroundColor Yellow }; Write-Host ''; Write-Host '=== mDNS ===' -ForegroundColor Cyan; $md = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' -Name EnableMDNS -ErrorAction SilentlyContinue).EnableMDNS; if ($md -eq 0) { Write-Host 'mDNS : DÉSACTIVÉ (EnableMDNS = 0)' -ForegroundColor Green } elseif ($null -eq $md) { Write-Host 'mDNS : ACTIVÉ (aucune valeur - défaut de Windows)' -ForegroundColor Yellow } else { Write-Host ('mDNS : ACTIVÉ, EnableMDNS = ' + $md) -ForegroundColor Yellow }; Write-Host ''; Write-Host '=== NetBIOS sur TCP/IP (par adaptateur) ===' -ForegroundColor Cyan; $adapters = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE'); foreach ($c in $adapters) { $v = $c.TcpipNetbiosOptions; $txt = switch ($v) { 0 { 'par défaut (suit le DHCP, en général ACTIVÉ)' } 1 { 'ACTIVÉ' } 2 { 'DÉSACTIVÉ' } default { 'valeur inconnue : ' + $v } }; $col = 'Yellow'; if ($v -eq 2) { $col = 'Green' }; Write-Host ($c.Description + ' : ' + $txt) -ForegroundColor $col }; if ($adapters.Count -eq 0) { Write-Host 'Aucun adaptateur IP actif.' -ForegroundColor Gray } } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Indique si les trois anciens mécanismes de résolution de noms locale sont actifs : LLMNR, mDNS et NetBIOS sur TCP/IP (par adaptateur). Ils permettent à n'importe quelle machine du réseau local de répondre à une recherche de nom, ce que des attaquants exploitent pour capturer des identifiants. Lecture seule."
                   Help    = "CE QUE SONT CES PROTOCOLES`nQuand le DNS ne résout pas un nom, Windows interroge tout le réseau local avec d'anciens protocoles :`n- LLMNR : demande à toutes les machines « qui est ce nom ? ».`n- mDNS : même principe, utilisé par les imprimantes, appareils Apple et de diffusion.`n- NetBIOS sur TCP/IP (NBT-NS) : le très vieux service de noms Windows, actif par défaut sur la plupart des cartes.`n`nPOURQUOI LES DÉSACTIVER`nIls n'ont aucune authentification : n'importe quel appareil du réseau (invité sur le Wi-Fi, objet connecté compromis) peut répondre « c'est moi ». Windows tente alors de s'authentifier avec l'empreinte NTLM de l'utilisateur, que des outils comme Responder capturent ou relaient. Le DNS normal continue de fonctionner.`n`nLIRE LE RÉSULTAT`n- LLMNR : « DÉSACTIVÉ par stratégie » = bien ; « ACTIVÉ (aucune stratégie - défaut de Windows) » = actif.`n- mDNS : même logique avec EnableMDNS.`n- NetBIOS : « DÉSACTIVÉ » (vert) = bien ; « par défaut (suit le DHCP) » signifie généralement ACTIVÉ.`n`nLecture seule. Pour désactiver ou rétablir, voir les commandes juste en dessous." }

                @{ Id      = 'sec-disable-legacy-name-resolution-llmnr-netbios'
                   Label   = "Désactiver LLMNR et NetBIOS sur TCP/IP"
                   OldLabels = @('Desactiver la resolution de noms heritee (LLMNR / NetBIOS / mDNS)', "Disable legacy name resolution (LLMNR / NetBIOS / mDNS)")
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $dns = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'
    if (-not (Test-Path $dns)) { New-Item -Path $dns -Force | Out-Null }
    Set-ItemProperty -Path $dns -Name EnableMulticast -Value 0 -Type DWord
    $now = (Get-ItemProperty -Path $dns -Name EnableMulticast).EnableMulticast
    if ($now -eq 0) {
        Write-Host 'LLMNR désactivé (EnableMulticast = 0).' -ForegroundColor Green
    } else {
        Write-Host ('LLMNR : EnableMulticast vaut ' + $now + ' - changement non appliqué.') -ForegroundColor Red
    }
    $adapters = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE')
    foreach ($c in $adapters) {
        $r = Invoke-CimMethod -InputObject $c -MethodName SetTcpipNetbios -Arguments @{ TcpipNetbiosOptions = [uint32]2 }
        if ($r.ReturnValue -ne 0 -and $r.ReturnValue -ne 1) { Write-Host ('NetBIOS : échec sur ' + $c.Description + ' (' + $r.ReturnValue + ')') -ForegroundColor Red }
    }
    $done = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE' | Where-Object { $_.TcpipNetbiosOptions -eq 2 }).Count
    $color = 'Green'
    if ($done -lt $adapters.Count) { $color = 'Yellow' }
    Write-Host ('NetBIOS sur TCP/IP désactivé sur ' + $done + ' sur ' + $adapters.Count + ' adaptateur(s) actif(s).') -ForegroundColor $color
    Write-Host 'Redémarrage conseillé pour LLMNR. mDNS n''est pas touché (voir Désactiver mDNS).' -ForegroundColor Yellow
} catch {
    Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "ATTENTION : désactive LLMNR (valeur de stratégie, redémarrage conseillé) et NetBIOS sur TCP/IP sur chaque adaptateur actif. DNS et mDNS ne sont pas touchés. Peut gêner la découverte locale de vieux NAS et de partages par leur nom court. Réversible : voir « Réactiver LLMNR et NetBIOS sur TCP/IP » juste en dessous."
                   Help    = "Applique : LLMNR, valeur de stratégie EnableMulticast = 0 sous HKLM\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient (relue après écriture). NetBIOS, SetTcpipNetbios(2) sur chaque adaptateur IP actif, puis relecture (compte « N sur M »). NetBIOS change tout de suite, LLMNR après redémarrage.`n`nIMPACT : aucun pour un usage normal d'Internet, le DNS n'est pas touché. Seule l'ancienne découverte locale peut changer (vieux NAS ou partage ouvert par son nom court) ; l'adresse IP ou le nom DNS complet fonctionnent toujours. mDNS (imprimantes réseau, AirPrint, Chromecast) n'est PAS touché : voir « Désactiver mDNS ».`n`nPOUR ANNULER : « Réactiver LLMNR et NetBIOS sur TCP/IP ».`n`nPourquoi : voir l'aide de l'état « Résolution de noms héritée ».`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'sec-reenable-llmnr-netbios'
                   Label   = "Réactiver LLMNR et NetBIOS sur TCP/IP"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $dns = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient'
    if ($null -ne (Get-ItemProperty -Path $dns -Name EnableMulticast -ErrorAction SilentlyContinue)) {
        Remove-ItemProperty -Path $dns -Name EnableMulticast
    }
    if ($null -eq (Get-ItemProperty -Path $dns -Name EnableMulticast -ErrorAction SilentlyContinue)) {
        Write-Host 'LLMNR revenu au défaut de Windows (valeur EnableMulticast retirée).' -ForegroundColor Green
    } else {
        Write-Host 'La valeur EnableMulticast est toujours là - changement non appliqué.' -ForegroundColor Red
    }
    $adapters = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE')
    foreach ($c in $adapters) {
        $r = Invoke-CimMethod -InputObject $c -MethodName SetTcpipNetbios -Arguments @{ TcpipNetbiosOptions = [uint32]0 }
        if ($r.ReturnValue -ne 0 -and $r.ReturnValue -ne 1) { Write-Host ('NetBIOS : échec sur ' + $c.Description + ' (' + $r.ReturnValue + ')') -ForegroundColor Red }
    }
    $done = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = TRUE' | Where-Object { $_.TcpipNetbiosOptions -eq 0 }).Count
    $color = 'Green'
    if ($done -lt $adapters.Count) { $color = 'Yellow' }
    Write-Host ('NetBIOS sur TCP/IP revenu au défaut sur ' + $done + ' sur ' + $adapters.Count + ' adaptateur(s) actif(s).') -ForegroundColor $color
    Write-Host 'Redémarrage conseillé pour LLMNR.' -ForegroundColor Yellow
} catch {
    Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Annule « Désactiver LLMNR et NetBIOS sur TCP/IP » : retire la valeur de stratégie EnableMulticast (LLMNR revient au défaut de Windows) et remet NetBIOS sur TCP/IP au réglage par défaut de chaque adaptateur (suit le DHCP). Redémarrage conseillé. Ces protocoles sont considérés comme peu sûrs sur un réseau non fiable : à utiliser seulement si quelque chose en a besoin."
                   Help    = "Applique : LLMNR, la valeur de stratégie EnableMulticast est retirée (défaut de Windows) et son absence vérifiée. NetBIOS, SetTcpipNetbios(0) sur chaque adaptateur actif (0 = défaut, suit le DHCP), puis relecture (compte « N sur M »). NetBIOS change tout de suite, LLMNR après redémarrage.`n`nLa clé de stratégie DNSClient vide reste en place (sans effet).`n`nVérifiez avec l'état « Résolution de noms héritée (LLMNR / NetBIOS / mDNS) »." }

                @{ Id      = 'sec-disable-mdns'
                   Label   = "Désactiver mDNS"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
    Set-ItemProperty -Path $key -Name EnableMDNS -Value 0 -Type DWord
    $now = (Get-ItemProperty -Path $key -Name EnableMDNS).EnableMDNS
    if ($now -eq 0) {
        Write-Host 'mDNS désactivé (EnableMDNS = 0).' -ForegroundColor Green
        Write-Host 'Redémarrage conseillé. Une imprimante trouvée seulement par mDNS devra peut-être être ajoutée par son adresse IP ; « Activer mDNS » rétablit le réglage.' -ForegroundColor Yellow
    } else {
        Write-Host ('EnableMDNS vaut ' + $now + ' - changement non appliqué.') -ForegroundColor Red
    }
} catch {
    Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "ATTENTION : désactive mDNS (DNS multidiffusion : EnableMDNS = 0, redémarrage conseillé). mDNS permet de trouver par leur nom les imprimantes et scanners réseau, les appareils AirPrint/IPP, Apple et de diffusion. Le désactiver supprime une famille d'attaques d'usurpation locale, mais une imprimante réseau trouvée uniquement par mDNS peut ne plus être détectée. Réversible : « Activer mDNS (EnableMDNS = 1) » juste en dessous."
                   Help    = "Met la valeur EnableMDNS = 0 sous HKLM\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters puis la relit. Redémarrage conseillé.`n`nQUI A BESOIN DE mDNS : imprimantes et scanners découverts par leur nom (« Ajouter une imprimante », noms en .local), appareils AirPrint/IPP Everywhere, Apple, Chromecast. Une imprimante déjà installée par adresse IP ou port WSD continue normalement d'imprimer : ce sont la découverte et les noms .local qui cessent.`n`nSi vous avez ces appareils, gardez mDNS actif. Si quelque chose n'est plus détecté : « Activer mDNS (EnableMDNS = 1) ».`n`nCette valeur n'est pas couverte par une stratégie officielle de Microsoft : vérifiez l'effet sur vos appareils." }

                @{ Id      = 'sec-enable-mdns'
                   Label   = "Activer mDNS (EnableMDNS = 1)"
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters'
    Set-ItemProperty -Path $key -Name EnableMDNS -Value 1 -Type DWord
    $now = (Get-ItemProperty -Path $key -Name EnableMDNS).EnableMDNS
    if ($now -eq 1) {
        Write-Host 'mDNS activé (EnableMDNS = 1).' -ForegroundColor Green
        Write-Host 'Redémarrage conseillé. Les imprimantes réseau et les noms .local seront de nouveau détectés ensuite.' -ForegroundColor Yellow
    } else {
        Write-Host ('EnableMDNS vaut ' + $now + ' - changement non appliqué.') -ForegroundColor Red
    }
} catch {
    Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Réactive mDNS (EnableMDNS = 1, redémarrage conseillé) : les imprimantes réseau, appareils AirPrint et noms en .local sont de nouveau détectés. Sert à annuler « Désactiver mDNS ». La valeur est mise explicitement à 1 (et non supprimée) puis relue."
                   Help    = "Met la valeur EnableMDNS = 1 sous HKLM\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters puis la relit. Redémarrage conseillé.`n`nPourquoi 1 et non une suppression : l'état affiche alors « ACTIVÉ, EnableMDNS = 1 » au lieu d'un défaut supposé. Pour laisser Windows décider : Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters' -Name EnableMDNS." }

                @{ Id      = 'sec-defender-in-depth-tamper-pua-cloud-exclusions'
                   Label   = "Defender en profondeur (Tamper, PUA, cloud, exclusions)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $s = Get-MpComputerStatus; $p = Get-MpPreference; Write-Host '=== Protections principales ===' -ForegroundColor Cyan; $items = @(@('Protection temps réel', $s.RealTimeProtectionEnabled), @('Surveillance du comportement', $s.BehaviorMonitorEnabled), @('Tamper Protection', $s.IsTamperProtected), @('Inspection réseau (NIS)', $s.NISEnabled)); foreach ($i in $items) { $col = 'Red'; if ($i[1]) { $col = 'Green' }; Write-Host ($i[0] + ' : ' + $i[1]) -ForegroundColor $col }; Write-Host ('Mode : ' + $s.AMRunningMode); $age = $s.AntivirusSignatureAge; $col = 'Green'; if ($age -gt 3) { $col = 'Red' }; Write-Host ('Âge des signatures : ' + $age + ' jour(s) (' + $s.AntivirusSignatureLastUpdated + ')') -ForegroundColor $col; Write-Host ''; Write-Host '=== Réglages de protection ===' -ForegroundColor Cyan; $pua = switch ([int]$p.PUAProtection) { 0 { 'Désactivée' } 1 { 'Activée' } 2 { 'Audit seul' } default { 'Inconnu' } }; $np = switch ([int]$p.EnableNetworkProtection) { 0 { 'Désactivée' } 1 { 'Activée' } 2 { 'Audit seul' } default { 'Inconnu' } }; $maps = switch ([int]$p.MAPSReporting) { 0 { 'Désactivée' } 1 { 'De base' } 2 { 'Avancée' } default { 'Inconnu' } }; Write-Host ('Protection PUA : ' + $pua); Write-Host ('Protection réseau : ' + $np); Write-Host ('Protection cloud (MAPS) : ' + $maps); Write-Host ''; Write-Host '=== Exclusions (jamais analysées par Defender) ===' -ForegroundColor Cyan; foreach ($e in @(@('Chemins exclus', $p.ExclusionPath), @('Extensions exclues', $p.ExclusionExtension), @('Processus exclus', $p.ExclusionProcess))) { $v = @($e[1] | Where-Object { $_ }); if ($v.Count -gt 0) { Write-Host ($e[0] + ' (' + $v.Count + ') :') -ForegroundColor Yellow; foreach ($x in $v) { Write-Host ('   ' + $x) } } else { Write-Host ($e[0] + ' : aucun') -ForegroundColor Green } } } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Va plus loin que l'état de base de Defender : protection en temps réel et comportementale, protection contre les falsifications (Tamper Protection), mode d'exécution, ancienneté des signatures, protection PUA, protection réseau, protection cloud et surtout la liste des EXCLUSIONS (chemins, extensions et processus que Defender n'analyse jamais). Lecture seule."
                   Help    = "POURQUOI`nUne « protection en temps réel : True » ne suffit pas. Des malwares et des installeurs ajoutent des EXCLUSIONS Defender pour ne jamais être analysés, et des attaquants tentent de couper les protections.`n`nCE QUI EST AFFICHÉ`n- Protection temps réel / surveillance du comportement / inspection réseau : toutes à True (vert).`n- Tamper Protection : empêche d'autres programmes de désactiver Defender. Doit être True ; modifiable seulement dans Sécurité Windows.`n- Mode : « Normal » = Defender est l'antivirus actif ; « Passive » ou « EDR Block » = un autre produit a pris le relais.`n- Âge des signatures (plus de 3 jours en rouge).`n- Protection PUA (applications indésirables) : Enabled conseillé.`n- Protection réseau : bloque les domaines malveillants.`n- Protection cloud (MAPS) : Basic ou Advanced = active.`n- EXCLUSIONS, l'essentiel : chaque entrée n'est PAS analysée. Gardez seulement celles que vous avez ajoutées ; une entrée inconnue (profil, Temp, AppData) mérite enquête.`n`nLecture seule. Pour activer : Set-MpPreference -PUAProtection Enabled et Set-MpPreference -EnableNetworkProtection Enabled." }

                @{ Id      = 'sec-defender-threat-history-and-registered'
                   Label   = "Historique des menaces Defender et antivirus enregistrés"
                   OldLabels = @('Historique des menaces Defender et antivirus enregistres')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== Antivirus enregistrés dans le Centre de sécurité ===' -ForegroundColor Cyan; try { $av = @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop); foreach ($a in $av) { $on = (($a.productState -band 0xF000) -eq 0x1000); $old = (($a.productState -band 0x00F0) -ne 0); $col = 'Green'; $state = 'ACTIF'; if (-not $on) { $col = 'Yellow'; $state = 'INACTIF ou en pause' }; if ($old) { $state = $state + ' / signatures obsolètes' }; Write-Host ($a.displayName + ' : ' + $state) -ForegroundColor $col }; if ($av.Count -eq 0) { Write-Host 'Aucun antivirus enregistré !' -ForegroundColor Red } } catch { Write-Host 'Centre de sécurité indisponible sur ce système.' -ForegroundColor Gray }; Write-Host ''; Write-Host '=== Menaces détectées par Defender (15 dernières) ===' -ForegroundColor Cyan; $det = @(Get-MpThreatDetection | Sort-Object InitialDetectionTime -Descending | Select-Object -First 15); if ($det.Count -eq 0) { Write-Host 'Aucune menace enregistrée par Defender.' -ForegroundColor Green } else { $names = @{}; foreach ($t in @(Get-MpThreat)) { $names[$t.ThreatID] = $t.ThreatName }; foreach ($d in $det) { Write-Host ('' + $d.InitialDetectionTime + ' - ' + $names[$d.ThreatID] + ' - ' + ($d.Resources -join ' ; ')) -ForegroundColor Yellow } } } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Liste les antivirus enregistrés dans le Centre de sécurité Windows (activés ou non, à jour ou non) et les 15 dernières menaces détectées par Microsoft Defender. Lecture seule."
                   Help    = "ANTIVIRUS ENREGISTRÉS`nLe Centre de sécurité liste les antivirus déclarés. Normalement : Microsoft Defender seul, ou un seul produit tiers. Deux produits actifs peuvent entrer en conflit, et un nom que vous n'avez jamais installé est suspect. « Signatures obsolètes » = définitions anciennes.`n`nHISTORIQUE DES MENACES`nLes 15 détections les plus récentes (date, nom, ressource). Aucune détection est le cas normal. Pour chacune, vérifiez que l'action a réussi dans Sécurité Windows > Historique de protection.`n`nLIMITES`nSeul ce que Defender a enregistré apparaît : pas les menaces traitées par un antivirus tiers ni ce qui n'a pas été détecté." }

                @{ Id      = 'sec-powershell-security-v2-logging-policy-state'
                   Label   = "Sécurité PowerShell (v2, journalisation, politique) - état"
                   OldLabels = @('Securite PowerShell (v2, journalisation, politique) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== PowerShell 2.0 (voie de rétrogradation) ===' -ForegroundColor Cyan; foreach ($n in 'MicrosoftWindowsPowerShellV2Root','MicrosoftWindowsPowerShellV2') { $x = $null; try { $x = Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction Stop } catch { }; if ($x) { $col = 'Green'; if ($x.State -eq 'Enabled') { $col = 'Red' }; Write-Host ($n + ' : ' + $x.State) -ForegroundColor $col } else { Write-Host ($n + ' : absent de ce build de Windows (retiré)') -ForegroundColor Green } }; Write-Host ''; Write-Host '=== Stratégies de journalisation ===' -ForegroundColor Cyan; $base = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell'; foreach ($e in @(@('Script Block Logging', 'ScriptBlockLogging', 'EnableScriptBlockLogging'), @('Module Logging', 'ModuleLogging', 'EnableModuleLogging'), @('Transcription', 'Transcription', 'EnableTranscripting'))) { $v = (Get-ItemProperty -Path ($base + '\' + $e[1]) -Name $e[2] -ErrorAction SilentlyContinue).($e[2]); if ($v -eq 1) { Write-Host ($e[0] + ' : ACTIVÉ') -ForegroundColor Green } else { Write-Host ($e[0] + ' : non défini par stratégie') -ForegroundColor Yellow } }; Write-Host ''; Write-Host '=== Politique d''exécution (par portée) ===' -ForegroundColor Cyan; Get-ExecutionPolicy -List | Format-Table -AutoSize | Out-Host; Write-Host ('Mode de langage de la session : ' + $ExecutionContext.SessionState.LanguageMode) } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Vérifie le durcissement de PowerShell : l'ancienne fonctionnalité PowerShell 2.0 (voie connue d'attaque par rétrogradation), les stratégies de journalisation des blocs de script, des modules et de transcription, la politique d'exécution de chaque portée et le mode de langage de la session. Lecture seule."
                   Help    = "POWERSHELL 2.0`nL'ancien moteur précède AMSI (analyse des scripts par l'antivirus) et la journalisation : lancer « powershell -Version 2 » contourne les deux. Les builds récents de Windows 11 l'ont retiré (« absent de ce build »). S'il est activé (rouge), désactivez-le avec la commande juste en dessous.`n`nSTRATÉGIES DE JOURNALISATION`nScript Block Logging enregistre le contenu des scripts (événement 4104), Module Logging les détails du pipeline, Transcription des sessions complètes. « non défini par stratégie » est le défaut. Utiles pour enquêter, mais les journaux peuvent contenir des secrets : un choix délibéré.`n`nPOLITIQUE D'EXÉCUTION`nUn garde-fou contre les lancements accidentels, PAS une barrière de sécurité. Sur une machine durcie : RemoteSigned ou AllSigned.`n`nMODE DE LANGAGE`nFullLanguage est normal ; ConstrainedLanguage indique qu'un contrôle d'applications (WDAC/AppLocker) restreint PowerShell." }

                @{ Id      = 'sec-disable-powershell-2-0'
                   Label   = "Désactiver PowerShell 2.0"
                   OldLabels = @('Desactiver PowerShell 2.0')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    $names = 'MicrosoftWindowsPowerShellV2Root','MicrosoftWindowsPowerShellV2'
    # One query for every optional feature: a failure here is a real error, whereas a feature that is
    # simply missing from the list is genuinely absent on this Windows build.
    $features = @(Get-WindowsOptionalFeature -Online)
    if ($features.Count -lt 10) { throw ('La liste des fonctionnalités ne contient que ' + $features.Count + ' élément(s) : elle semble incomplète, aucune conclusion sur PowerShell 2.0.') }
    $n = 0
    foreach ($name in $names) {
        $feature = $features | Where-Object { $_.FeatureName -eq $name } | Select-Object -First 1
        if (-not $feature) {
            Write-Host ($name + ' : absent de ce build de Windows.') -ForegroundColor Gray
        } elseif ($feature.State -eq 'Enabled') {
            Disable-WindowsOptionalFeature -Online -FeatureName $name -NoRestart | Out-Null
            $after = Get-WindowsOptionalFeature -Online -FeatureName $name
            if ($after.State -eq 'Enabled') {
                Write-Host ($name + ' : toujours activé après la demande.') -ForegroundColor Red
            } else {
                $n++
                Write-Host ($name + ' : désactivé (état : ' + $after.State + ').') -ForegroundColor Green
            }
        } else {
            Write-Host ($name + ' : déjà désactivé.') -ForegroundColor Green
        }
    }
    if ($n -gt 0) { Write-Host 'Terminé. Windows peut demander un redémarrage pour finir le retrait.' -ForegroundColor Yellow }
} catch {
    Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "ATTENTION : désactive les fonctionnalités Windows PowerShell 2.0 (MicrosoftWindowsPowerShellV2Root et MicrosoftWindowsPowerShellV2) si elles sont présentes, ce qui ferme la voie de rétrogradation qui contourne AMSI et la journalisation. Un redémarrage peut être demandé. Réversible : voir l'aide (?)."
                   Help    = "Lance Disable-WindowsOptionalFeature -Online -NoRestart sur les deux fonctionnalités. Les fonctionnalités déjà désactivées ou absentes sont signalées et ignorées. La liste est lue une fois (quelques secondes) : si la lecture échoue, ou renvoie une liste anormalement courte (moins de 10), une erreur est affichée au lieu de « absent ».`n`nIMPACT : aucun pour PowerShell 5.1 et 7. Seuls de très vieux scripts lançant « powershell -Version 2 » cesseraient de fonctionner.`n`nPOUR ANNULER, en administrateur :`nEnable-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2Root`nImpossible sur les builds où Microsoft a retiré la fonctionnalité.`n`nPourquoi : voir l'aide de « Sécurité PowerShell - état »." }

                @{ Id      = 'sec-remote-access-services-state'
                   Label   = "Services d'accès distant - état"
                   OldLabels = @('Services d''acces distant - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== Services d''accès distant ===' -ForegroundColor Cyan; foreach ($n in 'WinRM','RemoteRegistry','WebClient','sshd','SSDPSRV','upnphost','RemoteAccess') { $s = Get-Service -Name $n -ErrorAction SilentlyContinue; if ($s) { $col = 'Yellow'; if ($s.Status -eq 'Running') { $col = 'Red' } elseif ($s.StartType -eq 'Disabled') { $col = 'Green' }; Write-Host ($n + ' : ' + $s.Status + ' / ' + $s.StartType) -ForegroundColor $col } else { Write-Host ($n + ' : non installé') -ForegroundColor Gray } }; Write-Host ''; Write-Host '=== Anciennes fonctionnalités ===' -ForegroundColor Cyan; foreach ($n in 'TelnetClient','TFTP') { $x = $null; try { $x = Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction Stop } catch { }; if ($x) { $col = 'Green'; if ($x.State -eq 'Enabled') { $col = 'Red' }; Write-Host ($n + ' : ' + $x.State) -ForegroundColor $col } else { Write-Host ($n + ' : non installé') -ForegroundColor Gray } }; Write-Host ''; Write-Host '=== Assistance à distance ===' -ForegroundColor Cyan; $ra = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance' -Name fAllowToGetHelp -ErrorAction SilentlyContinue).fAllowToGetHelp; if ($ra -eq 1) { Write-Host 'Assistance à distance : AUTORISÉE (fAllowToGetHelp = 1)' -ForegroundColor Red } else { Write-Host 'Assistance à distance : non autorisée' -ForegroundColor Green } } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Affiche l'état des services et fonctionnalités qui ouvrent des accès à distance : WinRM, Registre à distance, WebClient (WebDAV), serveur SSH, SSDP/UPnP, Routage et accès distant, client Telnet, TFTP et Assistance à distance. Lecture seule."
                   Help    = "CE QUI EST AFFICHÉ`n- WinRM : PowerShell et gestion à distance, normalement arrêté/manuel.`n- RemoteRegistry : lecture et modification du registre à distance ; doit être Désactivé.`n- WebClient : accès WebDAV, exploité dans les relais NTLM ; utile seulement pour des lecteurs WebDAV ou certains SharePoint.`n- sshd : serveur OpenSSH, normal seulement si vous l'avez installé.`n- SSDPSRV et upnphost : découverte d'appareils et UPnP.`n- RemoteAccess : routage et accès distant ; Désactivé sur un PC client.`n- TelnetClient et TFTP : protocoles en clair.`n- Assistance à distance : « AUTORISÉE » = une personne invitée peut se connecter.`n`nCOULEURS : en cours = rouge, désactivé = vert, arrêté mais démarrable = jaune, absent = gris.`n`nLecture seule. La commande juste en dessous traite les deux services les plus exploités." }

                @{ Id      = 'sec-disable-remote-registry-and-webclient'
                   Label   = "Désactiver Remote Registry et WebClient"
                   OldLabels = @('Desactiver Remote Registry et WebClient')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
foreach ($name in 'RemoteRegistry','WebClient') {
    try {
        $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
        if (-not $svc) {
            Write-Host ($name + ' : service absent.') -ForegroundColor Gray
            continue
        }
        if ($svc.Status -eq 'Running') { Stop-Service -Name $name -Force -ErrorAction Stop }
        Set-Service -Name $name -StartupType Disabled -ErrorAction Stop
        $svc = Get-Service -Name $name -ErrorAction Stop
        if ($svc.StartType -eq 'Disabled' -and $svc.Status -eq 'Stopped') {
            Write-Host ($name + ' : arrêté et désactivé.') -ForegroundColor Green
        } else {
            Write-Host ($name + ' : démarrage = ' + $svc.StartType + ', état = ' + $svc.Status + ' (pas entièrement désactivé).') -ForegroundColor Yellow
        }
    } catch {
        Write-Host ($name + ' : échec - ' + $_.Exception.Message) -ForegroundColor Red
    }
}
Write-Host ''
Get-Service -Name RemoteRegistry,WebClient -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-Host
'@
                   Desc    = "ATTENTION : arrête les services Registre à distance et WebClient et les met sur Désactivé. Réduit l'exposition à l'accès distant et aux attaques par relais NTLM. Peut affecter les lecteurs réseau WebDAV et les outils d'administration à distance. Réversible : voir l'aide (?)."
                   Help    = "Arrête RemoteRegistry et WebClient, les met sur Désactivé puis affiche leur état. Effet immédiat.`n`nIMPACT : aucun pour un usage courant, sauf si vous utilisez un lecteur WebDAV (certaines bibliothèques SharePoint) ou des outils d'administration qui lisent le registre à distance.`n`nPOUR ANNULER, en administrateur :`nSet-Service -Name WebClient -StartupType Manual`nSet-Service -Name RemoteRegistry -StartupType Manual`nStart-Service -Name WebClient (seulement si nécessaire)`n`nÀ noter : sur les éditions clientes actuelles, RemoteRegistry est déjà désactivé par défaut et WebClient est en manuel.`n`nPourquoi : voir l'aide de « Services d'accès distant - état ».`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'sec-stored-credentials-and-autologon-state'
                   Label   = "Identifiants stockés et ouverture de session auto - état"
                   OldLabels = @('Identifiants stockes et ouverture auto de session - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Write-Host '=== Ouverture de session automatique (Winlogon) ===' -ForegroundColor Cyan; try { $w = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' -ErrorAction Stop; if ($w.AutoAdminLogon -eq '1') { Write-Host ('AutoAdminLogon : ACTIVÉ pour l''utilisateur ' + $w.DefaultUserName) -ForegroundColor Red } else { Write-Host 'AutoAdminLogon : désactivé' -ForegroundColor Green }; if ($null -ne $w.DefaultPassword) { Write-Host 'DefaultPassword : un mot de passe EN CLAIR est stocké dans le registre (non affiché)' -ForegroundColor Red } else { Write-Host 'DefaultPassword : aucun mot de passe en clair' -ForegroundColor Green }; } catch { Write-Host ('Lecture des réglages Winlogon impossible : ' + $_.Exception.Message) -ForegroundColor Red }; Write-Host ''; Write-Host '=== Identifiants enregistrés (noms seulement) ===' -ForegroundColor Cyan; cmdkey /list; Write-Host ''; Write-Host '=== Comptes locaux ===' -ForegroundColor Cyan; $users = @(Get-LocalUser); foreach ($u in $users) { if ($u.Enabled -and -not $u.PasswordRequired) { Write-Host ($u.Name + ' : activé et mot de passe NON obligatoire (mot de passe vide autorisé)') -ForegroundColor Red } }; $users | Select-Object Name,Enabled,PasswordRequired,PasswordExpires,PasswordLastSet | Format-Table -AutoSize | Out-Host } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Cherche les identifiants laissés dans un endroit facile à lire : ouverture de session automatique configurée dans Winlogon (et présence d'un DefaultPassword en clair), entrées du Gestionnaire d'identification Windows (noms uniquement, jamais les mots de passe) et comptes locaux sans mot de passe obligatoire. Lecture seule."
                   Help    = "OUVERTURE DE SESSION AUTOMATIQUE`nAvec AutoAdminLogon = 1, Windows ouvre la session seul. La méthode classique stocke le mot de passe en clair dans le registre (DefaultPassword). La commande indique seulement si cette valeur EXISTE, jamais son contenu. Sysinternals Autologon stocke le mot de passe en secret LSA, invisible ici : AutoAdminLogon = 1 suffit à être signalé en rouge.`n`nGESTIONNAIRE D'IDENTIFICATION`ncmdkey /list montre les cibles et noms d'utilisateur enregistrés, jamais les mots de passe. Retirez les entrées inutilisées.`n`nCOMPTES LOCAUX`nUn compte activé marqué « mot de passe non obligatoire » peut avoir un mot de passe vide. Le compte Invité doit rester désactivé.`n`nLecture seule. La commande juste en dessous désactive l'ouverture automatique." }

                @{ Id      = 'sec-disable-automatic-logon-winlogon'
                   Label   = "Désactiver l'ouverture de session auto (Winlogon)"
                   OldLabels = @('Desactiver l''ouverture auto de session (Winlogon)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
try {
    $key = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
    Set-ItemProperty -Path $key -Name AutoAdminLogon -Value '0' -ErrorAction Stop
    $now = (Get-ItemProperty -Path $key -Name AutoAdminLogon -ErrorAction Stop).AutoAdminLogon
    if ($now -eq '0') {
        Write-Host 'AutoAdminLogon mis à 0 (appliqué au prochain démarrage).' -ForegroundColor Green
    } else {
        Write-Host ('AutoAdminLogon vaut toujours ' + $now + ' - changement non appliqué.') -ForegroundColor Red
    }
    try {
        if ((Get-ItemProperty -Path $key -ErrorAction Stop).PSObject.Properties.Name -contains 'DefaultPassword') {
            Remove-ItemProperty -Path $key -Name DefaultPassword -ErrorAction Stop
            if ((Get-ItemProperty -Path $key -ErrorAction Stop).PSObject.Properties.Name -contains 'DefaultPassword') {
                Write-Host 'Le DefaultPassword en clair est toujours présent.' -ForegroundColor Red
            } else {
                Write-Host 'DefaultPassword en clair supprimé.' -ForegroundColor Green
            }
        } else {
            Write-Host 'Aucun DefaultPassword en clair n''était stocké.' -ForegroundColor Green
        }
    } catch {
        Write-Host ('DefaultPassword non vérifié ou non retiré, peut-être encore stocké : ' + $_.Exception.Message) -ForegroundColor Red
    }
    Write-Host 'Si l''ouverture automatique venait de Sysinternals Autologon, le mot de passe est en secret LSA : lancez Autologon puis Disable pour l''effacer.' -ForegroundColor Yellow
} catch {
    Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "ATTENTION : met AutoAdminLogon à 0 (Windows demandera le mot de passe au démarrage) et SUPPRIME la valeur DefaultPassword en clair si elle est enregistrée dans le registre. Réactiver l'ouverture automatique demande de la reconfigurer. Voir l'aide (?)."
                   Help    = "Met AutoAdminLogon = 0 sous HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon et supprime DefaultPassword si présente. Appliqué au prochain démarrage.`n`nIMPACT : vous saisirez votre mot de passe ou PIN à chaque démarrage. Le mot de passe stocké est supprimé : réactiver l'ouverture automatique demande de la reconfigurer (netplwiz ou Sysinternals Autologon).`n`nÀ NOTER : avec Sysinternals Autologon, le mot de passe est en secret LSA. AutoAdminLogon à 0 le rend inactif, et relancer Autologon puis choisir Disable l'efface.`n`nPourquoi : voir l'aide de « Identifiants stockés et ouverture de session auto - état »." }

            )
        }
        @{
            Name = 'Confidentialité / Télémétrie'
            Commands = @(
                @{ Id      = 'priv-windows-telemetry-level'
                   Label   = "Niveau de télémétrie Windows"
                   OldLabels = @('Niveau de telemetrie Windows')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' -Name AllowTelemetry -ErrorAction Stop; $level = switch ($val.AllowTelemetry) { 0 { 'Sécurité (0) - Enterprise/Education seulement, minimum absolu' } 1 { 'De base (1) - données de diagnostic essentielles seulement' } 2 { 'Enhanced (2) - retiré depuis Windows 10 1803+, fusionné avec 1 ou 3 selon le build' } 3 { 'Complète (3) - collecte maximale' } default { 'Valeur non standard (' + $val.AllowTelemetry + ')' } }; Write-Host ('Niveau de télémétrie configuré explicitement : ' + $level) -ForegroundColor Cyan } catch { Write-Host 'Aucune valeur AllowTelemetry définie : le niveau par défaut de l''édition de Windows s''applique (voir le bouton ?).' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie le niveau de télémétrie Windows configuré explicitement (AllowTelemetry), la clé principale qui détermine la quantité de données de diagnostic collectées et envoyées à Microsoft. Distinct d'un blocage réseau ou DNS : même bloqué sur le réseau, Windows continue de générer et d'essayer d'envoyer ces données tant que ce niveau n'est pas abaissé."
                   Help    = "Windows définit quatre niveaux de télémétrie (0 à 3), du minimum à la collecte maximale. Le niveau 2 (Enhanced) a été retiré des versions récentes et fusionné avec les niveaux voisins.`n`nSur Windows Famille et Professionnel (hors gestion d'entreprise), le minimum accessible est en général 1 (De base) : le niveau 0 (Sécurité) est réservé à Enterprise, Education et Server.`n`nLa commande lit la valeur seulement si elle a été définie EXPLICITEMENT (stratégie, registre, outil de durcissement). Sans la clé, Windows applique le défaut de l'édition, qui n'est pas forcément 1.`n`nLecture seule. Modification : Paramètres > Confidentialité et sécurité > Diagnostics et commentaires, ou AllowTelemetry dans cette clé (administrateur).`n`nVALEURS : échelle à 4 niveaux (0 à 3) ; plus le chiffre est élevé, plus de données sont collectées." }

                @{ Id      = 'priv-apps-with-camera-mic-gps-access'
                   Label   = "Applications avec accès caméra/micro/GPS"
                   OldLabels = @('Applications avec acces camera/micro/GPS')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $capabilities = @{ 'webcam'='Caméra'; 'microphone'='Microphone'; 'location'='Localisation' }; $results = foreach ($key in $capabilities.Keys) { $path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\' + $key; if (Test-Path $path) { Get-ChildItem $path -ErrorAction SilentlyContinue | ForEach-Object { $v = (Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue).Value; if ($v -eq 'Allow') { $name = if ($_.PSChildName -eq 'NonPackaged') { 'Applications de bureau (hors Store, autorisation globale)' } else { $_.PSChildName }; [PSCustomObject]@{ Capability = $capabilities[$key]; Application = $name } } } } }; if ($results) { $results | Sort-Object Capability,Application | Format-Table -AutoSize -Wrap } else { Write-Host 'Aucune application avec un accès explicitement autorisé.' -ForegroundColor Green } } catch { Write-Host 'Lecture du ConsentStore impossible.' -ForegroundColor Red }
'@
                   Desc    = "Liste les applications explicitement autorisées à accéder à la caméra, au microphone ou à la localisation (accès autorisés actuellement). Voir précisément QUELLES applications en bénéficient permet de repérer un accès oublié ou inattendu."
                   Help    = "Windows enregistre le consentement donné à chaque application pour la caméra, le microphone et la localisation (CapabilityAccessManager\ConsentStore), sous HKCU : propre à la session active.`n`nDeux types d'entrées : les applications du Microsoft Store, identifiées une à une, et une entrée « Applications de bureau (hors Store, autorisation globale) » qui représente l'autorisation COLLECTIVE de toutes les applications de bureau classiques, que Windows ne suit pas individuellement.`n`nSeuls les accès AUTORISÉS sont affichés. Pour en retirer : Paramètres > Confidentialité et sécurité > Autorisations des applications. La commande ne modifie rien." }

                @{ Id      = 'priv-advertising-id'
                   Label   = "ID de publicité (Advertising ID)"
                   OldLabels = @('ID de publicite (Advertising ID)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -Name Enabled -ErrorAction Stop; $state = if ($val.Enabled -eq 1) { 'ACTIF - les applications peuvent l''utiliser pour personnaliser les publicités' } else { 'Inactif' }; Write-Host ('ID de publicité : ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Clé AdvertisingInfo introuvable : le défaut de Windows s''applique (en général actif).' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie si l'identifiant de publicité Windows est actif : un identifiant unique par utilisateur que les applications peuvent utiliser pour personnaliser les publicités et suivre l'usage entre applications. Distinct de la télémétrie générale (AllowTelemetry) : il sert au suivi publicitaire."
                   Help    = "L'ID de publicité est un identifiant unique par utilisateur : les applications peuvent l'utiliser pour établir un profil publicitaire et le partager entre elles.`n`nLe désactiver ne supprime pas la publicité, mais empêche le ciblage basé sur cet identifiant ; une application peut garder ses propres méthodes de suivi.`n`nLecture seule. Pour désactiver : Paramètres > Confidentialité et sécurité > Général > « Permettre aux applications de m'afficher des publicités personnalisées ».`n`nVALEURS (Enabled) : 1 = actif, 0 ou absent = inactif." }

                @{ Id      = 'priv-activity-history-timeline'
                   Label   = "Historique d'activité (Timeline)"
                   OldLabels = @('Historique d''activite (Timeline)')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; if (Test-Path $path) { $vals = Get-ItemProperty -Path $path; $ef = if ($null -ne $vals.EnableActivityFeed) { $vals.EnableActivityFeed } else { 'non défini' }; $pub = if ($null -ne $vals.PublishUserActivities) { $vals.PublishUserActivities } else { 'non défini' }; $up = if ($null -ne $vals.UploadUserActivities) { $vals.UploadUserActivities } else { 'non défini' }; Write-Host ('EnableActivityFeed (afficher le fil) : ' + $ef) -ForegroundColor Cyan; Write-Host ('PublishUserActivities (enregistrer en local) : ' + $pub) -ForegroundColor Cyan; Write-Host ('UploadUserActivities (envoyer au cloud Microsoft) : ' + $up) -ForegroundColor Cyan } else { Write-Host 'Aucune stratégie sur l''historique d''activité : le défaut de Windows s''applique.' -ForegroundColor Yellow } } catch { Write-Host 'Vérification de l''historique d''activité impossible.' -ForegroundColor Red }
'@
                   Desc    = "Vérifie si une stratégie de groupe restreint l'Historique d'activité (Timeline) : l'enregistrement local des activités récentes (applications, documents ouverts) et leur envoi éventuel au compte Microsoft pour la synchronisation entre appareils. Distinct du niveau de télémétrie : il s'agit de l'historique d'utilisation."
                   Help    = "Trois réglages indépendants :`n`n- EnableActivityFeed : affichage du fil d'activité (Vue des tâches / Timeline).`n`n- PublishUserActivities : enregistrement local des activités récentes, même sans compte Microsoft.`n`n- UploadUserActivities : envoi de cet historique au cloud Microsoft pour le retrouver sur d'autres appareils ; sans compte Microsoft, sans effet.`n`nVALEURS (les 3) : 0 = désactivé, 1 = activé. « non défini » (aucune stratégie) : le comportement par défaut de Windows s'applique, généralement actif avec un compte Microsoft." }

                @{ Id      = 'priv-windows-recall-current-state'
                   Label   = "Windows Recall - état actuel"
                   OldLabels = @('Windows Recall - etat actuel')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $u = Get-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -ErrorAction SilentlyContinue; $m = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -ErrorAction SilentlyContinue; $valU = if ($u) { $u.DisableAIDataAnalysis } else { 'non défini' }; $valM = if ($m) { $m.DisableAIDataAnalysis } else { 'non défini' }; Write-Host ('Stratégie utilisateur (HKCU) : ' + $valU) -ForegroundColor Cyan; Write-Host ('Stratégie machine (HKLM) : ' + $valM) -ForegroundColor Cyan; if ($valU -eq 1 -or $valM -eq 1) { Write-Host 'Recall est bloqué par une stratégie explicite.' -ForegroundColor Green } else { Write-Host 'Aucun blocage explicite : avec un NPU Copilot+ compatible, Recall peut être disponible ou actif (Paramètres > Confidentialité et sécurité > Recall et instantanés).' -ForegroundColor Yellow } } catch { Write-Host 'Vérification des stratégies WindowsAI impossible.' -ForegroundColor Red }
'@
                   Desc    = "Vérifie si Windows Recall (captures d'écran périodiques analysées par IA pour une recherche rétroactive) est bloqué par stratégie, pour l'utilisateur (HKCU) et la machine (HKLM). IMPORTANT : Recall exige un PC « Copilot+ » avec un NPU d'au moins 40 TOPS, absent de presque toutes les machines d'avant 2024/2025. Sur un matériel incompatible, la fonction n'existe pas, quel que soit le résultat affiché."
                   Help    = "Windows Recall capture l'écran toutes les quelques secondes et l'analyse localement par IA pour retrouver tout ce qui a été affiché. Très débattu pour la confidentialité, même si le traitement et le stockage sont annoncés locaux et chiffrés.`n`nRecall est réservé aux PC « Copilot+ » avec un NPU d'au moins 40 TOPS, qu'aucune machine d'avant 2024 ne possède. Sur une machine incompatible, l'entrée n'apparaît même pas dans les Paramètres.`n`nLa commande vérifie la stratégie DisableAIDataAnalysis, le mécanisme officiel, sans rapport avec DiagTrack ou la télémétrie.`n`nVALEURS, polarité INVERSÉE : 1 = Recall BLOQUÉ (le nom commence par « Disable »). 0 ou « non défini » = aucun blocage configuré, ce qui ne veut pas dire que Recall est actif (et sans NPU Copilot+, la question ne se pose pas)." }

                @{ Id      = 'priv-block-windows-recall-by-policy'
                   Label   = "Bloquer Windows Recall par stratégie"
                   OldLabels = @('Bloquer Windows Recall par strategie')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI')) { New-Item -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -PropertyType DWord -Value 1 -Force | Out-Null; if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -Name DisableAIDataAnalysis -PropertyType DWord -Value 1 -Force | Out-Null; Write-Host 'Recall bloqué par stratégie (HKCU + HKLM). Redémarrage conseillé.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "ATTENTION : bloque Windows Recall par stratégie explicite (HKCU + HKLM), même sur un futur matériel Copilot+ compatible. Aucun effet visible sur une machine sans NPU compatible, mais utile comme verrou préventif avant un changement de matériel."
                   Help    = "Crée la valeur DisableAIDataAnalysis sous HKCU et HKLM : le mécanisme officiel pour désactiver durablement Recall, plus solide que l'interrupteur des Paramètres.`n`nSans NPU compatible, aucun effet visible : c'est un verrou préventif pour un futur matériel.`n`nPour annuler : supprimez DisableAIDataAnalysis sous HKCU:\Software\Policies\Microsoft\Windows\WindowsAI et HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI, puis redémarrez.`n`nUn redémarrage est conseillé.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-start-menu-web-search-bing-state'
                   Label   = "Recherche Web du menu Démarrer (Bing) - état"
                   OldLabels = @('Recherche Web menu Demarrer (Bing) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name BingSearchEnabled -ErrorAction Stop).BingSearchEnabled; $state = if ($val -eq 0) { 'Désactivée - recherche locale seule' } else { 'Active - le texte saisi peut être envoyé à Bing/Microsoft' }; Write-Host ('BingSearchEnabled = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Clé non définie : le défaut de Windows s''applique (recherche Web en général active).' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie si la recherche du menu Démarrer envoie le texte saisi à Bing/Microsoft (recherche Web intégrée) en plus de la recherche locale (fichiers, applications, réglages)."
                   Help    = "Par défaut, le texte saisi dans la recherche du menu Démarrer peut être envoyé à Bing pour ajouter des résultats Web, même pour chercher un simple fichier local.`n`nBeaucoup le découvrent par hasard (connexion visible dans un pare-feu), et peu savent que ce réglage est indépendant de la recherche locale.`n`nVALEURS (BingSearchEnabled) : 0 = désactivé, 1 ou absent = actif." }

                @{ Id      = 'priv-disable-start-menu-web-search-bing'
                   Label   = "Désactiver la recherche Web du menu Démarrer (Bing)"
                   OldLabels = @('Desactiver recherche Web menu Demarrer (Bing)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -Name BingSearchEnabled -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Recherche Web (Bing) du menu Démarrer désactivée.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Désactive la recherche Web (Bing) du menu Démarrer et conserve la recherche locale (fichiers, applications, réglages). Une déconnexion puis reconnexion peut être nécessaire."
                   Help    = "Ne change que BingSearchEnabled. La recherche locale (fichiers, applications, réglages) continue de fonctionner ; seuls les résultats Web disparaissent.`n`nPour annuler : remettez BingSearchEnabled à 1 sous HKCU:\Software\Microsoft\Windows\CurrentVersion\Search (ou supprimez la valeur).`n`nSi le changement n'est pas visible tout de suite, reconnectez-vous (ou redémarrez l'Explorateur).`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-sponsored-suggestions-apps-start-menu-state'
                   Label   = "Suggestions/apps sponsorisées (Démarrer) - état"
                   OldLabels = @('Suggestions/apps sponsorisees (Demarrer) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $cdm = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -ErrorAction Stop; $names = 'SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SubscribedContent-338388Enabled','OemPreInstalledAppsEnabled'; foreach ($n in $names) { $v = $cdm.$n; $display = if ($null -ne $v) { $v } else { 'non défini' }; Write-Host ($n + ' = ' + $display) -ForegroundColor Cyan } } catch { Write-Host 'Clé ContentDeliveryManager introuvable.' -ForegroundColor Red }
'@
                   Desc    = "Vérifie l'état de 4 réglages de ContentDeliveryManager qui contrôlent les suggestions publicitaires et la réinstallation automatique d'applications tierces dans le menu Démarrer. 0 = désactivé, 1 (ou absent) = actif."
                   Help    = "Détail des 4 réglages :`n`nSystemPaneSuggestionsEnabled`nSuggestions d'applications ou de contenu dans le menu Démarrer.`n`nSilentInstalledAppsEnabled`nInstallation automatique d'applications tierces en arrière-plan : la principale cause des logiciels qui « reviennent ».`n`nSubscribedContent-338388Enabled`nSuggestions affichées dans la liste des applications du menu Démarrer.`n`nOemPreInstalledAppsEnabled`nRéinstallation ou promotion des applications préinstallées par le fabricant.`n`nLe réglage des Paramètres (Personnalisation > Démarrer) ne couvre pas forcément tous ces sous-réglages.`n`nVALEURS (les 4) : 0 = désactivé, 1 ou absent = actif." }

                @{ Id      = 'priv-disable-sponsored-suggestions-apps-start-menu'
                   Label   = "Désactiver les suggestions/apps sponsorisées (Démarrer)"
                   OldLabels = @('Desactiver suggestions/apps sponsorisees (Demarrer)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { $names = 'SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SubscribedContent-338388Enabled','OemPreInstalledAppsEnabled','PreInstalledAppsEnabled','RotatingLockScreenEnabled'; foreach ($n in $names) { New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -Name $n -PropertyType DWord -Value 0 -Force | Out-Null }; Write-Host 'Suggestions et applications sponsorisées du menu Démarrer désactivées.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "ATTENTION : désactive d'un coup les 6 réglages ContentDeliveryManager liés aux suggestions du menu Démarrer et à la réinstallation automatique d'applications tierces, au lieu de chercher chaque interrupteur dans les Paramètres."
                   Help    = "Agit sur 6 réglages : les 4 détaillés dans l'état « Suggestions/apps sponsorisées (Démarrer) », plus PreInstalledAppsEnabled et RotatingLockScreenEnabled (applications préinstallées et suggestions sur l'écran de verrouillage).`n`nPour annuler : réactivez les suggestions dans les Paramètres, ou remettez à 1 sous HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager : SystemPaneSuggestionsEnabled, SilentInstalledAppsEnabled, SubscribedContent-338388Enabled, OemPreInstalledAppsEnabled, PreInstalledAppsEnabled, RotatingLockScreenEnabled.`n`nAucune perte de fonction : le menu Démarrer et l'écran de verrouillage fonctionnent normalement, sans suggestions.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-tailored-content-diagnostic-state'
                   Label   = "Contenu personnalisé (diagnostic) - état"
                   OldLabels = @('Contenu personnalise (diagnostic) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name TailoredExperiencesWithDiagnosticDataEnabled -ErrorAction Stop).TailoredExperiencesWithDiagnosticDataEnabled; $state = if ($val -eq 0) { 'Désactivé' } else { 'Actif' }; Write-Host ('TailoredExperiencesWithDiagnosticDataEnabled = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Clé non définie : le défaut de Windows s''applique.' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie si Microsoft est autorisé à utiliser les données de diagnostic collectées pour personnaliser Windows (conseils, suggestions, écran de verrouillage). Le niveau de télémétrie contrôle le VOLUME de données collectées ; ce réglage contrôle leur UTILISATION."
                   Help    = "Même avec la télémétrie réduite au minimum, ce réglage reste indépendant : il détermine si les données de diagnostic encore collectées peuvent servir à personnaliser Windows (conseils, suggestions, écran de verrouillage).`n`nBeaucoup désactivent la télémétrie sans connaître ce réglage : ce sont deux décisions distinctes.`n`nVALEURS (TailoredExperiencesWithDiagnosticDataEnabled) : 0 = désactivé, 1 ou absent = actif." }

                @{ Id      = 'priv-disable-tailored-content-diagnostic'
                   Label   = "Désactiver le contenu personnalisé (diagnostic)"
                   OldLabels = @('Desactiver contenu personnalise (diagnostic)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy')) { New-Item -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' -Name TailoredExperiencesWithDiagnosticDataEnabled -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Contenu personnalisé à partir du diagnostic désactivé.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Désactive l'utilisation des données de diagnostic pour personnaliser Windows (conseils, suggestions, écran de verrouillage). Ne change pas le volume collecté (voir « Niveau de télémétrie Windows »)."
                   Help    = "Ne change que TailoredExperiencesWithDiagnosticDataEnabled ; le niveau de télémétrie (AllowTelemetry) se gère séparément.`n`nPour annuler : remettez la valeur à 1 sous HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy, ou réactivez dans Paramètres > Confidentialité et sécurité > Diagnostics et commentaires.`n`nAucune perte de fonction : Windows fonctionne normalement, sans conseils personnalisés.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-cloud-clipboard-state'
                   Label   = "Presse-papiers cloud (Cloud Clipboard) - état"
                   OldLabels = @('Presse-papiers cloud (Cloud Clipboard) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Clipboard' -Name EnableCloudClipboard -ErrorAction Stop).EnableCloudClipboard; $state = if ($val -eq 1) { 'Actif - le presse-papiers peut être synchronisé avec le compte Microsoft et les appareils liés' } else { 'Inactif' }; Write-Host ('EnableCloudClipboard = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Clé non définie : synchronisation inactive par défaut.' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie si la synchronisation du presse-papiers entre les appareils liés au même compte Microsoft (Cloud Clipboard) est active. Distinct de l'historique local (Win+V), qui reste purement local et n'est pas concerné."
                   Help    = "Le presse-papiers cloud synchronise le contenu copié (texte, parfois images) avec le compte Microsoft : pratique, mais risqué si un mot de passe ou une clé y passe.`n`nPour le désactiver, voir la commande juste en dessous.`n`nÀ ne pas confondre avec l'historique local du presse-papiers (Win+V), qui reste sur la machine et n'envoie rien.`n`nVALEURS (EnableCloudClipboard) : 1 = actif, 0 ou absent = inactif." }

                @{ Id      = 'priv-disable-cloud-clipboard'
                   Label   = "Désactiver le presse-papiers cloud"
                   OldLabels = @('Desactiver Presse-papiers cloud')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Microsoft\Clipboard')) { New-Item -Path 'HKCU:\Software\Microsoft\Clipboard' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Microsoft\Clipboard' -Name EnableCloudClipboard -PropertyType DWord -Value 0 -Force | Out-Null; if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Name AllowCrossDeviceClipboard -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Cloud Clipboard désactivé (préférence) et bloqué par stratégie (tous les utilisateurs).' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Désactive la synchronisation du presse-papiers entre appareils (préférence EnableCloudClipboard=0) et la bloque par stratégie (AllowCrossDeviceClipboard=0 sous HKLM) pour empêcher sa réactivation, y compris par un autre utilisateur de la machine."
                   Help    = "Deux niveaux appliqués ensemble :`n`n1. EnableCloudClipboard=0 sous HKCU:\Software\Microsoft\Clipboard, la valeur lue par la commande d'état.`n`n2. AllowCrossDeviceClipboard=0 sous HKLM:\SOFTWARE\Policies\Microsoft\Windows\System, la stratégie officielle qui grise l'option pour tous les utilisateurs.`n`nL'historique local (Win+V) n'est pas affecté.`n`nPour revenir : supprimez les deux valeurs (ou remettez-les à 1), puis réactivez dans les Paramètres si souhaité.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-widgets-news-and-interests-state'
                   Label   = "Widgets (actualités/centres d'intérêt) - état"
                   OldLabels = @('Widgets (Actualites/centres d''interet) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $val = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Name AllowNewsAndInterests -ErrorAction Stop).AllowNewsAndInterests; $state = if ($val -eq 0) { 'Bloqués par stratégie' } else { 'Non bloqués' }; Write-Host ('AllowNewsAndInterests = ' + $val + ' -> ' + $state) -ForegroundColor Cyan } catch { Write-Host 'Stratégie non définie : widgets disponibles par défaut (réglables dans les Paramètres).' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie si le volet des Widgets (bouton de la barre des tâches, fil d'actualités personnalisé) est bloqué par stratégie système, à la différence du simple interrupteur des Paramètres qui masque seulement le bouton."
                   Help    = "Le volet des Widgets (Win+W) affiche un fil d'actualités personnalisé, dont la pertinence repose sur le suivi de vos interactions.`n`nDeux niveaux :`n- L'interrupteur de Paramètres > Personnalisation > Barre des tâches masque seulement le BOUTON ; Win+W reste actif.`n- La stratégie AllowNewsAndInterests (vérifiée ici) bloque TOUT : bouton et interrupteur grisés, Win+W sans effet.`n`nVALEURS : 0 = bloqué, 1 ou absent = non bloqué. Contrairement à Recall, où 1 signifie bloqué : regardez toujours si le nom autorise (« Allow... ») ou bloque (« Disable... »)." }

                @{ Id      = 'priv-disable-widgets-news-and-interests'
                   Label   = "Désactiver les widgets (actualités/centres d'intérêt)"
                   OldLabels = @('Desactiver Widgets (Actualites/centres d''interet)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' -Name AllowNewsAndInterests -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Widgets bloqués par stratégie (bouton et fonction, redémarrage requis).' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "ATTENTION : bloque complètement les Widgets par stratégie système (HKLM, toute la machine) : bouton grisé, raccourci Win+W désactivé, interrupteur des Paramètres grisé. Plus complet que Paramètres > Personnalisation > Barre des tâches, qui masque seulement le bouton."
                   Help    = "Applique la stratégie AllowNewsAndInterests=0 sous HKLM\SOFTWARE\Policies\Microsoft\Dsh, le mécanisme officiel (celui d'Intune) qui désactive les Widgets en entier.`n`nRedémarrage nécessaire. Pour revenir : supprimez la valeur (ou remettez-la à 1) puis redémarrez.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-check-telemetry-services'
                   Label   = "Vérification des services de télémétrie"
                   OldLabels = @('Verification services telemetrie')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Service DiagTrack,dmwappushservice,DoSvc,WerSvc,CDPSvc | Select-Object Name,Status,StartType | Format-Table -AutoSize
'@
                   Desc    = "Vérifie l'état (en cours/arrêté) et le mode de démarrage de cinq services liés à la télémétrie et au suivi (DiagTrack, dmwappushservice, Delivery Optimization, rapports d'erreurs Windows, plateforme des appareils connectés). Utile pour confirmer qu'un durcissement est effectif au niveau des services. Windows Search (WSearch) en est volontairement exclu : voir « Vérification du service WSearch »."
                   Help    = "Détail des cinq services :`n`nDiagTrack`nLe principal service de télémétrie (diagnostics, plantages, statistiques d'usage). Aucune perte au quotidien.`n`ndmwappushservice`nHérité d'une ancienne messagerie mobile (WAP), aujourd'hui lié à des notifications de gestion d'appareils ; classé comme télémétrie. Aucune perte notable.`n`nDoSvc (Delivery Optimization)`nTélécharge et partage les mises à jour en pair à pair. Désactivé, Windows télécharge seulement depuis Microsoft. Souvent en démarrage manuel.`n`nWerSvc (rapports d'erreurs)`nEnvoie les rapports de plantage à Microsoft ; l'arrêter ne change pas le fonctionnement des applications.`n`nCDPSvc (Connected Devices Platform)`nContinuité entre appareils liés à un compte Microsoft (reprendre sur ce PC, partage à proximité). Inutile avec un compte local : à évaluer selon votre compte." }

                @{ Id      = 'priv-disable-telemetry-services'
                   Label   = "Désactiver les services de télémétrie"
                   OldLabels = @('Desactiver services telemetrie')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$services = @('DiagTrack','dmwappushservice','DoSvc','WerSvc','CDPSvc')
foreach ($s in $services) {
    try {
        $svc = Get-Service -Name $s -ErrorAction Stop
        if ($svc.Status -ne 'Stopped') { Stop-Service -Name $s -Force -ErrorAction Stop }
        $mode = 'Disabled'
        try {
            Set-Service -Name $s -StartupType Disabled -ErrorAction Stop
        } catch {
            $mode = 'Manual'
            Set-Service -Name $s -StartupType Manual -ErrorAction Stop
        }
        # The message reflects the state actually read back, not the one that was requested.
        $after = Get-Service -Name $s -ErrorAction Stop
        if ($after.StartType -eq 'Disabled' -and $after.Status -eq 'Stopped') {
            Write-Host ($s + ' : désactivé') -ForegroundColor Green
        } elseif ($mode -eq 'Manual' -and $after.StartType -eq 'Manual' -and $after.Status -eq 'Stopped') {
            Write-Host ($s + ' : arrêté, limité à Manual (désactivation refusée par Windows ; « Désactiver Delivery Optimization P2P » bloque le partage)') -ForegroundColor Yellow
        } else {
            Write-Host ($s + ' : état final ' + $after.Status + ', démarrage ' + $after.StartType + ' (différent de la demande ; Windows peut le relancer)') -ForegroundColor Yellow
        }
    } catch {
        $reason = $_.Exception.Message
        # Read the real state back: a refused change leaves the service as it was.
        $now = $null
        try { $now = Get-Service -Name $s -ErrorAction Stop } catch { }
        if ($now -and $now.Status -eq 'Stopped' -and ($now.StartType -eq 'Manual' -or $now.StartType -eq 'Disabled')) {
            Write-Host ($s + ' : changement refusé par Windows (' + $reason + ') ; déjà arrêté en démarrage ' + $now.StartType + ', rien de plus à faire.') -ForegroundColor Yellow
        } else {
            $detail = ''
            if ($now) { $detail = ' (état actuel : ' + $now.Status + ', démarrage ' + $now.StartType + ')' }
            Write-Host ($s + ' : échec - ' + $reason + $detail) -ForegroundColor Red
        }
    }
}
'@
                   Desc    = "ATTENTION : arrête et désactive les services listés par « Vérification des services de télémétrie ». DoSvc (Delivery Optimization) fait exception : Windows refuse souvent de le désactiver complètement, il reste au mieux en démarrage manuel (parfois « Accès refusé », et la ligne de résultat affiche alors son état réel) ; voir « Désactiver Delivery Optimization P2P » juste en dessous pour bloquer le partage. Réduit les données envoyées à Microsoft sans perte de fonction au quotidien. WSearch n'est PAS inclus (voir « Désactiver WSearch » dans Performance)."
                   Help    = "Pour annuler : pour chacun des cinq services, Set-Service -Name <service> -StartupType Manual puis Start-Service -Name <service> (PowerShell administrateur).`n`nAgit sur les 5 services détaillés par le ? de « Vérification des services de télémétrie » : lisez-le avant de tout désactiver.`n`nWSearch en est volontairement exclu (catégorie Performance) : réduire les données envoyées est sans contrepartie, désactiver l'indexation ralentit la recherche.`n`nCas de DoSvc : Windows refuse souvent StartupType Disabled pour ce service ; il reste alors en Manuel, ce qui est attendu. Sur certains builds, tout changement est refusé (« Access denied ») : la commande relit son état et l'affiche en jaune s'il est arrêté en Manual ou Disabled (rien de plus à faire), en rouge sinon. Ce n'est pas un défaut de la Toolbox. Pour bloquer réellement le partage, utilisez « Désactiver Delivery Optimization P2P », qui passe par une stratégie.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-delivery-optimization-p2p-state'
                   Label   = "Delivery Optimization P2P - état"
                   OldLabels = @('Delivery Optimization P2P - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; $val = Get-ItemProperty -Path $path -Name DODownloadMode -ErrorAction SilentlyContinue; $mode = if ($val) { $val.DODownloadMode } else { $null }; if ($null -eq $mode) { $legend = 'non définie par stratégie : défaut de Windows (réglable dans Paramètres, Windows Update, Options avancées, Optimisation de la distribution)' } elseif ($mode -eq 0) { $legend = 'HTTP seul, sans partage P2P' } elseif ($mode -eq 1) { $legend = 'P2P avec le réseau local (LAN) seulement' } elseif ($mode -eq 2) { $legend = 'P2P dans le groupe défini (domaine/DOGroupID)' } elseif ($mode -eq 3) { $legend = 'P2P Internet + LAN - partage possible avec des PC inconnus' } elseif ($mode -eq 99) { $legend = 'Mode simple - HTTP sans P2P (équivalent à 0)' } elseif ($mode -eq 100) { $legend = 'Contournement (BITS) - déconseillé sur Windows 11' } else { $legend = 'valeur non standard (' + $mode + ')' }; Write-Host ('Stratégie Delivery Optimization (DODownloadMode) : ' + $legend) -ForegroundColor Cyan; $svc = Get-Service -Name DoSvc -ErrorAction SilentlyContinue; if ($svc) { Write-Host ('Service DoSvc : ' + $svc.Status + ' / démarrage ' + $svc.StartType) -ForegroundColor Cyan } else { Write-Host 'Service DoSvc introuvable.' -ForegroundColor Yellow } } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Vérifie le mode de partage pair à pair (P2P) de Delivery Optimization pour les mises à jour Windows et les applications du Store, ainsi que l'état du service DoSvc."
                   Help    = "Delivery Optimization répartit le téléchargement des mises à jour entre plusieurs PC : selon le mode, la machine reçoit ET envoie des données, y compris à des PC inconnus sur Internet.`n`nVALEURS (DODownloadMode) :`n0 = HTTP seul, sans P2P (le plus prudent).`n1 = partage sur le réseau local seulement.`n2 = partage dans un groupe défini (entreprise).`n3 = partage étendu à Internet.`n99 = mode simple, équivalent à 0.`n100 = contournement (BITS), déconseillé sur Windows 11.`n`nSans stratégie (cas courant), le réglage de Paramètres > Windows Update > Options avancées > Optimisation de la distribution s'applique." }

                @{ Id      = 'priv-disable-delivery-optimization-p2p'
                   Label   = "Désactiver Delivery Optimization P2P"
                   OldLabels = @('Desactiver Delivery Optimization P2P')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -Name DODownloadMode -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Delivery Optimization limité à HTTP (DODownloadMode=0) : aucun partage P2P, ni envoi ni réception. Le service DoSvc peut continuer à tourner sans effet.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "ATTENTION : bloque le partage P2P de Delivery Optimization par stratégie (DODownloadMode=0) : plus aucun échange avec d'autres PC, ni envoi ni réception. Complète « Désactiver les services de télémétrie », qui ne peut pas toujours arrêter DoSvc."
                   Help    = "Contrairement à « Désactiver les services de télémétrie » (qui ne parvient pas toujours à désactiver DoSvc), cette commande agit sur la stratégie DODownloadMode : le service continue de tourner, mais tout partage entre PC lui est interdit.`n`nPlus fiable dans le temps : Windows peut réactiver un service désactivé (Update Medic, tâches planifiées), souvent lors d'une grosse mise à jour, alors qu'une stratégie est respectée durablement.`n`nLes mises à jour se téléchargent normalement, depuis Microsoft. Pour revenir : supprimez DODownloadMode (ou mettez 1 pour le réseau local seulement).`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-windows-error-reporting-wer-state'
                   Label   = "Rapports d'erreurs Windows (WER) - état"
                   OldLabels = @('Rapports d''erreurs Windows (WER) - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try {
    $settingsKey = 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting'
    $policyKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'
    $setting = Get-ItemProperty -Path $settingsKey -Name Disabled -ErrorAction SilentlyContinue
    $policy = Get-ItemProperty -Path $policyKey -Name Disabled -ErrorAction SilentlyContinue
    $settingState = if ($setting -and $setting.Disabled -eq 1) { 'Désactivé (Disabled = 1)' } else { 'Actif (comportement par défaut)' }
    $policyState = if ($policy -and $policy.Disabled -eq 1) { 'Désactivé par stratégie (Disabled = 1)' } else { 'Non configuré par stratégie' }
    Write-Host ('Réglage WER (Disabled) : ' + $settingState) -ForegroundColor Cyan
    Write-Host ('Stratégie WER (Disabled) : ' + $policyState) -ForegroundColor Cyan
    $svc = Get-Service -Name WerSvc -ErrorAction SilentlyContinue
    if ($svc) { Write-Host ('Service WerSvc : ' + $svc.Status + ' / démarrage ' + $svc.StartType) -ForegroundColor Cyan } else { Write-Host 'Service WerSvc introuvable.' -ForegroundColor Yellow }
} catch {
    Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Vérifie si l'envoi automatique des rapports de plantage à Microsoft (Windows Error Reporting) est bloqué par stratégie, et l'état du service WerSvc."
                   Help    = "Quand une application plante, les rapports d'erreurs Windows (WER) collectent des informations, parfois avec un vidage mémoire, puis proposent de les envoyer à Microsoft.`n`nLe risque est concret : un vidage mémoire peut contenir ce qui s'y trouvait à cet instant (mot de passe saisi, jeton de session, fragments de documents).`n`nLe service WerSvc est déjà couvert par « Désactiver les services de télémétrie » ; la commande vérifie en plus la stratégie Disabled, qui bloque plus largement et reste respectée même si le service redémarre." }

                @{ Id      = 'priv-disable-windows-error-reporting-wer'
                   Label   = "Désactiver les rapports d'erreurs Windows (WER)"
                   OldLabels = @('Desactiver rapports d''erreurs Windows (WER)')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try {
    # Both keys are set: the WER setting and the key written by the "Disable Windows Error Reporting" Group Policy.
    $keys = 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting', 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'
    foreach ($key in $keys) {
        if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
        New-ItemProperty -Path $key -Name Disabled -PropertyType DWord -Value 1 -Force | Out-Null
        $now = (Get-ItemProperty -Path $key -Name Disabled).Disabled
        if ($now -eq 1) {
            Write-Host ('Disabled = 1 écrit sous ' + $key) -ForegroundColor Green
        } else {
            Write-Host ('Disabled vaut ' + $now + ' sous ' + $key + ' - changement non appliqué.') -ForegroundColor Red
        }
    }
} catch {
    Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red
}
'@
                   Desc    = "Bloque l'envoi des rapports de plantage à Microsoft en mettant Disabled=1 dans la clé des rapports d'erreurs et dans sa clé de stratégie de groupe. Complète l'arrêt du service WerSvc fait par « Désactiver les services de télémétrie »."
                   Help    = "Applique Disabled=1 sous HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting et sous HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting (la clé de la stratégie de groupe) : plus complet que l'arrêt du service.`n`nAucune perte pour le diagnostic local : les événements restent dans l'Observateur d'événements ; seul l'envoi à Microsoft est coupé.`n`nPour revenir : supprimez la valeur Disabled (ou mettez 0) sous les deux clés.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-windows-copilot-state'
                   Label   = "Copilot Windows - état"
                   OldLabels = @('Copilot Windows - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $u = Get-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -ErrorAction SilentlyContinue; $m = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -ErrorAction SilentlyContinue; $valU = if ($u) { $u.TurnOffWindowsCopilot } else { 'non défini' }; $valM = if ($m) { $m.TurnOffWindowsCopilot } else { 'non défini' }; Write-Host ('Stratégie utilisateur (HKCU) : ' + $valU) -ForegroundColor Cyan; Write-Host ('Stratégie machine (HKLM) : ' + $valM) -ForegroundColor Cyan; if ($valU -eq 1 -or $valM -eq 1) { Write-Host 'Copilot est désactivé par stratégie.' -ForegroundColor Green } else { Write-Host 'Aucun blocage explicite : Copilot actif par défaut s''il est présent sur ce build.' -ForegroundColor Yellow } } catch { Write-Host 'Vérification des stratégies Copilot impossible.' -ForegroundColor Red }
'@
                   Desc    = "Vérifie si Copilot (l'assistant IA intégré à Windows, distinct de Recall) est bloqué par stratégie, pour l'utilisateur (HKCU) et la machine (HKLM)."
                   Help    = "Copilot est l'assistant conversationnel intégré à Windows. Contrairement à Recall, il ne demande aucun matériel particulier et a été largement déployé sur Windows 11. L'utiliser envoie vos demandes aux services cloud de Microsoft.`n`nLa commande vérifie la stratégie TurnOffWindowsCopilot, le mécanisme officiel qui désactive Copilot au niveau système plutôt que de masquer son icône.`n`nVALEURS : 1 = désactivé par stratégie. 0 ou « non défini » = aucun blocage ; Copilot peut alors être actif.`n`nSa mise en œuvre évolue avec les versions de Windows : vérifiez si le comportement observé diffère." }

                @{ Id      = 'priv-disable-windows-copilot'
                   Label   = "Désactiver Copilot Windows"
                   OldLabels = @('Desactiver Copilot Windows')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot')) { New-Item -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -Force | Out-Null }; New-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -PropertyType DWord -Value 1 -Force | Out-Null; if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' -Name TurnOffWindowsCopilot -PropertyType DWord -Value 1 -Force | Out-Null; Write-Host 'Copilot désactivé par stratégie (HKCU + HKLM). Rouvrez la session.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Bloque Copilot par stratégie explicite (HKCU + HKLM), le mécanisme officiel documenté par Microsoft. Une reconnexion ou un redémarrage peut être nécessaire pour que l'interface en tienne compte."
                   Help    = "Crée TurnOffWindowsCopilot sous HKCU et HKLM, le mécanisme officiel employé par les outils d'entreprise.`n`nSelon la façon dont Copilot est distribué (intégré ou installé depuis le Store), la stratégie peut ne pas couvrir tous les points d'entrée : vérifiez avec l'état « Copilot Windows - état » après redémarrage.`n`nPour revenir : supprimez TurnOffWindowsCopilot (ou mettez 0) dans les deux clés, puis rouvrez la session.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-residual-edge-telemetry-state'
                   Label   = "Télémétrie résiduelle Edge - état"
                   OldLabels = @('Telemetrie residuelle Edge - etat')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $p = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -ErrorAction SilentlyContinue; $names = 'MetricsReportingEnabled','PersonalizationReportingEnabled'; foreach ($n in $names) { $v = $p.$n; $display = if ($null -ne $v) { $v } else { 'non défini' }; Write-Host ($n + ' = ' + $display) -ForegroundColor Cyan } } catch { Write-Host 'Clé de stratégie Edge introuvable : aucun réglage imposé.' -ForegroundColor Yellow }
'@
                   Desc    = "Vérifie deux stratégies Edge liées à l'envoi de statistiques d'usage et de diagnostic à Microsoft. Utile dès que Edge reste installé (composant système de Windows 11), même si un autre navigateur est utilisé : Edge peut tourner en arrière-plan (mises à jour, WebView2, démarrage rapide)."
                   Help    = "Détail des deux réglages :`n`nMetricsReportingEnabled`nEnvoi par Edge des statistiques d'usage et rapports de plantage à Microsoft.`n`nPersonalizationReportingEnabled`nUtilisation des données Edge pour personnaliser le contenu (suggestions, offres, Microsoft Rewards).`n`nEdge reste un composant de Windows 11 même avec un autre navigateur par défaut (mises à jour, WebView2) et peut continuer à envoyer des données sans ces stratégies.`n`nVALEURS (les deux) : 0 = désactivé, 1 ou « non défini » = actif." }

                @{ Id      = 'priv-disable-residual-edge-telemetry'
                   Label   = "Désactiver la télémétrie résiduelle Edge"
                   OldLabels = @('Desactiver telemetrie residuelle Edge')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
try { if (-not (Test-Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge')) { New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Force | Out-Null }; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name MetricsReportingEnabled -PropertyType DWord -Value 0 -Force | Out-Null; New-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name PersonalizationReportingEnabled -PropertyType DWord -Value 0 -Force | Out-Null; Write-Host 'Télémétrie résiduelle Edge désactivée par stratégie.' -ForegroundColor Green } catch { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Applique MetricsReportingEnabled=0 et PersonalizationReportingEnabled=0 sous HKLM\SOFTWARE\Policies\Microsoft\Edge : réduit les statistiques et données de personnalisation envoyées par Edge, sans le désinstaller ni toucher aux autres navigateurs."
                   Help    = "Crée la clé de stratégie Edge si besoin et applique les deux valeurs détaillées dans « Télémétrie résiduelle Edge - état ».`n`nN'affecte qu'Edge : aucun effet sur les autres navigateurs ni sur la navigation dans Edge.`n`nPour revenir : supprimez les deux valeurs (ou mettez 1) dans la clé de stratégie Edge.`n`nREMARQUE : cette annulation revient aux valeurs par défaut de Windows ou à des valeurs fixes, pas forcément à ce que vous aviez avant. Notez l'état actuel avant de lancer la commande." }

                @{ Id      = 'priv-onedrive-sync-startup-state'
                   Label   = "OneDrive - état synchronisation/démarrage"
                   OldLabels = @('OneDrive - etat synchronisation/demarrage')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { $proc = Get-Process -Name OneDrive -ErrorAction SilentlyContinue; $processState = if ($proc) { 'en cours' } else { 'non lancé' }; $run = Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name OneDrive -ErrorAction SilentlyContinue; $startupState = if ($run) { 'démarrage automatique actif' } else { 'pas de démarrage automatique détecté' }; $pol = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' -Name DisableFileSyncNGSC -ErrorAction SilentlyContinue; $policyState = if ($pol -and $pol.DisableFileSyncNGSC -eq 1) { 'synchronisation bloquée par stratégie' } else { 'aucun blocage par stratégie' }; Write-Host ('Processus OneDrive : ' + $processState) -ForegroundColor Cyan; Write-Host ('Démarrage automatique : ' + $startupState) -ForegroundColor Cyan; Write-Host ('Stratégie de synchronisation : ' + $policyState) -ForegroundColor Cyan } catch { Write-Host ('Erreur : ' + $_.Exception.Message) -ForegroundColor Red }
'@
                   Desc    = "Vérifie d'un coup d'œil si OneDrive est en cours d'exécution, s'il démarre avec la session et si la synchronisation est bloquée par stratégie. Utile pour confirmer l'état réel avant d'agir."
                   Help    = "Trois vérifications indépendantes :`n`nProcessus OneDrive`nOneDrive.exe tourne-t-il en ce moment ?`n`nDémarrage automatique`nUne entrée existe-t-elle dans la clé Run de l'utilisateur (HKCU) ?`n`nStratégie de synchronisation (DisableFileSyncNGSC)`nLa stratégie officielle de blocage est-elle appliquée à la machine (HKLM) ?`n`nUn processus peut tourner alors que la synchronisation est bloquée, et une entrée de démarrage peut exister sans processus." }

                @{ Id      = 'priv-disable-onedrive-sync'
                   Label   = "Désactiver la synchronisation OneDrive"
                   OldLabels = @('Desactiver synchronisation OneDrive')
                   Risk    = 'Modify'
                   Confirm = $true
                   Script  = @'
$ErrorActionPreference = 'Stop'
$policy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive'
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$blocked = $false
try {
    if (-not (Test-Path $policy)) { New-Item -Path $policy -Force | Out-Null }
    New-ItemProperty -Path $policy -Name DisableFileSyncNGSC -PropertyType DWord -Value 1 -Force | Out-Null
    if ((Get-ItemProperty -Path $policy -Name DisableFileSyncNGSC).DisableFileSyncNGSC -ne 1) { throw 'la valeur n''a pas été écrite' }
    $blocked = $true
    Write-Host 'Stratégie de synchronisation : bloquée.' -ForegroundColor Green
} catch { Write-Host ('Stratégie de synchronisation : ÉCHEC, rien d''autre n''a été modifié - ' + $_.Exception.Message) -ForegroundColor Red }
if ($blocked) {
    try {
        if ((Get-ItemProperty -Path $run).PSObject.Properties.Name -contains 'OneDrive') {
            Remove-ItemProperty -Path $run -Name OneDrive
            if ((Get-ItemProperty -Path $run).PSObject.Properties.Name -contains 'OneDrive') { throw 'l''entrée est toujours là' }
            Write-Host 'Démarrage automatique : retiré.' -ForegroundColor Green
        } else { Write-Host 'Démarrage automatique : il n''y avait pas d''entrée.' -ForegroundColor Green }
    } catch { Write-Host ('Démarrage automatique : ÉCHEC - ' + $_.Exception.Message) -ForegroundColor Red }
    try {
        if (@(Get-Process | Where-Object { $_.Name -eq 'OneDrive' }).Count -eq 0) {
            Write-Host 'Processus OneDrive : non lancé.' -ForegroundColor Green
        } else {
            Stop-Process -Name OneDrive -Force
            Start-Sleep -Seconds 1
            if (@(Get-Process | Where-Object { $_.Name -eq 'OneDrive' }).Count -eq 0) { Write-Host 'Processus OneDrive : arrêté.' -ForegroundColor Green }
            else { Write-Host 'Processus OneDrive : toujours en cours.' -ForegroundColor Yellow }
        }
    } catch { Write-Host ('Processus OneDrive : arrêt impossible - ' + $_.Exception.Message) -ForegroundColor Red }
}
'@
                   Desc    = "ATTENTION : bloque la synchronisation OneDrive par stratégie machine (DisableFileSyncNGSC), retire le démarrage automatique de l'utilisateur courant et arrête le processus. Ne désinstalle pas OneDrive : le composant reste présent mais inactif."
                   Help    = "Trois actions pour un blocage durable :`n`n1. DisableFileSyncNGSC=1 sous HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive : la stratégie officielle, pour tous les utilisateurs.`n`n2. Suppression de l'entrée OneDrive de la clé Run (HKCU).`n`n3. Arrêt du processus OneDrive s'il tourne.`n`nOneDrive n'est pas désinstallé et les fichiers déjà synchronisés ne sont pas touchés. Pour revenir : supprimez DisableFileSyncNGSC (ou mettez 0) et relancez OneDrive à la main ; le démarrage automatique ne revient pas seul." }

            )
        }
        @{
            Name = 'Divers'
            Commands = @(
                @{ Id      = 'misc-battery-report'
                   Label   = "Rapport batterie"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'battery-report.html'
powercfg /batteryreport /output $out
if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)) {
    Start-Process $out
} else {
    Write-Host 'Rapport batterie impossible à générer (pas de batterie sur ce PC ?).' -ForegroundColor Yellow
}
'@
                   Desc    = "Génère un rapport HTML détaillé sur l'usure de la batterie (capacité actuelle et d'origine, historique d'utilisation) et l'ouvre automatiquement." }

                @{ Id      = 'misc-power-diagnostic-report'
                   Label   = "Rapport de diagnostic énergie"
                   OldLabels = @('Rapport diagnostic energie')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'energy-report.html'
powercfg /energy /output $out
if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $out)) {
    Start-Process $out
} else {
    Write-Host 'Rapport de diagnostic énergie impossible à générer.' -ForegroundColor Yellow
}
'@
                   Desc    = "Analyse le système pendant 60 secondes et génère un rapport sur les problèmes d'alimentation et de veille (pilotes empêchant la veille, erreurs USB, etc.)." }

                @{ Id      = 'misc-instant-cpu-load'
                   Label   = "Charge CPU instantanée"
                   OldLabels = @('Charge CPU instantanee')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-CimInstance Win32_Processor | Select-Object LoadPercentage
'@
                   Desc    = "Affiche le pourcentage d'utilisation du processeur au moment de l'exécution. Un simple instantané, pas une surveillance continue." }

                @{ Id      = 'misc-disk-space-get-volume'
                   Label   = "Espace disque (Get-Volume)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-Volume
'@
                   Desc    = "Liste toutes les partitions avec leur espace libre et total dans un format lisible, plus rapide à lire que l'Explorateur." }

                @{ Id      = 'misc-available-power-states'
                   Label   = "États d'alimentation disponibles"
                   OldLabels = @('Etats d''alimentation disponibles')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'powercfg /a'
                   Desc    = "Affiche les états de veille et de veille prolongée disponibles sur la machine, et pourquoi certains ne le sont pas (utile pour diagnostiquer S3 / Modern Standby)." }

                @{ Id      = 'misc-restart-pc'
                   Label   = "Redémarrer le PC"
                   OldLabels = @('Redemarrer le PC')
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'shutdown /r /t 0'
                   Desc    = "ATTENTION : redémarre la machine IMMÉDIATEMENT, sans délai. Ferme toutes les applications ouvertes sans leur demander confirmation."
                   Help    = "Différence avec un redémarrage classique : /t 0 (aucun délai) ne laisse PAS aux applications le temps de proposer d'enregistrer.`n`nConcrètement : tout document non enregistré au moment du clic (fichier Office, code, formulaire Web) est perdu sans avertissement. À utiliser seulement si votre travail est enregistré." }

                @{ Id      = 'misc-shut-down-pc'
                   Label   = "Éteindre le PC"
                   OldLabels = @('Eteindre le PC')
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Cmd     = 'shutdown /s /t 0'
                   Desc    = "ATTENTION : éteint la machine IMMÉDIATEMENT, sans délai. Ferme toutes les applications ouvertes sans leur demander confirmation."
                   Help    = "Même logique que le redémarrage, pour un arrêt complet : aucun délai, donc aucune invite d'enregistrement. Tout document non enregistré est perdu.`n`nDifférence avec la veille : c'est une extinction complète ; au prochain démarrage, Windows se charge entièrement. À utiliser en connaissance de cause." }

                @{ Id      = 'misc-directx-report-dxdiag'
                   Label   = "Rapport DirectX (dxdiag)"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$out = Join-Path $env:TEMP 'dxdiag.txt'
if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Force -ErrorAction SilentlyContinue }
Write-Host 'Génération du rapport DirectX (jusqu''à une minute)...' -ForegroundColor Cyan
Start-Process dxdiag -ArgumentList '/t', $out -Wait
$deadline = (Get-Date).AddSeconds(90)
while (((Get-Date) -lt $deadline) -and (-not (Test-Path -LiteralPath $out))) { Start-Sleep -Seconds 1 }
if (Test-Path -LiteralPath $out) {
    Start-Sleep -Seconds 2
    Start-Process notepad $out
} else {
    Write-Host 'Le rapport DirectX n''a pas été généré.' -ForegroundColor Red
}
'@
                   Desc    = "Génère le rapport de diagnostic DirectX (GPU, pilotes, version DirectX) et l'ouvre dans le Bloc-notes. Utile pour les problèmes de jeu." }

                @{ Id      = 'misc-windows-activation-status'
                   Label   = "État d'activation de Windows"
                   OldLabels = @('Etat activation Windows')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'slmgr /xpr'
                   Desc    = "Affiche l'état d'activation de Windows dans une fenêtre (comportement normal de slmgr : ce n'est pas une erreur si la console reste vide)." }

                @{ Id      = 'misc-empty-the-recycle-bin'
                   Label   = "Vider la corbeille"
                   Risk    = 'Disruptive'
                   Confirm = $true
                   Script  = @'
try { Clear-RecycleBin -Confirm:$false -ErrorAction Stop; Write-Host 'Corbeille vidée.' -ForegroundColor Green } catch { if ($_.Exception -is [System.ComponentModel.Win32Exception] -and $_.Exception.NativeErrorCode -eq 2) { Write-Host 'Corbeille vidée.' -ForegroundColor Green } else { Write-Host ('Échec : ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "ATTENTION : supprime définitivement tout le contenu de la Corbeille, sans récupération possible. En cas de doute, vérifiez son contenu avant."
                   Help    = "Clear-RecycleBin vide la Corbeille de TOUS les lecteurs à la fois, sans choix fichier par fichier. Les fichiers ne sont pas déplacés : leur espace est marqué comme libre.`n`nC'est réellement irréversible en usage normal : seul un outil de récupération spécialisé pourrait éventuellement retrouver quelque chose, sans garantie. Vérifiez la Corbeille AVANT de lancer la commande." }

                @{ Id      = 'misc-general-system-information'
                   Label   = "Informations système générales"
                   OldLabels = @('Informations systeme generales')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
$reg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
[PSCustomObject]@{OS=$os.Caption;Version=$reg.DisplayVersion;Build=($os.BuildNumber.ToString() + '.' + $reg.UBR.ToString());Manufacturer=$cs.Manufacturer;Model=$cs.Model;InstallDate=$os.InstallDate} | Format-List
'@
                   Desc    = "La carte d'identité rapide de la machine (édition, version, build de Windows, fabricant, modèle, date d'installation). Utilise Win32_OperatingSystem.Caption + DisplayVersion/UBR du registre plutôt que WindowsProductName (défaut connu de Microsoft : la clé ProductName reste figée sur « Windows 10 » même sous Windows 11 à jour, et Get-ComputerInfo en hérite)." }

                @{ Id      = 'misc-open-maintenance-reports'
                   Label   = "Ouvrir Rapports_Maintenance"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$root = $env:TOOLBOX_REPORTS
if (-not $root) { $root = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Rapports_Maintenance' }
if (-not (Test-Path -LiteralPath $root)) { New-Item -ItemType Directory -Path $root -Force | Out-Null }
Invoke-Item -LiteralPath $root
'@
                   Desc    = "Ouvre directement le dossier où arrivent tous les rapports HTML/JSON de la suite de scripts de maintenance." }

                @{ Id      = 'misc-active-powershell-version'
                   Label   = "Version PowerShell active"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
$PSVersionTable
(Get-Command powershell.exe).Source
'@
                   Desc    = "Affiche la version exacte de PowerShell lancée par « powershell.exe » sur cette machine et le chemin complet de l'exécutable. Utile pour vérifier s'il pointe vers PowerShell 7 ou Windows PowerShell 5.1 (les deux peuvent coexister selon le PATH)." }

                @{ Id      = 'misc-environment-variables'
                   Label   = "Variables d'environnement"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
Get-ChildItem Env: | Sort-Object Name | Format-Table -AutoSize
'@
                   Desc    = "Liste toutes les variables d'environnement actives (PATH, TEMP, USERPROFILE, etc.), triées par nom. Diagnostic simple et pratique pour vérifier le PATH ou une variable sans ouvrir les Propriétés système." }

                @{ Id      = 'misc-unexpected-shutdown-restart-history'
                   Label   = "Historique des arrêts/redémarrages inattendus"
                   OldLabels = @('Historique arrets/redemarrages inattendus')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,6008} -MaxEvents 10 -ErrorAction Stop | Select-Object TimeCreated,Id,@{N='Type';E={if ($_.Id -eq 41) { 'Kernel-Power (coupure brutale : courant, plantage matériel, arrêt forcé)' } else { 'EventLog 6008 (arrêt non prévu détecté par Windows au démarrage suivant)' }}} | Format-Table -AutoSize } catch { if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { Write-Host 'Aucun arrêt ou redémarrage inattendu dans le journal Système (bon signe).' -ForegroundColor Green } else { Write-Host ('Lecture du journal impossible : ' + $_.Exception.Message) -ForegroundColor Red } }
'@
                   Desc    = "Liste les 10 derniers arrêts ou redémarrages inattendus du journal Système (événement 41 Kernel-Power = coupure brutale sans arrêt propre, événement 6008 = arrêt précédent non prévu détecté au démarrage). Distinct des « Erreurs système récentes » : cible les coupures et plantages, signe fort d'un problème de matériel, d'alimentation ou de pilote de bas niveau. Message clair si aucun événement n'est trouvé."
                   Help    = "Les deux événements signalent un arrêt qui n'a PAS suivi la séquence normale.`n`nÉvénement 41 (Kernel-Power) : noté au démarrage suivant quand la session précédente n'a pas signalé son arrêt : coupure de courant, appui long sur le bouton, plantage total, alimentation défaillante ou surchauffe.`n`nÉvénement 6008 (EventLog) : constat similaire, émis par le service EventLog ; les deux apparaissent en général ensemble.`n`nUn événement isolé n'est pas inquiétant. La RÉPÉTITION l'est : alimentation vieillissante, surchauffe (vérifiez les températures) ou pilote instable (GPU, chipset). Sans rapport avec un redémarrage ou un arrêt volontaire." }

                @{ Id      = 'misc-time-synchronization'
                   Label   = "Synchronisation de l'heure"
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Cmd     = 'w32tm /query /status'
                   Desc    = "Affiche l'état de la synchronisation de l'horloge : source de temps actuelle (serveur NTP, matériel...), dernier décalage mesuré et fréquence de synchronisation. Un décalage important peut provoquer des échecs silencieux d'authentification (Kerberos), de connexion TLS ou de tâches planifiées."
                   Help    = "La commande interroge le service Temps Windows (W32Time), qui synchronise l'horloge avec un serveur NTP (time.windows.com par défaut) à faible fréquence, ce qui suffit sur du matériel récent.`n`nSi elle renvoie « le service n'a pas été démarré », le service est arrêté : il démarre souvent à la demande, ce qui est normal.`n`nUn décalage de quelques centaines de millisecondes est sans conséquence. Plusieurs secondes ou plus peuvent provoquer des échecs d'authentification Kerberos (tolérance par défaut : 5 minutes) ou des erreurs de certificats TLS." }

                @{ Id      = 'misc-installed-printers'
                   Label   = "Imprimantes installées"
                   OldLabels = @('Imprimantes installees')
                   Risk    = 'ReadOnly'
                   Confirm = $false
                   Script  = @'
try { Get-Printer -ErrorAction Stop | Select-Object Name,DriverName,PortName,Shared | Format-Table -AutoSize } catch { Write-Host 'Aucune imprimante trouvée ou module PrintManagement indisponible.' -ForegroundColor Yellow }
'@
                   Desc    = "Liste les imprimantes installées (physiques, virtuelles comme Microsoft Print to PDF, et réseau) avec leur pilote, leur port et leur partage sur le réseau."
                   Help    = "Comprend les imprimantes physiques (USB, réseau) et les imprimantes virtuelles de Windows (Microsoft Print to PDF, XPS Document Writer), normales et présentes par défaut.`n`nLa colonne Shared indique si l'imprimante est partagée sur le réseau : utile pour évaluer l'exposition, comme « Partages réseau actifs » (un pilote d'imprimante partagée ancien peut être un vecteur d'attaque, cf. PrintNightmare)." }

            )
        }
    )
}

# SIG # Begin signature block
# MIIFwgYJKoZIhvcNAQcCoIIFszCCBa8CAQExDzANBglghkgBZQMEAgEFADB5Bgor
# BgEEAYI3AgEEoGswaTA0BgorBgEEAYI3AgEeMCYCAwEAAAQQH8w7YFlLCE63JNLG
# KX7zUQIBAAIBAAIBAAIBAAIBADAxMA0GCWCGSAFlAwQCAQUABCA5CRPKpUah1ncs
# 1E4C53uOtiYY8QXgxFdyA4XzhytXNqCCAygwggMkMIICDKADAgECAhB6X4r8AlBU
# p0MV3JpMuQ6sMA0GCSqGSIb3DQEBCwUAMCoxKDAmBgNVBAMMH05lcGhyZW4gUG93
# ZXJTaGVsbCBDb2RlIFNpZ25pbmcwHhcNMjYwNzA0MDIzMzIwWhcNMzEwNzA0MDI0
# MzIwWjAqMSgwJgYDVQQDDB9OZXBocmVuIFBvd2VyU2hlbGwgQ29kZSBTaWduaW5n
# MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA1JnV5AocUnAMNIG3nYF9
# 5mOQz5NzMYJqc9D6mq3pjRlmuYIgvYEuJL5dvt8eoAiUKd+XHTaY5wl+zt7LUon+
# TmEldVwfrYvROpI+5TDyBRc5BzY4uACsA4JUM4ienjX04BBKT3uH6JwHzBluWqcG
# Xrg16NqzDiae7WNzVrev+BME00mgSvBo3hKp3sHIvFQaAmjGXLyJd+llfnBpmoD9
# JnOxMKO7VFIlhAz5cEUnFu/xDLHgARdBUfXA5odScWKiDvygNZsH1vHo07Oo7pDK
# awR3bT6lcXWRXSUmawgE1mZra+b9qpeNol+5J+86zN83RccBKZBUtQQoyy+cv20x
# VQIDAQABo0YwRDAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwMw
# HQYDVR0OBBYEFNxVaDYoNv8UXQWnbtEy/DTaQHjYMA0GCSqGSIb3DQEBCwUAA4IB
# AQCE4NqZbeximmbNEORyLxvIYiMQwP59B9R95blQQ/zugPSt4wab61yBbgO1E3mH
# mUdN0fCHhN/u0uB7h7ZBYw1w4hnzoiBac4UYzsXH4/D41gBjutbtDllRy6/zs3dl
# /hbbHAmwKXdjNVLG9cPkpWlkvKR1DJLMugU2uj+S6k+U7DfHo76sbAKqiu3biXtd
# mao6PP99EU7JBYZjsJ+BsnYcZ2KcnZ8TKiRuhSXoxAyPman7Z0BVo1H2O+fxd96b
# 4W8VclmpFh7T2CyRAHolwEy5coFYyueisO0PZg+nKwXr66+m1T1CBLQYwh79/SKO
# wGUJyU5RtTryD+hfLwkTQKVCMYIB8DCCAewCAQEwPjAqMSgwJgYDVQQDDB9OZXBo
# cmVuIFBvd2VyU2hlbGwgQ29kZSBTaWduaW5nAhB6X4r8AlBUp0MV3JpMuQ6sMA0G
# CWCGSAFlAwQCAQUAoIGEMBgGCisGAQQBgjcCAQwxCjAIoAKAAKECgAAwGQYJKoZI
# hvcNAQkDMQwGCisGAQQBgjcCAQQwHAYKKwYBBAGCNwIBCzEOMAwGCisGAQQBgjcC
# ARUwLwYJKoZIhvcNAQkEMSIEIMMIY0jvSKrT/TkH3a02ag25esyENj81a6JjCcSX
# Hm0tMA0GCSqGSIb3DQEBAQUABIIBAM2lMGGjtv/vnsVmAuHGR2J4rSsrGeTsTI4S
# hwxS+DvANMYFXW1qhabxTisv74Va9qa5pp9BIc4AuGlZQh8qXqo+Zt5bTpwYXvyE
# Ic1n1qTTQHmSWABPS3Kd8fI52ZWCIHrEZMi6fRg0ourH+GeErlWkDBuFxKKsCEwr
# boWvbDKYiC1VMRDwTNhajtWU1yIXngUQkCF0roh+otiZgyly38DyhoXxYkIhQysv
# RKZoNiv80w/QSl4HYJ+8jxg3+glUNZeQDP8PLTnHl0F2v+5ACo8/sjfXta3GFT5k
# nbeyKUxD7h8l2+Pob9Wh2xiURD5oJEs7gknKQUdPksv0GJAhTa4=
# SIG # End signature block
