<p align="center">
  <img src="docs/hacettepe.png" width="52" alt="Hacettepe University">
</p>

<h1 align="center">Public EV charging in Çankaya, Ankara</h1>

<p align="center">
  <strong>Egemen Erken</strong><br>
  Hacettepe University · Department of Geomatics Engineering<br>
  GMT352 Geographical Information Systems · Final project · Fall 2026
</p>

<p align="center">
  <code>PostgreSQL 15</code> &nbsp; <code>PostGIS</code> &nbsp; <code>QGIS</code> &nbsp; <code>SQL</code>
</p>

Harbiye has one registered electric vehicle charging station. Its operator lists it as private. A driver looking for a public charger must therefore search beyond the neighbourhood boundary. This study compares the distribution of public stations across Çankaya’s 124 neighbourhoods with the results of a distance search from a single location.

![Map of Çankaya showing public station counts by neighbourhood. Pink indicates zero public stations and darker blues indicate higher counts.](maps/public_ev_station_distribution.png)

*Figure 1. Public charging stations by neighbourhood. Each station ID counts once, including IDs that share a location. Basemap © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).*

## Neighbourhood coverage

Of the 650 station records in the inventory, 393 are public and 257 are private. These records occupy 606 distinct locations. Mustafa Kemal has the highest public station count, with 34.

| Stations recorded within the neighbourhood | Neighbourhoods | Share |
|---|---:|---:|
| At least one public station | 63 | 50.8% |
| Private stations only | 5 | 4.0% |
| No station | 56 | 45.2% |
| **Total** | **124** | **100.0%** |

The 61 neighbourhoods without a public station include five with private facilities. Residents near a boundary may still have a short journey to a public station in the next neighbourhood. Assessing that journey would require road routes and the locations of residential buildings.

### Spatial method

An address filter initially identified 641 records. I used `ST_Covers` to check the station coordinates against neighbourhood polygons. All 650 points matched exactly one polygon each. The nine additional records included three public stations.

The database stores points and polygons in WGS 84 (EPSG:4326). The distance queries use the PostGIS `geography` type to measure geodesic distance in metres. At the test location (32.8541° E, 39.9208° N), three public stations fall within 500 m and thirteen within 1 km. The closest is Saraçoğlu DC1, 384 m away.

### Population and SDG 11

Alacaatlı and Kızılırmak each have 28 public stations. Their populations differ substantially, with 36,555 residents in Alacaatlı and 5,149 in Kızılırmak. The corresponding rates are 7.66 and 54.38 public stations per 10,000 residents. Three neighbourhoods lack verified population figures and are excluded from this calculation.

The study relates to sustainable transport under SDG target 11.2. The 50.8% figure gives equal weight to each neighbourhood. UN indicator 11.2.1 measures the share of residents with convenient access to public transport, which the charging inventory cannot establish. See the [literature review and measurement notes](docs/literature_review.md).

## Database design

The [system requirements](docs/requirements.md) describe the tasks of drivers, station operators and municipal planners. The diagrams follow the numbering in the final report.

<details>
<summary>Figure 2 · Use cases by user role</summary>

![Tasks available to drivers, station operators and municipal planners](diagrams/use_case.png)

</details>

<details>
<summary>Figure 3 · Entity relationships and spatial join</summary>

![Seven tables, their keys and the spatial relationship between stations and neighbourhoods](diagrams/er_diagram.png)

</details>

<details>
<summary>Figure 4 · Class model for the proposed application</summary>

![Class attributes, methods and associations for vehicles, reservations, sessions and charging equipment](diagrams/class_diagram.png)

</details>

<details>
<summary>Figure 5 · Search for the five nearest public stations</summary>

![Sequence from location selection to the ranked results returned by PostGIS](diagrams/sequence_diagram.png)

</details>

### Observed and simulated records

| Table | Case study (`public`) | Case study source | Synthetic demo (`gmt352_demo`) |
|---|---:|---|---:|
| `cankaya_mahalle` | 124 | Neighbourhood boundaries | 200 |
| `charging_stations` | 650 | Station inventory | 390 |
| `users` | 300 | Simulation | 300 |
| `vehicles` | 350 | Simulation | 350 |
| `charging_points` | 780 | Simulation | 780 |
| `reservations` | 600 | Simulation | 600 |
| `charging_sessions` | 1,000 | Simulation | 1,000 |

The simulation assigns one 22 kW AC point and one 100 kW DC point to each of the 390 public stations in the initial sample. The three public stations recovered during the boundary check enter only the spatial analysis. All equipment status, energy use and prices are simulated.

## SQL queries

| File | Queries | Purpose |
|---|---|---|
| [Spatial analysis](queries/spatial_queries.sql) | 1–3 | Count stations by access type, identify neighbourhoods without public stations and calculate rates per 10,000 residents. |
| [Proximity search](queries/spatial_queries.sql) | 4–5 | Rank the five nearest public stations and count those within 500 m and 1 km. |
| [Operations](queries/operations.sql) | 6–8 | Retrieve a driver’s reservations, sum energy by station and calculate occupied hours per charging point. |

## Running the project in pgAdmin

### Standalone demonstration

The demonstration uses synthetic data throughout. It runs without the original spatial files.

1. Create a database named `gmt352_ev_charging`. Enable PostGIS in the `public` schema with `CREATE EXTENSION IF NOT EXISTS postgis;`.
2. Open a new Query Tool and run [synthetic_demo.sql](database/synthetic_demo.sql) once. The account needs permission to create a schema. The script stops if `gmt352_demo` already exists.
3. Check the returned counts against the last column of the table above. To run [queries 6–8](queries/operations.sql) on the demo, replace `public.` with `gmt352_demo.` in the query editor.

The first test driver has three reservations across two vehicles. The 1,000 simulated sessions account for 22,149.3 kWh and 50,000 minutes of charging time.

### Reproducing the Çankaya analysis

The original station inventory and neighbourhood boundaries come from a Hacettepe University undergraduate graduation project. The original provider and redistribution terms remain unconfirmed. The repository excludes the raw files, the two local SQL imports and local QGIS connection settings.

With access to both imports, use a fresh `gmt352_ev_charging` database with PostGIS available. The order matters because the simulation expects the initial 390 public stations.

1. Run [schema.sql](database/schema.sql) to create the seven tables and their indexes.
2. Run the local `import_cankaya_v2.sql` to load 641 station records.
3. Run [insert_data.sql](database/insert_data.sql) while the simulation tables are empty.
4. Run the local `cankaya_650.sql` to load the polygons and add the nine remaining station records.
5. Run [spatial_queries.sql](queries/spatial_queries.sql) to create the neighbourhood view. Select each numbered query separately to inspect its result.

In QGIS, load `public.v_mahalle_erisim` with `id` as the unique key. Classify `public_count` using the five intervals shown in Figure 1 (0, 1–5, 6–13, 14–22 and 23–34).
