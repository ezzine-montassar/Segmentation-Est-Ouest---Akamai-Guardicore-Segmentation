<#
.SYNOPSIS
    Configure SQL Server 2022 Express pour le laboratoire PortailRH.
.DESCRIPTION
    Etape 2 de la construction du serveur srv-rh01 (livrable IV, section 1.2.1).
    Prerequis : SQL Server 2022 Express deja installe (installation "De base"),
    telecharge depuis le site Microsoft.

    Ce script :
      1. active le mode d'authentification mixte (Windows + SQL Server)
      2. donne un mot de passe fort au compte sa et l'active
      3. redemarre le service pour appliquer le mode mixte

    Il reste a faire MANUELLEMENT dans SQL Server Configuration Manager :
      Protocoles pour SQLEXPRESS -> activer TCP/IP
      onglet Adresses IP -> IPAll : vider "Ports dynamiques", mettre 1433 en port TCP
      puis redemarrer le service SQL Server.

    NOTE DE CONCEPTION : le port 1433 n'est volontairement PAS ouvert dans le
    pare-feu (voir 06-ouvrir-pare-feu.ps1). La base n'est interrogee qu'en local
    par le site IIS et par SSMS, dans une session RDP sur le serveur.
.NOTES
    A lancer en tant qu'administrateur. Le mot de passe est demande a l'execution :
    il n'est jamais ecrit dans le script.
#>

$ErrorActionPreference = "Stop"

# Adapter si l'instance porte un autre nom ou une autre version majeure.
# MSSQL16 = SQL Server 2022.
$CheminRegistre = "HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQLServer"
$Instance       = "localhost\SQLEXPRESS"
$Service        = 'MSSQL$SQLEXPRESS'

if (-not (Test-Path $CheminRegistre)) {
    throw "Instance SQL introuvable : $CheminRegistre. Verifier le nom et la version de l'instance."
}

Write-Host "[1/3] Activation du mode mixte (Windows + SQL Server)..." -ForegroundColor Cyan
Set-ItemProperty -Path $CheminRegistre -Name LoginMode -Value 2

Write-Host "[2/3] Mot de passe du compte sa" -ForegroundColor Cyan
$motDePasse = Read-Host -AsSecureString "Mot de passe fort pour le compte sa"
$enClair = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($motDePasse)
)
if ($enClair.Length -lt 12) { throw "Mot de passe trop court : 12 caracteres minimum." }

# Le mot de passe est echappe pour la chaine SQL, puis efface de la memoire.
$enClairSql = $enClair.Replace("'", "''")
sqlcmd -S $Instance -E -Q "ALTER LOGIN sa WITH PASSWORD = '$enClairSql'; ALTER LOGIN sa ENABLE;"
if ($LASTEXITCODE -ne 0) { throw "Echec de la configuration du compte sa." }
Remove-Variable enClair, enClairSql

Write-Host "[3/3] Redemarrage du service SQL Server..." -ForegroundColor Cyan
Restart-Service $Service

Write-Host ""
Write-Host "Termine." -ForegroundColor Green
Write-Host "A FAIRE MANUELLEMENT : activer TCP/IP et fixer le port 1433 dans"
Write-Host "SQL Server Configuration Manager, puis redemarrer le service."
Write-Host "Etape suivante : sqlcmd -S $Instance -E -i .\03-creer-base-rh.sql -v APP_RH_PWD=""<mot_de_passe>"""
