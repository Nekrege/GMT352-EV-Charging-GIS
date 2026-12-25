-- GMT352 | Run the full script once in gmt352_ev_charging.
-- Select any numbered query and run it separately to inspect its results.
-- The view is a live layer for QGIS. Choose id as its unique key.
-- Only observed station records are counted. Co-located IDs count separately.
CREATE OR REPLACE VIEW public.v_mahalle_erisim AS
SELECT m.id, m.name, m.population,
       count(s.station_id) AS total_count,
       count(s.station_id) FILTER (WHERE s.access_type='HALKA_ACIK') AS public_count,
       count(s.station_id) FILTER (WHERE s.access_type='OZEL') AS private_count,
       round(10000.0 * (count(s.station_id) FILTER (WHERE s.access_type='HALKA_ACIK'))
             / NULLIF(m.population,0),2) AS public_per_10000,
       m.geom
FROM public.cankaya_mahalle m
LEFT JOIN public.charging_stations s
  ON ST_Covers(m.geom,s.geom) AND NOT s.is_synthetic
 AND s.data_source='cankaya_mevcut_sarj_istasyonlari'
GROUP BY m.id;

-- 1. Municipal planning: public and private station records per neighbourhood.
SELECT name, total_count, public_count, private_count
FROM public.v_mahalle_erisim
ORDER BY public_count DESC, name;

-- 2. Planning: neighbourhoods with no public stations inside their boundaries.
-- Residents may still use facilities across the boundary.
SELECT name, population, private_count
FROM public.v_mahalle_erisim
WHERE public_count=0
ORDER BY population DESC NULLS LAST, name;

-- 3. Planning: public stations per 10,000 residents with known population.
SELECT name, population, public_count, public_per_10000
FROM public.v_mahalle_erisim
WHERE population>0
ORDER BY public_per_10000, population DESC, name;

-- 4. Driver: five nearest public stations to an example point in central Ankara.
-- WGS84 longitude first. Distances are geodesic metres, not driving distances.
WITH origin AS (SELECT ST_SetSRID(ST_MakePoint(32.8541,39.9208),4326)::geography AS geog)
SELECT s.source_station_id, s.station_name, s.neighbourhood,
       round(ST_Distance(s.geom::geography,o.geog)::numeric,1) AS distance_m
FROM public.charging_stations s CROSS JOIN origin o
WHERE NOT s.is_synthetic AND s.access_type='HALKA_ACIK'
 AND s.data_source='cankaya_mevcut_sarj_istasyonlari'
ORDER BY ST_Distance(s.geom::geography,o.geog),s.source_station_id LIMIT 5;

-- 5. Driver: cumulative public station counts within 500 m and 1 km.
WITH origin AS (SELECT ST_SetSRID(ST_MakePoint(32.8541,39.9208),4326)::geography AS geog)
SELECT count(*) FILTER (WHERE ST_DWithin(s.geom::geography,o.geog,500)) AS within_500m,
       count(*) FILTER (WHERE ST_DWithin(s.geom::geography,o.geog,1000)) AS within_1000m
FROM public.charging_stations s CROSS JOIN origin o
WHERE NOT s.is_synthetic AND s.access_type='HALKA_ACIK'
 AND s.data_source='cankaya_mevcut_sarj_istasyonlari';

-- Summary displayed by pgAdmin after running the entire script.
SELECT count(*) AS mahalle,
       count(*) FILTER (WHERE public_count>0) AS with_public,
       count(*) FILTER (WHERE public_count=0) AS no_public,
       count(*) FILTER (WHERE total_count=0) AS no_station,
       sum(public_count) AS public_stations,
       sum(private_count) AS private_stations,
       count(*) FILTER (WHERE population IS NULL) AS missing_population
FROM public.v_mahalle_erisim;
