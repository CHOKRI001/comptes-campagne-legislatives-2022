/* ==========================================================================
   NETTOYAGE DES COMPTES DE CAMPAGNE - LÉGISLATIVES 2022
   Base : [D comme Députée]

   Ce script fait quatre choses, dans l'ordre :
     1. Crée la table de référence des nuances politiques (code + libellé)
     2. Crée la table de correspondance pour convertir les valeurs de nuance
        non standard (PS, PCF, ENSEMBLE...) en codes officiels
     3. Crée la table nettoyée : colonnes renommées + nuances converties
     4. Lance les contrôles de cohérence (soldes, déclaré vs retenu, emprunts)

   Le script peut être relancé autant de fois que nécessaire : chaque table
   créée est d'abord supprimée si elle existe déjà (DROP TABLE IF EXISTS).
   La table source [comptes-campagne-legislatives-2022] n'est JAMAIS modifiée.

   Si SSMS signale une colonne inconnue, c'est que son nom dans la table source
   diffère légèrement : corriger le nom dans la partie 3.
   ========================================================================== */

USE [D comme Députée];
GO


/* ==========================================================================
   PARTIE 1 - TABLE DE RÉFÉRENCE DES NUANCES POLITIQUES
   --------------------------------------------------------------------------
   Source : fichier "Nuances politiques" (colonnes Nuance / Libellé).
   - nuance_code est la clé primaire : un code = une ligne.
   - Le code ENS apparaissait deux fois dans le fichier d'origine avec le même
     libellé : il n'est inséré qu'une fois.
   - L'espace parasite au début du libellé de UXD a été retiré.
   - Plusieurs codes peuvent partager le même libellé (ex. MAJ, M-NC et LMP =
     "Majorité présidentielle") : c'est normal, le code reste l'identifiant.
   ========================================================================== */

DROP TABLE IF EXISTS dbo.nuance_politique;
GO

CREATE TABLE dbo.nuance_politique (
    nuance_code NVARCHAR(20)  NOT NULL PRIMARY KEY,
    nuance_lbl  NVARCHAR(200) NOT NULL
);
GO

