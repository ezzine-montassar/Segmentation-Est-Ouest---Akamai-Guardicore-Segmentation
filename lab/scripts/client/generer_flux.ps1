<#
.SYNOPSIS
    Generateur de flux legitimes - cl-rh01 (perimetre App:PortailRH)
.DESCRIPTION
    Simule l'activite d'un employe et du poste d'administration pour que
    Guardicore Reveal observe uniquement les flux LEGITIMES de la matrice :
        F01  cl-rh01 -> srv-rh01   TCP 80    (portail web HTTP)
        F02  cl-rh01 -> srv-rh01   TCP 445   (partage DocumentsRH)
        F03  cl-rh01 -> srv-rh01   TCP 3389  (RDP de secours, test de connexion)
        F04  cl-rh01 -> DNS             UDP/TCP 53 (192.0.2.2 et 1.1.1.1)
        F10  cl-rh01 -> Centra          TCP 443   (serveur de management)
        F07  cl-rh01 -> Internet        TCP 80/443 (via la passerelle 192.0.2.1)

    Les flux F09 (agent -> agregateur) et F06 (DHCP) sont produits
    automatiquement par Windows et par l'agent : inutile de les simuler.

    Chaque execution ecrit une ligne par flux dans C:\Lab\trafic.log.
.NOTES
    A lancer sur cl-rh01 uniquement.
    Prerequis : installer_generateur.ps1 a ete execute une fois
    (il enregistre le mot de passe de employe1 de facon chiffree).

    Reproduit de l'annexe B du livrable IV.
#>

# ---------------------------------------------------------------- Parametres
$Serveur      = "192.0.2.121"                  # srv-rh01
$NomServeur   = "SRV-LAB-01"                     # nom d'hote reel du serveur
$Portail      = "http://$Serveur/rh/default.asp"
$Partage      = "\\$Serveur\DocumentsRH"
$Centra       = "192.0.2.130"
$DnsInterne   = "192.0.2.2"
$DnsPublic    = "1.1.1.1"
$SiteInternet = "http://www.msftconnecttest.com/connecttest.txt"

$DossierLab   = "C:\Lab"
$FichierCred  = Join-Path $DossierLab "employe1.cred.xml"
$Journal      = Join-Path $DossierLab "trafic.log"

# ---------------------------------------------------------------- Outils
function Write-Journal {
    param([string]$Flux, [string]$Statut, [string]$Detail = "")
    $ligne = "{0}  {1,-4} {2,-7} {3}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Flux, $Statut, $Detail
    Add-Content -Path $Journal -Value $ligne
    Write-Host $ligne
}

function Test-Port {
    param([string]$Hote, [int]$Port, [int]$DelaiMs = 3000)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $tentative = $client.BeginConnect($Hote, $Port, $null, $null)
        $ok = $tentative.AsyncWaitHandle.WaitOne($DelaiMs, $false) -and $client.Connected
        return $ok
    } catch { return $false }
    finally { $client.Close() }
}

if (-not (Test-Path $DossierLab)) { New-Item $DossierLab -ItemType Directory | Out-Null }

# Petit delai aleatoire pour que les flux ne partent pas tous a la meme seconde
Start-Sleep -Seconds (Get-Random -Minimum 0 -Maximum 20)

# ---------------------------------------------------------------- F01 : portail web (HTTP 80)
try {
    $page = Invoke-WebRequest -Uri $Portail -UseBasicParsing -TimeoutSec 10
    $nb = ([regex]::Matches($page.Content, "<tr>")).Count - 1
    Write-Journal "F01" "OK" "Portail RH affiche ($nb employes)"
} catch {
    Write-Journal "F01" "ECHEC" $_.Exception.Message
}

# ---------------------------------------------------------------- F02 : partage DocumentsRH (SMB 445)
try {
    if (-not (Test-Path $FichierCred)) { throw "Identifiants absents : lancez installer_generateur.ps1" }
    $cred = Import-Clixml $FichierCred
    New-PSDrive -Name RHDOC -PSProvider FileSystem -Root $Partage -Credential $cred -ErrorAction Stop | Out-Null

    # Lecture du contenu + ecriture d'un petit fichier de presence (activite realiste)
    $fichiers = (Get-ChildItem RHDOC:\ -ErrorAction Stop | Measure-Object).Count
    $trace = "RHDOC:\activite_cl-rh01.txt"
    Set-Content -Path $trace -Value "Derniere activite : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    Write-Journal "F02" "OK" "Partage lu ($fichiers element(s)) et fichier de presence mis a jour"
} catch {
    Write-Journal "F02" "ECHEC" $_.Exception.Message
} finally {
    Remove-PSDrive -Name RHDOC -ErrorAction SilentlyContinue
}

# ---------------------------------------------------------------- F03 : RDP de secours (TCP 3389)
# Simple test de connexion TCP : cree le flux sans ouvrir de session graphique.
if (Test-Port $Serveur 3389) { Write-Journal "F03" "OK" "Port RDP de srv-rh01 joignable" }
else                         { Write-Journal "F03" "ECHEC" "Port 3389 injoignable" }

# ---------------------------------------------------------------- F04 : DNS interne et public (53)
foreach ($dns in @($DnsInterne, $DnsPublic)) {
    try {
        $r = Resolve-DnsName -Name "www.microsoft.com" -Server $dns -Type A -DnsOnly -ErrorAction Stop |
             Where-Object Type -eq "A" | Select-Object -First 1
        Write-Journal "F04" "OK" "DNS $dns -> $($r.IPAddress)"
    } catch {
        Write-Journal "F04" "ECHEC" "DNS $dns : $($_.Exception.Message)"
    }
}

# ---------------------------------------------------------------- F10 : Centra (TCP 443)
if (Test-Port $Centra 443) { Write-Journal "F10" "OK" "Centra $Centra joignable en 443" }
else                       { Write-Journal "F10" "ECHEC" "Centra $Centra injoignable en 443" }

# ---------------------------------------------------------------- F07 : Internet via la passerelle (80/443)
try {
    Invoke-WebRequest -Uri $SiteInternet -UseBasicParsing -TimeoutSec 10 | Out-Null
    Write-Journal "F07" "OK" "Acces Internet HTTP"
} catch {
    Write-Journal "F07" "ECHEC" "HTTP : $($_.Exception.Message)"
}

if (Test-Port "www.microsoft.com" 443) { Write-Journal "F07" "OK" "Acces Internet HTTPS" }
else                                   { Write-Journal "F07" "ECHEC" "HTTPS vers Internet injoignable" }

Write-Journal "----" "FIN" "Cycle termine"
