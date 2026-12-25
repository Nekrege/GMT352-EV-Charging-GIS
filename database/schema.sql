-- GMT352 | Fresh database setup. Existing project data is not removed.
BEGIN;
CREATE EXTENSION IF NOT EXISTS postgis;
SET LOCAL search_path = public;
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
COMMIT;