INSERT INTO dbo.nuance_politique (nuance_code, nuance_lbl) VALUES
('EXG',N'Extrême gauche'),('COM',N'Communiste'),('PG',N'Parti de Gauche'),('SOC',N'Socialiste'),
('RDG',N'Radical de Gauche'),('DVG',N'Divers gauche'),('VEC',N'Europe Ecologie / Les Verts'),
('ECO',N'Ecologiste'),('REG',N'Régionaliste'),('AUT',N'Autres'),('MODM',N'MODEM'),
('M-NC',N'Majorité présidentielle'),('M',N'Autres candidats majorité présidentielle'),
('UMP',N'Union pour un Mouvement Populaire'),('DVD',N'Divers droite'),('FN',N'Front National'),
('EXD',N'Extrême droite'),('LEXG',N'Liste d''extrême-gauche'),('LCOP',N'Liste du PCF et du Parti de gauche'),
('LSOC',N'Liste du Parti socialiste'),('LDVG',N'Liste divers gauche'),('LVEC',N'Liste des Verts'),
('LREG',N'Liste régionaliste'),('LAUT',N'Autre liste'),('LCMD',N'Liste centre-MoDem'),
('LMAJ',N'Liste de la majorité'),('LDVD',N'Liste divers droite'),('LDSV',N'Liste souverainiste de droite'),
('LFN',N'Liste du Front national'),('LEXD',N'Liste d''extrême-droite'),('LFG',N'Liste Front de Gauche'),
('LPG',N'Liste du Parti de Gauche'),('LCOM',N'Liste du Parti communiste français'),
('LUG',N'Liste Union de la Gauche'),('LDIV',N'Liste Divers'),('LMDM',N'Liste Modem'),
('LUC',N'Liste Union du Centre'),('LUDI',N'Liste Union Démocrates et Indépendants'),
('LUMP',N'Liste Union pour un Mouvement Populaire'),('LUD',N'Liste Union de la Droite'),
('CPNT',N'Chasse Pêche Nature Traditions'),('DIV',N'Divers'),('UDFD',N'UDF-Mouvement Démocrate'),
('MAJ',N'Majorité présidentielle'),('MPF',N'Mouvement pour la France'),('FG',N'Front de gauche'),
('CEN',N'Le Centre pour la France'),('ALLI',N'Alliance centriste'),('PRV',N'Parti radical'),
('NCE',N'Nouveau Centre'),('FI',N'La France insoumise'),('REM',N'La République en marche'),
('MDM',N'Modem'),('UDI',N'Union des Démocrates et Indépendants'),('LR',N'Les Républicains'),
('DLF',N'Debout la France'),('DXG',N'Divers extrême gauche'),
('NUP',N'Nouvelle union populaire écologique et sociale'),('ENS',N'Ensemble ! (Majorité présidentielle)'),
('DVC',N'Divers centre'),('DSV',N'Droite souverainiste'),('REC',N'Reconquête !'),
('RN',N'Rassemblement National'),('DXD',N'Divers extrême droite'),('LFI',N'La France insoumise'),
('LRDG',N'Parti radical de gauche'),('LECO',N'Ecologiste'),('LGJ',N'Gilets jaunes'),
('LREM',N'La République en marche'),('LDVC',N'Divers centre'),('LLR',N'Les Républicains'),
('LDLF',N'Debout la France'),('LRN',N'Rassemblement National'),('LGC',N'Liste gauche-centristes'),
('LMC',N'Liste majorité-centristes'),('LNC',N'Non Communiqué'),('LVEG',N'Liste EELV et gauche'),
('LUGE',N'Liste d''union à gauche avec des écologiste'),('LUCG',N'Liste d''union au centre et à gauche'),
('LUCD',N'Liste d''union au centre et à droite'),('LUXD',N'Liste d''union à l''extrême-droite'),
('LMMD',N'Liste Majorité-MoDem'),('LCEN',N'Liste d''union du centre'),('LDLR',N'Liste Debout la République'),
('DLR',N'Debout la République'),('LMP',N'Majorité présidentielle'),('UG',N'Union de la gauche'),
('UXD',N'Union de l''extrême-droite');
GO


/* ==========================================================================
   PARTIE 2 - TABLE DE CORRESPONDANCE DES NUANCES À CONVERTIR
   --------------------------------------------------------------------------
   La colonne [nuance] de la source mélange des codes officiels (RN, LR...)
   et des valeurs en toutes lettres ou abrégées (PS, PCF, ENSEMBLE...).
   Cette table liste uniquement les valeurs À CHANGER :
     - nuance_code renseigné : la valeur est remplacée par ce code
     - nuance_code NULL      : valeur aberrante (0, 7), remplacée par NULL
   Toute valeur ABSENTE de cette table est conservée telle quelle (seulement
   débarrassée de ses espaces en début/fin). C'est le cas voulu pour :
   Animaliste, RPDC, RPS, POID, SE, RESISTONS, ECOLO/CENTRE, LMR, etc.
   Les NULL d'origine restent NULL.

   Note : FI n'est PAS converti en LFI. FI est déjà un code valide du
   référentiel ; LFI est le code des listes (scrutins de liste).
   ========================================================================== */

DROP TABLE IF EXISTS dbo.nuance_mapping;
GO

CREATE TABLE dbo.nuance_mapping (
    valeur_source NVARCHAR(200) NOT NULL PRIMARY KEY,  -- valeur telle que trouvée dans la source
    nuance_code   NVARCHAR(20)  NULL                   -- code à utiliser (NULL = vider)
);
GO

