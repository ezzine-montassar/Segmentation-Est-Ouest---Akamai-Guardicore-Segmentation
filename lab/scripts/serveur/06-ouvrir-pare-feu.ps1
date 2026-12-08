<#
.SYNOPSIS
    Ouvre le pare-feu Windows sur les seuls ports metier du laboratoire.
.DESCRIPTION
    Etape 5 de la construction du serveur srv-rh01 (livrable IV, section 1.2.1).
      - TCP 80  : portail web IIS
      - Partage de fichiers et d'imprimantes (SMB 445)
      - Bureau a distance (RDP 3389), et activation des connexions RDP

    AUCUNE REGLE POUR LE PORT 1433 : SQL Server n'est utilise qu'en local,
    par le site IIS et par SSMS executes sur le serveur. C'est ce choix qui
    supprime du reseau le port le plus convoite du perimetre.

    Le pare-feu local et la politique Guardicore sont deux couches distinctes :
    ce script ouvre le strict necessaire cote hote, la politique de segmentation
    decide ensuite QUI peut s'y connecter.
.NOTES
    A lancer en tant qu'administrateur.
#>

$ErrorActionPreference = "Stop"

Write-Host "[1/3] Regle de pare-feu pour le portail web (TCP 80)..." -ForegroundColor Cyan
if (-not (Get-NetFirewallRule -DisplayName "Lab-Web" -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName "Lab-Web" -Direction Inbound `
        -Protocol TCP -LocalPort 80 -Action Allow | Out-Null
    Write-Host "      Regle Lab-Web creee" -ForegroundColor Green
} else {
    Write-Host "      Regle Lab-Web existe deja" -ForegroundColor Yellow
}

Write-Host "[2/3] Activation du partage de fichiers et du Bureau a distance..." -ForegroundColor Cyan
# Les noms des groupes dependent de la langue du systeme : les deux sont tentes.
foreach ($groupe in @("File and Printer Sharing", "Partage de fichiers et d'imprimantes")) {
    try { Enable-NetFirewallRule -DisplayGroup $groupe -ErrorAction Stop; break } catch {}
}
foreach ($groupe in @("Remote Desktop", "Bureau a distance", "Bureau à distance")) {
    try { Enable-NetFirewallRule -DisplayGroup $groupe -ErrorAction Stop; break } catch {}
}

Write-Host "[3/3] Autorisation des connexions RDP..." -ForegroundColor Cyan
Set-ItemProperty "HKLM:\System\CurrentControlSet\Control\Terminal Server" `
    -Name fDenyTSConnections -Value 0

Write-Host ""
Write-Host "Termine. Le serveur est pret." -ForegroundColor Green
Write-Host "Verification locale : http://localhost/rh/default.asp"
Write-Host "Depuis le client     : Test-NetConnection <ip-serveur> -Port 80"
