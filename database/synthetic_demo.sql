-- Run once in a fresh Query Tool on gmt352_ev_charging with PostGIS enabled.
-- This isolated demonstration contains no observations. It never modifies public tables.
BEGIN;
CREATE SCHEMA gmt352_demo;
SET LOCAL search_path = gmt352_demo, public;

CREATE TABLE IF NOT EXISTS users (
 user_id serial PRIMARY KEY, full_name varchar(100) NOT NULL,
 email varchar(150) UNIQUE NOT NULL, registration_date date DEFAULT CURRENT_DATE
);
CREATE TABLE IF NOT EXISTS vehicles (
 vehicle_id serial PRIMARY KEY, user_id integer NOT NULL REFERENCES users(user_id),
 brand varchar(50) NOT NULL, model varchar(50) NOT NULL,
 battery_capacity numeric(6,2) NOT NULL CHECK (battery_capacity>0),
 connector_type varchar(30) NOT NULL
);
CREATE TABLE IF NOT EXISTS charging_stations (
 station_id serial PRIMARY KEY, station_name varchar(150) NOT NULL,
 operator_name text, neighbourhood varchar(100), district varchar(50) DEFAULT 'Çankaya',
 data_source varchar(50) NOT NULL, is_synthetic boolean NOT NULL,
 geom geometry(Point,4326) NOT NULL, source_station_id text, access_type text,
 brand text, address text, socket_list_complete boolean
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_station_source_id ON charging_stations(data_source,source_station_id);
CREATE TABLE IF NOT EXISTS charging_points (
 point_id serial PRIMARY KEY, station_id integer NOT NULL REFERENCES charging_stations(station_id),
 connector_type varchar(30) NOT NULL, power_kw numeric(7,2) NOT NULL CHECK (power_kw>0),
 charging_type varchar(10) NOT NULL CHECK (charging_type IN ('AC','DC')),
 status varchar(30) NOT NULL CHECK (status IN ('Available','Occupied','Maintenance','Reserved'))
);
CREATE TABLE IF NOT EXISTS reservations (
 reservation_id serial PRIMARY KEY, vehicle_id integer NOT NULL REFERENCES vehicles(vehicle_id),
 point_id integer NOT NULL REFERENCES charging_points(point_id),
 start_time timestamptz NOT NULL, end_time timestamptz NOT NULL,
 status varchar(30) NOT NULL CHECK (status IN ('Pending','Confirmed','Completed','Cancelled')),
 CHECK (end_time>start_time)
);
CREATE TABLE IF NOT EXISTS charging_sessions (
 session_id serial PRIMARY KEY, vehicle_id integer NOT NULL REFERENCES vehicles(vehicle_id),
 point_id integer NOT NULL REFERENCES charging_points(point_id),
 start_time timestamptz NOT NULL, end_time timestamptz NOT NULL,
 energy_kwh numeric(7,2) NOT NULL CHECK (energy_kwh>0),
 total_cost numeric(10,2) NOT NULL CHECK (total_cost>=0), CHECK (end_time>start_time)
);
CREATE TABLE IF NOT EXISTS cankaya_mahalle (
 id integer PRIMARY KEY, name text UNIQUE NOT NULL, population integer,
 reference_count integer NOT NULL, geom geometry(Polygon,4326) NOT NULL
);
CREATE INDEX IF NOT EXISTS cankaya_mahalle_gix ON cankaya_mahalle USING gist(geom);
CREATE INDEX IF NOT EXISTS idx_stations_geom ON charging_stations USING gist(geom);
CREATE INDEX IF NOT EXISTS idx_vehicles_user ON vehicles(user_id);
CREATE INDEX IF NOT EXISTS idx_points_station ON charging_points(station_id);
CREATE INDEX IF NOT EXISTS idx_reservations_point ON reservations(point_id);
CREATE INDEX IF NOT EXISTS idx_sessions_point ON charging_sessions(point_id);

INSERT INTO cankaya_mahalle(id,name,population,reference_count,geom)
SELECT i,'Test area '||i,1000+10*i,CASE WHEN i<=190 THEN 2 ELSE 1 END,
 ST_MakeEnvelope(x,y,x+0.005,y+0.005,4326)
FROM (SELECT i,32.7+0.005*((i-1)%20) x,39.8+0.005*((i-1)/20) y
 FROM generate_series(1,200) AS t(i)) AS grid;

INSERT INTO charging_stations(station_name,neighbourhood,district,data_source,is_synthetic,
 source_station_id,access_type,geom)
SELECT 'Test station '||i,m.name,'Test district','demo',true,'D'||i,'HALKA_ACIK',
 ST_Translate(ST_Centroid(m.geom),CASE WHEN i>200 THEN 0.001 ELSE -0.001 END,0)
FROM generate_series(1,390) AS t(i) JOIN cankaya_mahalle m ON m.id=1+(i-1)%200;
DO $seed$
DECLARE
    stations integer[];
    drivers integer[];
    cars integer[];
    ports integer[];
    i integer;
    j integer;
    v integer;
    t timestamptz;
    kwh numeric;
    ac boolean;
BEGIN
    IF current_database() <> 'gmt352_ev_charging' THEN
        RAISE EXCEPTION 'Select gmt352_ev_charging first';
    END IF;
    LOCK TABLE gmt352_demo.users, gmt352_demo.vehicles, gmt352_demo.charging_points,
        gmt352_demo.reservations, gmt352_demo.charging_sessions IN SHARE ROW EXCLUSIVE MODE;
    IF EXISTS (SELECT FROM gmt352_demo.users)
        OR EXISTS (SELECT FROM gmt352_demo.vehicles)
        OR EXISTS (SELECT FROM gmt352_demo.charging_points)
        OR EXISTS (SELECT FROM gmt352_demo.reservations)
        OR EXISTS (SELECT FROM gmt352_demo.charging_sessions) THEN
        RAISE NOTICE 'Seed skipped. At least one target table already has data.';
        RETURN;
    END IF;
    SELECT array_agg(station_id ORDER BY source_station_id COLLATE "C") INTO stations
    FROM gmt352_demo.charging_stations
    WHERE is_synthetic AND access_type='HALKA_ACIK'
      AND data_source='demo';
    IF cardinality(stations) IS DISTINCT FROM 390 THEN
        RAISE EXCEPTION 'Expected 390 public stations from the demo';
    END IF;

    FOR i IN 1..300 LOOP
        INSERT INTO gmt352_demo.users(full_name,email,registration_date)
        VALUES ('Demo Driver ' || i, 'driver' || i || '@example.invalid',
                DATE '2025-01-01' + (i % 280))
        RETURNING user_id INTO j;
        drivers[i] := j;
    END LOOP;

    FOR i IN 1..350 LOOP
        INSERT INTO gmt352_demo.vehicles(user_id,brand,model,battery_capacity,connector_type)
        VALUES (drivers[1+(i-1)%300], 'Demo EV',
            CASE WHEN i%2=1 THEN 'City' ELSE 'Tour' END,
            CASE WHEN i%2=1 THEN 55 ELSE 78 END,
            CASE WHEN i%2=1 THEN 'Type 2' ELSE 'CCS2' END)
        RETURNING vehicle_id INTO j;
        cars[i] := j;
    END LOOP;

    FOR i IN 1..780 LOOP
        ac := i%2=1;
        INSERT INTO gmt352_demo.charging_points(station_id,connector_type,power_kw,charging_type,status)
        VALUES (stations[1+(i-1)/2], CASE WHEN ac THEN 'Type 2' ELSE 'CCS2' END,
            CASE WHEN ac THEN 22 ELSE 100 END, CASE WHEN ac THEN 'AC' ELSE 'DC' END,
            CASE WHEN i%17=0 THEN 'Maintenance' WHEN i%7=0 THEN 'Reserved'
                 WHEN i%5=0 THEN 'Occupied' ELSE 'Available' END)
        RETURNING point_id INTO j;
        ports[i] := j;
    END LOOP;

    -- Hourly slots in local time. The first 600 sessions have completed bookings.
    FOR i IN 1..1000 LOOP
        v := cars[1+(i-1)%350];
        j := ports[1+((i-1)*37)%780];
        t := TIMESTAMPTZ '2026-10-01 08:00:00+03' + (i-1)*INTERVAL '1 hour';
        ac := i%2=1;
        kwh := CASE WHEN ac THEN 6 + (i*17%101)/10.0
                    ELSE 18 + (i*13%311)/10.0 END;
        IF i<=600 THEN
            INSERT INTO gmt352_demo.reservations(vehicle_id,point_id,start_time,end_time,status)
            VALUES (v,j,t,t+INTERVAL '1 hour','Completed');
        END IF;
        INSERT INTO gmt352_demo.charging_sessions(vehicle_id,point_id,start_time,end_time,energy_kwh,total_cost)
        VALUES (v,j,t,t+INTERVAL '50 minutes',kwh,
                round(kwh * CASE WHEN ac THEN 8.00 ELSE 11.00 END,2));
    END LOOP;
END;
$seed$;


COMMIT;
SELECT (SELECT count(*) FROM gmt352_demo.cankaya_mahalle) AS areas,
(SELECT count(*) FROM gmt352_demo.charging_stations) AS stations,
       (SELECT count(*) FROM gmt352_demo.users) AS users,
       (SELECT count(*) FROM gmt352_demo.vehicles) AS vehicles,
       (SELECT count(*) FROM gmt352_demo.charging_points) AS points,
       (SELECT count(*) FROM gmt352_demo.reservations) AS reservations,
       (SELECT count(*) FROM gmt352_demo.charging_sessions) AS sessions;