INSERT INTO dbo.nuance_mapping (valeur_source, nuance_code) VALUES
('NUPES',          'NUP'),   -- même alliance
('RECONQUETE',     'REC'),   -- même parti
('ENSEMBLE',       'ENS'),   -- même étiquette
('PS',             'SOC'),   -- Parti socialiste
('PCF',            'COM'),   -- Parti communiste
('MODEM',          'MDM'),   -- MoDem (code utilisé en 2022)
('PRG',            'RDG'),   -- Parti radical de gauche
('lutte ouvriere', 'EXG'),   -- extrême gauche, pas de code propre
('lutte ouvrière', 'EXG'),   -- idem, avec l'accent (les deux écritures existent)
('LO',             'EXG'),   -- idem
('7',              NULL),    -- valeur aberrante
('0',              NULL);    -- valeur aberrante
GO


/* ==========================================================================
   PARTIE 3 - TABLE NETTOYÉE
   --------------------------------------------------------------------------
   SELECT ... INTO crée la table avec les MÊMES types que la table source
   (pas de CAST nécessaire : les colonnes numériques y sont déjà en nombres).

   Convention de nommage des colonnes :
     - declare_ / retenu_ en préfixe  -> regroupe les colonnes par ordre alpha
     - dep_      = dépenses ;  recettes_ = recettes
     - _lbl = libellé ;  _code = code
   Renommages notables :
     - candidat       -> candidat_num
     - nuance         -> nuance_code (valeur nettoyée) + nuance_orig (valeur d'origine)
     - monnaie        -> devise
     - "Matériels" et "Location de matériel" sont bien distincts :
       dep_materiel et dep_loc_materiel

   Colonnes texte converties en nombres (TRY_CAST) : retenu_dep_interimaire et
   les colonnes emprunt_*_souscrit / emprunt_particulier_declare / emprunt_*_taux.
   Nettoyage avant conversion : espaces, espaces insécables, "%", virgule
   décimale remplacée par un point, chaîne vide -> NULL. Une valeur qui ne se
   convertit pas devient NULL (sans message d'erreur).

   À FAIRE PLUS TARD (non fait ici) :
     - nom : découper en candidat_sexe / candidat_nom / candidat_prenom
       (dépend du format des valeurs)
     - circonscription : découper en code + libellé si la colonne contient les deux
     - vérifier que departement_lbl / departement_code ne sont pas inversés
   ========================================================================== */

DROP TABLE IF EXISTS dbo.comptes_campagne_legislatives_2022_clean;
GO

