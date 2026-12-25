# Public charging access in Çankaya

## What a station count can hide

A driver looking for a public charger cannot assume that every station on a map is available to the public. In Çankaya, five neighbourhoods have charging infrastructure but only private stations. Counting every station would classify these five neighbourhoods as served. This distinction changes the number of neighbourhoods flagged for review from 56 to 61.

Cai et al. (2024) examined the distribution of public charging services in central Shanghai. They compared service accessibility with household distribution and found a supply–demand mismatch in about 67% of the subdistricts studied. Their analysis shows why an area with many chargers may still have limited provision relative to demand. The Shanghai percentage describes their study area only.

## How the study informs the design

The Çankaya analysis applies the paper’s distinction between infrastructure supply and the population it serves. The database keeps private records for inventory purposes and uses only public records for the public provision rate. A spatial left join keeps neighbourhoods with no stations in the result. The numerator counts station identifiers, so two stations at one address may both contribute.

For each neighbourhood with a known population, the system divides its public station count by its population and multiplies by 10,000. Harbiye has 16,075 recorded residents and no public station within its boundary. This makes Harbiye a candidate for a cross-boundary distance check before any investment decision. Three areas have no usable population estimate. Their rates remain undefined.

Unlike a household-level demand model, the rate uses all residents as a proxy for potential demand. It cannot establish EV ownership, charging capacity or actual utilisation. The five nearest stations and the 500 m and 1 km searches complement the administrative counts by allowing a search across neighbourhood boundaries within the district. Both searches use geodesic distance. They cannot estimate travel time or access to stations beyond the district inventory.

## SDG 11 and measurement

Target 11.2 concerns access to sustainable transport. The project monitors a local aspect of urban transport infrastructure. Of 124 neighbourhoods, 63 (50.8%) contain at least one public station and 61 (49.2%) contain none. Each neighbourhood has equal weight in these percentages, regardless of its population.

UN indicator 11.2.1 measures the share of people with convenient access to public transport, including breakdowns by sex, age and disability. The EV figures do not measure this indicator. The reusable parts of this system are the spatial join, population denominator checks and retention of unserved areas. To contribute to an official assessment, planners would need public transport stops and service data, pedestrian network catchments, and spatially disaggregated population counts. Residents in overlapping catchments should be counted once. The current station search radii are exploratory choices for EV users.

## References

- Cai, Y., Zhang, J., Gu, Q., & Wang, C. (2024). An analytical framework for assessing equity of access to public electric vehicle charging stations: The case of Shanghai. *Sustainability, 16*(14), 6196. [Article](https://doi.org/10.3390/su16146196) · [Scopus indexing information via OUCI](https://ouci.dntb.gov.ua/en/works/96nrBRr9/)
- United Nations. [Goal 11, target 11.2 and indicator 11.2.1](https://sdgs.un.org/goals/goal11). [Access to public transport](https://unstats.un.org/sdgs/report/2021/goal-11).
- Hacettepe University undergraduate graduation project. Çankaya charging station inventory and neighbourhood polygons with population attributes. Local project files.
