<%@ Language="VBScript" %>
<%
' ---------------------------------------------------------------------------
' Portail RH - page unique du laboratoire PortailRH
' Livrable IV, section 1.2.1, etape 3
'
' A deposer dans C:\inetpub\wwwroot\rh\default.asp
' La directive @Language doit rester la toute premiere ligne du fichier.
'
' AVANT DE DEPLOYER : remplacer REMPLACER_MOT_DE_PASSE par le mot de passe
' du compte app_rh (celui passe en variable APP_RH_PWD a 03-creer-base-rh.sql).
'
' La connexion pointe sur 127.0.0.1 : la base est interrogee EN LOCAL, jamais
' par le reseau. C'est ce choix qui permet de n'ouvrir aucune regle de
' segmentation pour le port 1433.
' ---------------------------------------------------------------------------
%>
<html><body><h2>Portail RH - 6NLG</h2>
<%
Set cn = Server.CreateObject("ADODB.Connection")
cn.Open "Provider=SQLOLEDB;Data Source=tcp:127.0.0.1,1433;Initial Catalog=RH_DB;User ID=app_rh;Password=REMPLACER_MOT_DE_PASSE;"
Set rs = cn.Execute("SELECT Nom, Service, Email FROM Employes")
Response.Write "<table border=1><tr><th>Nom</th><th>Service</th><th>Email</th></tr>"
Do While Not rs.EOF
    Response.Write "<tr><td>" & rs("Nom") & "</td><td>" & rs("Service") & "</td><td>" & rs("Email") & "</td></tr>"
    rs.MoveNext
Loop
Response.Write "</table>"
cn.Close
%>
</body></html>