SELECT
    -- Identité du candidat et du scrutin
    s.[candidat]                                                                              AS candidat_num,
    s.[nom]                                                                                   AS candidat_nom,
    s.[scrutin]                                                                               AS scrutin,
    s.[circonscription]                                                                       AS circonscription_lbl,
    s.[département]                                                                           AS departement_lbl,
    s.[code_département]                                                                      AS departement_code,

    -- Nuance : si la valeur est dans nuance_mapping, on prend le code (ou NULL) ;
    -- sinon on garde la valeur d'origine nettoyée des espaces.
    CASE WHEN m.valeur_source IS NOT NULL THEN m.nuance_code
         ELSE LTRIM(RTRIM(s.[nuance])) END                                                    AS nuance_code,
    s.[nuance]                                                                                AS nuance_orig,   -- valeur d'origine, pour retour en arrière
    s.[monnaie]                                                                               AS devise,

    -- ---------- Dépenses déclarées ----------
    s.[dépenses_totales_déclarées]                                                            AS declare_dep_total,
    s.[Matériels_déclaré]                                                                     AS declare_dep_materiel,
    s.[Achat_de_fournitures_et_de_marchandises_déclaré]                                       AS declare_dep_fourn_march,
    s.[Location_ou_mise_à_disposition_immobilière_déclaré]                                    AS declare_dep_loc_immo,
    s.[Location_ou_mise_à_disposition_de_matériel_déclaré]                                    AS declare_dep_loc_materiel,
    s.[Personnel_salarié_y_compris_charges_sociales_déclaré]                                  AS declare_dep_salarie_cs,
    s.[Personnel_intérimaire_déclaré]                                                         AS declare_dep_interimaire,
    s.[Personnel_mis_à_disposition_déclaré]                                                   AS declare_dep_mad,
    s.[Honoraires_et_conseils_en_communication_déclaré]                                       AS declare_dep_hono_comm,
    s.[Honoraires_d_expert_comptable_déclaré]                                                 AS declare_dep_hono_exp_comptable,
    s.[Productions_audiovisuelles_film_DVD_internet_services_télématiques_déclaré]            AS declare_dep_prod_audio_v,
    s.[Publications_impressions_hors_dépenses_remboursables_au_titre_de_l_Art_R39_déclaré]    AS declare_dep_impressions_hors_r39,
    s.[Enquêtes_et_sondages_déclaré]                                                          AS declare_dep_sondages,
    s.[Transports_et_déplacements_déclaré]                                                    AS declare_dep_transports,
    s.[Réunions_publiques_déclaré]                                                            AS declare_dep_reunions_publiques,
    s.[Frais_de_réception_déclaré]                                                            AS declare_dep_reception,
    s.[Frais_postaux_et_de_distribution_déclaré]                                              AS declare_dep_frais_postaux,
    s.[Téléphone_et_télécommunications_déclaré]                                               AS declare_dep_telecom,
    s.[Frais_divers_déclaré]                                                                  AS declare_dep_frais_divers,
    s.[Frais_financiers_déclaré]                                                              AS declare_dep_frais_financiers,
    s.[Frais_financiers_payés_directement_par_le_candidat_déclaré]                            AS declare_dep_frais_fin_candidat,
    s.[Menues_dépenses_payées_directement_par_le_candidat_déclaré]                            AS declare_dep_menues_candidat,

    -- ---------- Recettes déclarées ----------
    s.[recettes_totales_déclarées]                                                            AS declare_recettes_total,
    s.[dons_déclarés]                                                                         AS declare_recettes_dons,
    s.[apport_déclaré]                                                                        AS declare_recettes_apport_parti,
    s.[concours_déclarés]                                                                     AS declare_recettes_concours_nature,
    s.[autres_déclarés]                                                                       AS declare_recettes_autres,
    s.[apport_personnel_déclaré]                                                              AS declare_recettes_apport_personnel,
    s.[solde_déclaré]                                                                         AS declare_solde,

    -- ---------- Dépenses retenues (après examen par la commission) ----------
    s.[depenses_totales_retenues]                                                             AS retenu_dep_total,
    s.[Matériels_retenu]                                                                      AS retenu_dep_materiel,
    s.[Achat_de_fournitures_et_de_marchandises_retenu]                                        AS retenu_dep_fourn_march,
    s.[Location_ou_mise_à_disposition_immobilière_retenu]                                     AS retenu_dep_loc_immo,
    s.[Location_ou_mise_à_disposition_de_matériel_retenu]                                     AS retenu_dep_loc_materiel,
    s.[Personnel_salarié_y_compris_charges_sociales_retenu]                                   AS retenu_dep_salarie_cs,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[Personnel_intérimaire_retenu])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(18,2)) AS retenu_dep_interimaire,
    s.[Personnel_mis_à_disposition_retenu]                                                    AS retenu_dep_mad,
    s.[Honoraires_et_conseils_en_communication_retenu]                                        AS retenu_dep_hono_comm,
    s.[Honoraires_d_expert_comptable_retenu]                                                  AS retenu_dep_hono_exp_comptable,
    s.[Productions_audiovisuelles_film_DVD_internet_services_télématiques_retenu]             AS retenu_dep_prod_audio_v,
    s.[Publications_impressions_hors_dépenses_remboursables_au_titre_de_l_Art_R39_retenu]     AS retenu_dep_impressions_hors_r39,
    s.[Enquêtes_et_sondages_retenu]                                                           AS retenu_dep_sondages,
    s.[Transports_et_déplacements_retenu]                                                     AS retenu_dep_transports,
    s.[Réunions_publiques_retenu]                                                             AS retenu_dep_reunions_publiques,
    s.[Frais_de_réception_retenu]                                                             AS retenu_dep_reception,
    s.[Frais_postaux_et_de_distribution_retenu]                                               AS retenu_dep_frais_postaux,
    s.[Téléphone_et_télécommunications_retenu]                                                AS retenu_dep_telecom,
    s.[Frais_divers_retenu]                                                                   AS retenu_dep_frais_divers,
    s.[Frais_financiers_retenu]                                                               AS retenu_dep_frais_financiers,
    s.[Frais_financiers_payés_directement_par_le_candidat_retenu]                             AS retenu_dep_frais_fin_candidat,
    s.[Menues_dépenses_payées_directement_par_le_candidat_retenu]                             AS retenu_dep_menues_candidat,

    -- ---------- Recettes retenues ----------
    s.[recettes_totales_retenues]                                                             AS retenu_recettes_total,
    s.[dons_retenus]                                                                          AS retenu_recettes_dons,
    s.[apport_retenu]                                                                         AS retenu_recettes_apport_parti,
    s.[concours_retenus]                                                                      AS retenu_recettes_concours_nature,
    s.[autres_retenus]                                                                        AS retenu_recettes_autres,
    s.[apport_personnel_retenu]                                                               AS retenu_recettes_apport_personnel,

    -- ---------- Emprunts (banque / parti / particulier) ----------
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_bancaires_montant_souscrit])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(18,2)) AS emprunt_banque_souscrit,
    s.[emprunts_bancaires_montant_déclaré]                                                    AS emprunt_banque_declare,
    s.[emprunts_bancaires_établissement_s_prêteur_s]                                          AS emprunt_banque_preteur_lbl,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_bancaires_taux_deb_annuel])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(9,4)) AS emprunt_banque_taux_deb_annuel,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_bancaires_taux_taeg])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(9,4)) AS emprunt_banque_taux_taeg,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_auprès_de_formations_politiques_montant_souscrit])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(18,2)) AS emprunt_parti_souscrit,
    s.[emprunts_auprès_de_formations_politiques_montant_déclaré]                              AS emprunt_parti_declare,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_auprès_de_formations_politiques_taux])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(9,4)) AS emprunt_parti_taux,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_auprès_de_personnes_physiques_montant_souscrit])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(18,2)) AS emprunt_particulier_souscrit,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_auprès_de_personnes_physiques_montant_déclaré])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(18,2)) AS emprunt_particulier_declare,
    TRY_CAST(NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(s.[emprunts_auprès_de_personnes_physiques_taux])),CHAR(160),''),' ',''),'%',''),',','.'),'') AS DECIMAL(9,4)) AS emprunt_particulier_taux,
    -- ---------- Divers ----------
    s.[solde_retenu]                                                                          AS retenu_solde,
    s.[dévolution]                                                                            AS devolution,
    s.[FT]                                                                                    AS ft,
    s.[RFE]                                                                                   AS rfe,
    s.[decision]                                                                              AS decision
