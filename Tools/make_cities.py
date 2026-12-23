#!/usr/bin/env python3
"""Makes ClearSkies/Resources/cities.json: the cities people can search for and post from.

The data is GeoNames (https://www.geonames.org, CC BY 4.0, credited in About). It is read from two public
copies, so nothing else is needed than:
    pip download --no-deps geonamescache==3.0.2      then unzip it   -> geonamescache/data/cities1000.json
    npm pack cities.json@1.1.67                      then unpack it  -> package/admin1.json (names of regions)
Run:
    python3 Tools/make_cities.py cities1000.json admin1.json ClearSkies/Resources/cities.json

Which cities: everything with 100,000 people or more, the biggest places of every country, and smaller towns
where nothing else is within 60 km (so "Use my location" finds something almost everywhere people live).
Cities already in the list are kept exactly as they are, because phones may have saved them.
The biggest city comes first: the app uses that order for search results.
"""
import json, math, sys, unicodedata

BIG = 100_000          # everyone this size or bigger
SMALL = 15_000         # the smallest town that may fill a gap
GAP_KM = 60
SUBURB_KM = 15         # a district this close to a city 8 times its size counts as that city (Islington is London)
PER_COUNTRY = 3        # at least this many for every country or territory


def km(a, b):
    p1, p2 = math.radians(a["lat"]), math.radians(b["lat"])
    dp, dl = p2 - p1, math.radians(b["lng"] - a["lng"])
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 12742 * math.asin(min(1, math.sqrt(h)))


def plain(text):
    text = unicodedata.normalize("NFD", text or "")
    return "".join(c for c in text if not unicodedata.combining(c)).lower().strip()


def main(cities_path, regions_path, out_path):
    regions = {r["code"]: r["name"] for r in json.load(open(regions_path))}
    places = []
    for c in json.load(open(cities_path)).values():
        region = regions.get(f'{c["countrycode"]}.{c["admin1code"]}')
        if region and plain(region) == plain(c["name"]):
            region = None                      # "Singapore, Singapore" says it twice
        place = {"name": c["name"], "region": region, "countryCode": c["countrycode"],
                 "lat": round(c["latitude"], 4), "lng": round(c["longitude"], 4)}
        names = {plain(n) for n in [c["name"], *c["alternatenames"]]}
        places.append((c["population"], place, names))
    places.sort(key=lambda p: (-p[0], p[1]["name"]))

    old = json.load(open(out_path))
    kept, taken = [], set()
    for city in old:                           # find how big each city we already had is
        near = [(i, p) for i, p in enumerate(places)
                if p[1]["countryCode"] == city["countryCode"] and plain(city["name"]) in p[2] and km(city, p[1]) < 50]
        population = 0
        if near:
            i, p = near[0]
            population = p[0]
            taken.add(i)
        else:
            print("not in GeoNames under this name, kept anyway:", city["name"])
        kept.append((population, city))

    ids = {(c["countryCode"], c["name"], c["region"]) for _, c in kept}
    grid = {}

    def add_to_grid(population, c):
        grid.setdefault((int(c["lat"] // 1), int(c["lng"] // 1)), []).append((population, c))

    def around(c, reach):
        wide = min(180, int(reach / (111 * max(0.05, math.cos(math.radians(c["lat"]))))) + 1)
        for y in (-1, 0, 1):
            for x in range(-wide, wide + 1):
                for other in grid.get((int(c["lat"] // 1) + y, int(c["lng"] // 1) + x), []):
                    if km(c, other[1]) < reach:
                        yield other

    def has_neighbour(c):
        return any(True for _ in around(c, GAP_KM))

    def is_suburb(population, c):
        return any(big >= 8 * population and other["countryCode"] == c["countryCode"]
                   for big, other in around(c, SUBURB_KM))

    per_country = {}
    for population, c in kept:
        add_to_grid(population, c)
        per_country[c["countryCode"]] = per_country.get(c["countryCode"], 0) + 1
    chosen = list(kept)
    for i, (population, c, _) in enumerate(places):          # biggest first
        code = c["countryCode"]
        wanted = population >= BIG or per_country.get(code, 0) < PER_COUNTRY
        if i in taken or (c["countryCode"], c["name"], c["region"]) in ids:
            continue
        if per_country.get(code, 0) >= PER_COUNTRY and is_suburb(population, c):
            continue
        if wanted or (population >= SMALL and not has_neighbour(c)):
            chosen.append((population, c))
            ids.add((code, c["name"], c["region"]))
            per_country[code] = per_country.get(code, 0) + 1
            add_to_grid(population, c)

    chosen.sort(key=lambda p: (-p[0], p[1]["name"]))
    rows = [json.dumps({k: v for k, v in c.items() if v is not None}, ensure_ascii=False, separators=(",", ":"))
            for _, c in chosen]
    with open(out_path, "w") as f:             # one city per line, so changes are easy to see
        f.write("[\n" + ",\n".join(rows) + "\n]\n")
    print(len(rows), "cities in", len(per_country), "countries and territories")


main(*sys.argv[1:])
