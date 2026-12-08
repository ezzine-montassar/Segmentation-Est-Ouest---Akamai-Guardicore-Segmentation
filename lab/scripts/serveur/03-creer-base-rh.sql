/* ---------------------------------------------------------------------------
   Base de donnees du laboratoire PortailRH
   Livrable IV, section 1.2.1, etape 2

   Cree la base RH_DB, la table Employes avec trois enregistrements de test,
   et le compte applicatif app_rh en LECTURE SEULE (db_datareader) utilise par
   la page default.asp.

   Execution :
     sqlcmd -S localhost\SQLEXPRESS -E -i 03-creer-base-rh.sql -v APP_RH_PWD="<mot_de_passe>"

   Le mot de passe est passe en variable sqlcmd : il n'est jamais ecrit ici.
   --------------------------------------------------------------------------- */

CREATE DATABASE RH_DB;
GO

USE RH_DB;
GO

CREATE TABLE Employes (
    Id       INT IDENTITY PRIMARY KEY,
    Nom      NVARCHAR(50),
    Service  NVARCHAR(50),
    Email    NVARCHAR(100)
);
GO

INSERT INTO Employes (Nom, Service, Email) VALUES
    (N'Ben Ali Sami',   N'Finance', 'sami@example.lab'),
    (N'Trabelsi Ines',  N'RH',      'ines@example.lab'),
    (N'Gharbi Youssef', N'IT',      'youssef@example.lab');
GO

/* Compte applicatif : lecture seule, strictement ce dont le portail a besoin. */
CREATE LOGIN app_rh WITH PASSWORD = '$(APP_RH_PWD)';
CREATE USER  app_rh FOR LOGIN app_rh;
ALTER ROLE db_datareader ADD MEMBER app_rh;
GO

/* Verification */
SELECT Nom, Service, Email FROM Employes;
GO