INTO dbo.comptes_campagne_legislatives_2022_clean
FROM dbo.[comptes-campagne-legislatives-2022] s
LEFT JOIN dbo.nuance_mapping m
       -- REPLACE(...,'  ',' ') ramène les doubles espaces à un seul
       -- (ex. "Parti  ouvrier indépendant démocratique")
       ON m.valeur_source = REPLACE(LTRIM(RTRIM(s.[nuance])),'  ',' ');
GO


/* ==========================================================================
   PARTIE 4 - CONTRÔLES DE COHÉRENCE
   --------------------------------------------------------------------------
   Ces contrôles portent sur les totaux et soldes, sans détailler les postes.
   Résultat attendu : 0 anomalie pour les contrôles 1 à 4.
   Le contrôle 5 n'est pas une erreur de données : il repère les comptes
   contestés (la commission a rejeté une part importante des dépenses).
   Les lignes dont une valeur comparée est NULL ne sont pas comptées.

   Paramètres à ajuster :
     @tol   : tolérance d'arrondi en euros (0 = égalité stricte)
     @seuil : écart déclaré/retenu à partir duquel un compte est dit contesté
              (0.20 = 20 %, valeur arbitraire)
   ========================================================================== */

DECLARE @tol   DECIMAL(18,2) = 1;
DECLARE @seuil DECIMAL(5,2)  = 0.20;

