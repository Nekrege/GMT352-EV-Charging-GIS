-- GMT352 | Run after the station import in pgAdmin.
-- Real station locations, simulated users, vehicles, ports and activity.
-- Each public station gets two hypothetical sockets. No live availability is inferred.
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
    LOCK TABLE public.users, public.vehicles, public.charging_points,
        public.reservations, public.charging_sessions IN SHARE ROW EXCLUSIVE MODE;
    IF EXISTS (SELECT FROM public.users)
        OR EXISTS (SELECT FROM public.vehicles)
        OR EXISTS (SELECT FROM public.charging_points)
        OR EXISTS (SELECT FROM public.reservations)
        OR EXISTS (SELECT FROM public.charging_sessions) THEN
        RAISE NOTICE 'Seed skipped. At least one target table already has data.';
        RETURN;
    END IF;
    SELECT array_agg(station_id ORDER BY source_station_id COLLATE "C") INTO stations
    FROM public.charging_stations
    WHERE NOT is_synthetic AND access_type='HALKA_ACIK'
      AND data_source='cankaya_mevcut_sarj_istasyonlari';
    IF cardinality(stations) IS DISTINCT FROM 390 THEN
        RAISE EXCEPTION 'Expected 390 public stations from the local import';
    END IF;

    FOR i IN 1..300 LOOP
        INSERT INTO public.users(full_name,email,registration_date)
        VALUES ('Demo Driver ' || i, 'driver' || i || '@example.invalid',
                DATE '2025-01-01' + (i % 280))
        RETURNING user_id INTO j;
        drivers[i] := j;
    END LOOP;

    FOR i IN 1..350 LOOP
        INSERT INTO public.vehicles(user_id,brand,model,battery_capacity,connector_type)
        VALUES (drivers[1+(i-1)%300], 'Demo EV',
            CASE WHEN i%2=1 THEN 'City' ELSE 'Tour' END,
            CASE WHEN i%2=1 THEN 55 ELSE 78 END,
            CASE WHEN i%2=1 THEN 'Type 2' ELSE 'CCS2' END)
        RETURNING vehicle_id INTO j;
        cars[i] := j;
    END LOOP;

    FOR i IN 1..780 LOOP
        ac := i%2=1;
        INSERT INTO public.charging_points(station_id,connector_type,power_kw,charging_type,status)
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
            INSERT INTO public.reservations(vehicle_id,point_id,start_time,end_time,status)
            VALUES (v,j,t,t+INTERVAL '1 hour','Completed');
        END IF;
        INSERT INTO public.charging_sessions(vehicle_id,point_id,start_time,end_time,energy_kwh,total_cost)
        VALUES (v,j,t,t+INTERVAL '50 minutes',kwh,
                round(kwh * CASE WHEN ac THEN 8.00 ELSE 11.00 END,2));
    END LOOP;
END;
$seed$;

SELECT (SELECT count(*) FROM public.charging_stations) AS stations,
       (SELECT count(*) FROM public.users) AS users,
       (SELECT count(*) FROM public.vehicles) AS vehicles,
       (SELECT count(*) FROM public.charging_points) AS points,
       (SELECT count(*) FROM public.reservations) AS reservations,
       (SELECT count(*) FROM public.charging_sessions) AS sessions;
