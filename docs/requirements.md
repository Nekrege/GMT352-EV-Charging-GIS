# System requirements

## Scope

The study covers station records within the supplied Çankaya polygons. A station is a mapped site record. A charging point represents a connector. A vehicle belongs to one user. Each reservation or charging session references one vehicle and one point. Drivers can charge without booking. The schema stores reservations and sessions separately.

## Stakeholders and acceptance criteria

| Actor | Task | Check |
|---|---|---|
| Driver | Search from a longitude and latitude | Return five public station IDs ordered by geodesic distance with ties broken by ID. |
| Driver | Compare nearby options | Count public stations within 500 m and 1 km. The smaller count cannot exceed the larger one. |
| Operator | Review a simulated session | Require valid vehicle and point references, positive energy, nonnegative cost and a later end time. |
| Municipal planner | Compare neighbourhoods | Retain polygons with zero stations and distinguish public from private access. |
| Transport planner | Calculate public stations per 10,000 residents | Omit missing or zero population from numerical rankings. |

## Interpretation and safeguards

The neighbourhood inventory supports local monitoring of sustainable mobility infrastructure under SDG 11. Station counts alone do not measure access to public transport under indicator 11.2.1. A road network, journey times and demand data would improve site selection.

Only synthetic users and session histories are used. Verify the original data licence before redistributing station records. Keep credentials out of version control. The prototype demonstrates database queries. It does not provide real-time reservations, prevent all overlapping bookings or verify live charging status.