-- Contrôle 0 : aucune ligne perdue ou dupliquée entre la source et la table clean
SELECT '0. Lignes dans la source vs clean' AS controle,
       (SELECT COUNT(*) FROM dbo.[comptes-campagne-legislatives-2022])           AS source_nb,
       (SELECT COUNT(*) FROM dbo.comptes_campagne_legislatives_2022_clean)       AS clean_nb;

-- Contrôles 1 à 5 : nombre d'anomalies par règle
SELECT controle, COUNT(*) AS nb_anomalies
FROM (
    -- 1. solde déclaré = recettes totales déclarées - dépenses totales déclarées
    SELECT '1. solde_declare <> recettes - dépenses (déclaré)' AS controle
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE ABS(declare_solde - (declare_recettes_total - declare_dep_total)) > @tol

    UNION ALL
    -- 2. solde retenu = recettes totales retenues - dépenses totales retenues
    SELECT '2. solde_retenu <> recettes - dépenses (retenu)'
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE ABS(retenu_solde - (retenu_recettes_total - retenu_dep_total)) > @tol

    UNION ALL
    -- 3. dépenses retenues <= dépenses déclarées
    --    (la commission rejette des dépenses, elle n'en ajoute pas)
    SELECT '3. dépenses retenues > dépenses déclarées'
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE retenu_dep_total > declare_dep_total + @tol

    UNION ALL
    -- 4a/4b/4c. emprunts : montant déclaré <= montant souscrit
    SELECT '4a. emprunt banque : déclaré > souscrit'
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE emprunt_banque_declare > emprunt_banque_souscrit + @tol

    UNION ALL
    SELECT '4b. emprunt parti : déclaré > souscrit'
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE emprunt_parti_declare > emprunt_parti_souscrit + @tol

    UNION ALL
    SELECT '4c. emprunt particulier : déclaré > souscrit'
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE emprunt_particulier_declare > emprunt_particulier_souscrit + @tol

    UNION ALL
    -- 4d. emprunt bancaire : TAEG >= taux annuel (le TAEG inclut les frais)
    SELECT '4d. emprunt banque : TAEG < taux annuel'
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE emprunt_banque_taux_taeg < emprunt_banque_taux_deb_annuel

    UNION ALL
    -- 5. fort écart déclaré / retenu : signale un compte contesté (information)
    SELECT '5. écart fort déclaré/retenu (comptes contestés, info)'
    FROM dbo.comptes_campagne_legislatives_2022_clean
    WHERE declare_dep_total > 0
      AND (declare_dep_total - retenu_dep_total) * 1.0 / declare_dep_total > @seuil
) x
GROUP BY controle
ORDER BY controle;

-- Détail des comptes contestés (contrôle 5), du plus gros écart au plus petit
SELECT candidat_num, candidat_nom, departement_lbl, nuance_code,
       declare_dep_total, retenu_dep_total,
       declare_dep_total - retenu_dep_total AS ecart_euros,
       CAST((declare_dep_total - retenu_dep_total) * 100.0 / declare_dep_total AS DECIMAL(6,2)) AS ecart_pct
FROM dbo.comptes_campagne_legislatives_2022_clean
WHERE declare_dep_total > 0
  AND (declare_dep_total - retenu_dep_total) * 1.0 / declare_dep_total > @seuil
ORDER BY ecart_pct DESC;

-- Nuances restantes qui ne sont pas dans le référentiel (valeurs gardées
-- volontairement telles quelles : Animaliste, RPDC, RPS, POID, SE, ...)
SELECT c.nuance_code, COUNT(*) AS nb
FROM dbo.comptes_campagne_legislatives_2022_clean c
LEFT JOIN dbo.nuance_politique n ON n.nuance_code = c.nuance_code
WHERE n.nuance_code IS NULL
  AND c.nuance_code IS NOT NULL
GROUP BY c.nuance_code
ORDER BY nb DESC;
GO