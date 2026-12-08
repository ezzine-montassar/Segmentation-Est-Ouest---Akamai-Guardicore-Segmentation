<#
.SYNOPSIS
    Cree l'utilisateur employe1 et le partage reseau DocumentsRH.
.DESCRIPTION
    Etape 4 de la construction du serveur srv-rh01 (livrable IV, section 1.2.1).
    - Cree le compte local employe1 utilise par le poste client pour acceder au partage
    - Cree le dossier C:\Partages\DocumentsRH
    - Publie le partage SMB DocumentsRH avec un acces en modification pour employe1
.NOTES
    A lancer en tant qu'administrateur. Le mot de passe est demande a l'execution.
#>

$ErrorActionPreference = "Stop"

$Utilisateur = "employe1"
$Dossier     = "C:\Partages\DocumentsRH"
$NomPartage  = "DocumentsRH"

Write-Host "[1/3] Creation de l'utilisateur $Utilisateur..." -ForegroundColor Cyan
if (-not (Get-LocalUser -Name $Utilisateur -ErrorAction SilentlyContinue)) {
    $mdp = Read-Host -AsSecureString "Mot de passe pour $Utilisateur"
    New-LocalUser -Name $Utilisateur -Password $mdp | Out-Null
    Write-Host "      $Utilisateur cree" -ForegroundColor Green
} else {
    Write-Host "      $Utilisateur existe deja" -ForegroundColor Yellow
}

Write-Host "[2/3] Creation du dossier $Dossier..." -ForegroundColor Cyan
if (-not (Test-Path $Dossier)) { New-Item $Dossier -ItemType Directory | Out-Null }

Write-Host "[3/3] Publication du partage $NomPartage..." -ForegroundColor Cyan
if (-not (Get-SmbShare -Name $NomPartage -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name $NomPartage -Path $Dossier -ChangeAccess $Utilisateur | Out-Null
    Write-Host "      \\$env:COMPUTERNAME\$NomPartage publie" -ForegroundColor Green
} else {
    Write-Host "      Partage $NomPartage deja publie" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Termine. Etape suivante : .\06-ouvrir-pare-feu.ps1" -ForegroundColor Green
