# Public EV charging in Çankaya, Ankara

Egemen Erken · Hacettepe University · GMT352 Geographical Information Systems · Fall 2026

Where can a driver find a public charging station, and which neighbourhoods have none inside their boundaries? This project uses PostgreSQL 15, PostGIS and QGIS to answer both questions.

![Public charging station counts across Çankaya neighbourhoods](maps/public_ev_station_distribution.png)

## Findings

Of 124 neighbourhoods, 63 contain at least one public station and 61 contain none. Five of those 61 have private stations only. A driver may still have a nearby option across a neighbourhood boundary.

The inventory contains 393 public and 257 private station records at 606 distinct coordinates. The map counts station IDs, so several records can share a location. For example, Mustafa Kemal has 34 public station records. Three neighbourhoods lack usable population values and are excluded from per-capita comparisons.

## Data and method

The station and neighbourhood layers come from a Hacettepe University undergraduate graduation project. The basemap is © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). The original provider and redistribution terms of the project layers still need confirmation. The public repository excludes raw layers, data-bearing SQL imports and local QGIS connection files.

The initial address filter retained 641 records. A point-in-polygon check using ST_Covers assigned all 650 to exactly one of the 124 Çankaya polygons. The nine recovered records included three public stations. Geometry is stored in WGS 84 (EPSG:4326). Distance queries cast points to geography and return geodesic metres.

The simulation uses 300 drivers, 350 vehicles, 780 charging points, 600 reservations and 1,000 sessions. It models two hypothetical points per public station in the original 390-station sample. The three additional public stations enter the spatial analysis only. Availability, energy and prices are simulated.

## Run in pgAdmin

Create a fresh database named `gmt352_ev_charging` with PostGIS available. Execute these files in order. The exact case study requires the two local imports, which are excluded from this repository.

1. [Create the seven tables and indexes](database/schema.sql).
2. Run the local `import_cankaya_v2.sql` to import the initial 641 records.
3. [Seed the simulation](database/insert_data.sql) before the boundary correction. The script expects 390 public stations and empty simulation tables.
4. Run the local `cankaya_650.sql` to load the boundaries and restore nine station records.
5. [Create the analysis view and run the five queries](queries/spatial_queries.sql). Select a numbered query to inspect its results separately.

In QGIS, load `public.v_mahalle_erisim` using `id` as the unique key. Style `public_count` with the classes 0, 1–5, 6–13, 14–22 and 23–34.

## Design

[Requirements](docs/requirements.md) · [ER diagram](diagrams/er_diagram.png) · [Class diagram](diagrams/class_diagram.png) · [Use cases](diagrams/use_case.png) · [Sequence](diagrams/sequence_diagram.png)

![Entity relationships and spatial join](diagrams/er_diagram.png)

## Reproducible test without private files

In a database named `gmt352_ev_charging` with PostGIS enabled in public, run [the standalone demo](database/synthetic_demo.sql) once in a new pgAdmin Query Tool. It requires permission to create a schema. It creates a separate `gmt352_demo` schema with 200 fictional areas, 390 fictional stations, 300 users, 350 vehicles, 780 points, 600 reservations and 1,000 sessions. A second run will stop if the schema already exists. Keep these records separate from all case-study findings.

[Study and SDG measurement](docs/literature_review.md) · [Queries 6–8 for simulated operations](queries/operations.sql)

Queries 6–8 use the original public schema. For the isolated test only, change the schema prefix in those three queries from `public.` to `gmt352_demo.` in the query editor. The spatial queries rely on the observed case-study data.
