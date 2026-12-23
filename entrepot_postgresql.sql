-- Entrepôt de données : vols USA (T1 2019, 2020, 2021). Lancer avec psql depuis le dossier des CSV.
DROP SCHEMA IF EXISTS dw CASCADE;
CREATE SCHEMA dw;

CREATE TABLE dw.dim_date (
  date_key int PRIMARY KEY, date_vol date NOT NULL UNIQUE, jour int NOT NULL,
  num_mois int NOT NULL, annee int NOT NULL, annee_mois char(7) NOT NULL, jour_semaine int NOT NULL);
CREATE TABLE dw.dim_compagnie (compagnie_key int PRIMARY KEY, compagnie text NOT NULL UNIQUE);
CREATE TABLE dw.dim_aeroport (
  aeroport_key int PRIMARY KEY, code text NOT NULL UNIQUE, ville text, etat text);
CREATE TABLE dw.dim_tranche_horaire (tranche_key int PRIMARY KEY, heure int, periode text NOT NULL);
CREATE TABLE dw.fait_vol (
  vol_key bigint PRIMARY KEY,
  date_key int NOT NULL REFERENCES dw.dim_date,
  compagnie_key int NOT NULL REFERENCES dw.dim_compagnie,
  aeroport_depart_key int NOT NULL REFERENCES dw.dim_aeroport,
  aeroport_arrivee_key int NOT NULL REFERENCES dw.dim_aeroport,
  tranche_key int NOT NULL REFERENCES dw.dim_tranche_horaire,
  numero_vol text,
  nb_vols int NOT NULL, est_annule int NOT NULL, est_deroute int NOT NULL,
  est_retard_arrivee15 int, retard_depart_min int, retard_arrivee_min int, distance int);

\copy dw.dim_date FROM 'dim_date.csv' CSV HEADER
\copy dw.dim_compagnie FROM 'dim_compagnie.csv' CSV HEADER
\copy dw.dim_aeroport FROM 'dim_aeroport.csv' CSV HEADER
\copy dw.dim_tranche_horaire FROM 'dim_tranche_horaire.csv' CSV HEADER
\copy dw.fait_vol FROM 'fait_vol.csv' CSV HEADER

CREATE INDEX ON dw.fait_vol (date_key);
CREATE INDEX ON dw.fait_vol (compagnie_key);

-- Contrôle : comparer avec controles.csv
SELECT count(*) AS lignes_fait, sum(est_annule) AS vols_annules,
       sum(est_deroute) AS vols_deroutes, sum(retard_arrivee_min) AS minutes_retard_arrivee
FROM dw.fait_vol;

-- KPI par année
SELECT d.annee, count(*) AS vols,
       round(100.0 * sum(f.est_annule) / count(*), 2) AS taux_annulation_pct,
       round(100.0 * (count(f.est_retard_arrivee15) - sum(f.est_retard_arrivee15))
             / NULLIF(count(f.est_retard_arrivee15), 0), 2) AS taux_ponctualite_pct,
       round(avg(f.retard_arrivee_min), 2) AS retard_moyen_arrivee
FROM dw.fait_vol f JOIN dw.dim_date d USING (date_key)
GROUP BY d.annee ORDER BY d.annee;
