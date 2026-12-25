-- Run separately in the original project database. Activity is simulated.
-- 6. Driver: reservation history for one sample user.
SELECT u.user_id, v.vehicle_id, r.reservation_id, s.station_name,
       r.start_time, r.end_time, r.status
FROM public.users u JOIN public.vehicles v USING(user_id)
JOIN public.reservations r USING(vehicle_id)
JOIN public.charging_points p USING(point_id)
JOIN public.charging_stations s USING(station_id)
WHERE u.email='driver1@example.invalid'
ORDER BY r.start_time DESC;

-- 7. Operator: energy per station in the simulation, including idle simulated points.
SELECT s.station_id, s.station_name, count(c.session_id) AS sessions,
       coalesce(sum(c.energy_kwh),0) AS energy_kwh
FROM public.charging_stations s JOIN public.charging_points p USING(station_id)
LEFT JOIN public.charging_sessions c USING(point_id)
GROUP BY s.station_id, s.station_name ORDER BY energy_kwh DESC, s.station_id;

-- 8. Operator: session count and occupied hours per point during the sample.
SELECT p.point_id, p.station_id, p.charging_type, count(c.session_id) AS sessions,
       round(coalesce(sum(extract(epoch FROM (c.end_time-c.start_time))),0)/3600,2) AS occupied_hours
FROM public.charging_points p LEFT JOIN public.charging_sessions c USING(point_id)
GROUP BY p.point_id, p.station_id, p.charging_type
ORDER BY occupied_hours DESC, p.point_id;
