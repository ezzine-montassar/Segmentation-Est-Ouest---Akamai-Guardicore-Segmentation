<#
.SYNOPSIS
    Installe le generateur de flux legitimes sur cl-rh01.
.DESCRIPTION
    1. Cree le dossier C:\Lab et y copie generer_flux.ps1
    2. Enregistre le mot de passe de employe1 (compte du serveur) dans un
       fichier chiffre, lisible uniquement par VOTRE compte sur CETTE machine
    3. Cree une tache planifiee qui lance generer_flux.ps1 toutes les 5 minutes
.NOTES
    A lancer UNE FOIS, dans PowerShell ouvert en tant qu'administrateur,
    connecte avec le compte qui executera la tache (admin.lab),
    depuis le dossier qui contient generer_flux.ps1.

    Reproduit de l'annexe A du livrable IV.
#>

$ErrorActionPreference = "Stop"   # toute erreur arrete le script (pas de faux "OK")

$DossierLab = "C:\Lab"
$NomServeur = "SRV-LAB-01"      # nom d'hote reel de srv-rh01
$NomTache   = "Lab-Flux-Legitimes-PortailRH"
$Intervalle = 5                   # minutes

# ---------------------------------------------------------------- 1. Dossier et script
if (-not (Test-Path $DossierLab)) { New-Item $DossierLab -ItemType Directory | Out-Null }

$source = Join-Path $PSScriptRoot "generer_flux.ps1"
if (-not (Test-Path $source)) { throw "generer_flux.ps1 introuvable a cote de ce script ($PSScriptRoot)." }

$destination = Join-Path $DossierLab "generer_flux.ps1"
if ((Resolve-Path $source).Path -ieq $destination) {
    Write-Host "[1/3] generer_flux.ps1 est deja dans $DossierLab" -ForegroundColor Green
} else {
    Copy-Item $source $destination -Force
    Write-Host "[1/3] Script copie dans $DossierLab" -ForegroundColor Green
}

# ---------------------------------------------------------------- 2. Identifiants employe1 (chiffres DPAPI)
$credEmploye = Get-Credential -UserName "$NomServeur\employe1" -Message "Mot de passe du compte employe1 du serveur (acces au partage DocumentsRH)"
$credEmploye | Export-Clixml -Path (Join-Path $DossierLab "employe1.cred.xml")
Write-Host "[2/3] Identifiants de employe1 enregistres (chiffres pour $env:USERNAME sur $env:COMPUTERNAME)" -ForegroundColor Green

# ---------------------------------------------------------------- 3. Tache planifiee
# La tache s'execute sous VOTRE compte (le seul capable de dechiffrer le fichier
# d'identifiants), meme quand vous n'etes pas connecte.
# USERDOMAIN = domaine (ex. LABDOM) si le compte est un compte de domaine,
# ou nom de la machine si c'est un compte local : fonctionne dans les deux cas.
$credTache = Get-Credential -UserName "$env:USERDOMAIN\$env:USERNAME" -Message "Mot de passe de VOTRE compte Windows (pour executer la tache planifiee)"

$action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$DossierLab\generer_flux.ps1`""

$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) `
    -RepetitionInterval (New-TimeSpan -Minutes $Intervalle)

$reglage = New-ScheduledTaskSettingsSet -StartWhenAvailable -DontStopIfGoingOnBatteries -AllowStartIfOnBatteries `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 4) -MultipleInstances IgnoreNew

Unregister-ScheduledTask -TaskName $NomTache -Confirm:$false -ErrorAction SilentlyContinue

Register-ScheduledTask -TaskName $NomTache -Action $action -Trigger $trigger -Settings $reglage `
    -User $credTache.UserName -Password $credTache.GetNetworkCredential().Password `
    -Description "Genere les flux legitimes F01, F02, F03, F04, F07, F10 pour Guardicore Reveal" | Out-Null

Write-Host "[3/3] Tache '$NomTache' creee : premiere execution dans 1 minute, puis toutes les $Intervalle minutes" -ForegroundColor Green
Write-Host ""
Write-Host "Suivi  : Get-Content $DossierLab\trafic.log -Tail 20 -Wait"
Write-Host "Arret  : Disable-ScheduledTask -TaskName '$NomTache'"
Write-Host "Suppr. : Unregister-ScheduledTask -TaskName '$NomTache' -Confirm:`$false"
