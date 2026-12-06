# Nettoyage des comptes de campagne - Législatives 2022

Projet réalisé en tant que bénévole pour **Data4Women** (D comme DÉPUTÉE).

Ce dépôt contient le code Python (pandas, Jupyter) qui prépare le fichier des comptes de campagne des élections législatives 2022 : renommage des colonnes, conversion des types, harmonisation des nuances politiques et contrôles de cohérence.

## Objectif

Rendre le fichier exploitable pour l'analyse, sans modifier le fichier d'origine, et repérer les incohérences dans les données avant de les analyser.

## Données

- Fichier : `comptes-campagne-legislatives-2022.csv`
- Source : [à compléter : organisme et lien de téléchargement]
- Contenu : 6 292 lignes (une par candidat) et 81 colonnes : dépenses et recettes déclarées, dépenses et recettes retenues, emprunts, décision de la commission.
- Format : CSV, séparateur `;`, encodage `cp1252`.

Le fichier de données n'est pas inclus dans ce dépôt : [à compléter : téléchargez-le à l'adresse ci-dessus et placez-le à côté des notebooks].

## Contenu du dépôt

| Fichier | Rôle |
|---|---|
| `renommage_colonnes_2022.ipynb` | Renomme les 81 colonnes et produit le tableau ancien nom → nouveau nom → type |
| `renommage_colonnes_2022.csv` | Le tableau de renommage (livrable) |
| `nettoyage_comptes_campagne_2022_pas_a_pas.ipynb` | Conversion des nombres, nuances politiques, contrôles de cohérence |

## Étapes du traitement

1. **Lecture** du CSV avec `pd.read_csv`, tout en texte au départ.
2. **Renommage** des colonnes (noms courts, sans accents ni espaces). Convention : `declare_` / `retenu_` pour déclaré / retenu, `dep_` pour dépenses, `_lbl` pour libellé.
3. **Conversion en nombres** : suppression des espaces et des `%`, virgule décimale remplacée par un point. Ce qui n'est pas un nombre devient vide.
4. **Nuances politiques** : les valeurs non standard (PS, PCF, ENSEMBLE, NUPES...) sont converties en codes officiels (SOC, COM, ENS, NUP...). Les valeurs aberrantes (`0`, `7`) sont vidées. Les autres sont conservées. La valeur d'origine reste dans `nuance_orig`.
5. **Contrôles de cohérence** (voir ci-dessous).
6. **Export** de la table nettoyée dans `comptes_campagne_legislatives_2022_clean.csv`.

## Résultats principaux

- **Aucune ligne perdue** : 6 292 lignes avant et après nettoyage.
- **1 129 comptes sans montants** : toutes leurs colonnes de montants valent `-` (décision `DD` pour 993 d'entre eux, `AD` pour 136). Ils sont conservés, avec des montants vides.
- **Soldes cohérents** : 0 anomalie sur le solde déclaré et le solde retenu.
- **391 comptes où les dépenses retenues dépassent les dépenses déclarées.** L'écart est le plus souvent de 24 €, avec quelques écarts isolés plus importants (jusqu'à environ 205 000 €). Cause non établie : [à compléter après vérification].
- **Emprunts** : quelques incohérences de saisie (13 emprunts bancaires, 23 emprunts de partis et 14 emprunts de particuliers où le montant déclaré dépasse le montant souscrit ; 6 cas où le TAEG est inférieur au taux annuel).
- **156 comptes contestés** : plus de 20 % des dépenses déclarées ont été écartées par la commission (seuil arbitraire, modifiable).

## Utilisation

1. Installer les bibliothèques : `pip install pandas numpy jupyter`
2. Placer `comptes-campagne-legislatives-2022.csv` dans le même dossier que les notebooks.
3. Lancer `jupyter notebook` et exécuter les cellules dans l'ordre.

## Limites et suite

- Le nom du candidat n'est pas encore découpé en sexe, nom et prénom.
- La colonne `circonscription_lbl` n'est pas encore séparée en code et libellé.
- À vérifier : que `departement_lbl` et `departement_code` ne sont pas inversés.
- Les mêmes traitements restent à appliquer aux autres années (2012...), de manière homogène, une fois les arbitrages définis.

## Auteure

[Ton prénom et nom] - [lien LinkedIn, facultatif]
