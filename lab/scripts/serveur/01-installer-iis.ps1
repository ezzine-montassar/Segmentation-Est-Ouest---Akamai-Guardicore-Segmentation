<#
.SYNOPSIS
    Installe IIS avec ASP classique et prepare le dossier racine du site PortailRH.
.DESCRIPTION
    Etape 1 de la construction du serveur srv-rh01 (livrable IV, section 1.2.1).
    - Installe le role Web-Server, le composant Web-ASP et la console de gestion
    - Cree le dossier C:\inetpub\wwwroot\rh qui hebergera default.asp
.NOTES
    A lancer dans une session PowerShell ouverte en tant qu'administrateur,
    sur le serveur uniquement. Environnement de test : ne pas executer en production.
#>

$ErrorActionPreference = "Stop"

$RacineSite = "C:\inetpub\wwwroot\rh"

Write-Host "[1/2] Installation d'IIS avec ASP classique..." -ForegroundColor Cyan
Install-WindowsFeature Web-Server, Web-ASP, Web-Mgmt-Console -IncludeManagementTools

Write-Host "[2/2] Creation du dossier racine du site..." -ForegroundColor Cyan
if (-not (Test-Path $RacineSite)) {
    New-Item $RacineSite -ItemType Directory | Out-Null
    Write-Host "      $RacineSite cree" -ForegroundColor Green
} else {
    Write-Host "      $RacineSite existe deja" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Termine. Etape suivante : .\02-configurer-sqlserver.ps1" -ForegroundColor Green
