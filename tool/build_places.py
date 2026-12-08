#!/usr/bin/env python3
"""Rebuild assets/data/*.tsv from the public GeoNames dumps.

    python3 tool/build_places.py            # downloads what is missing, rebuilds
    python3 tool/build_places.py --no-download

Sources
  cities500.txt           settlements of 500+ people, with admin-1 code and IANA timezone
  admin1CodesASCII.txt    the admin-1 (governorate/province) table
  countryInfo.txt         the country table
  alternateNamesV2.txt    Arabic names, keyed by language tag (isolanguage == "ar")

Arabic country names come from CLDR (ar/territories.json), which is fetched too.

Output (three tab separated files, ~4.5 MB in total):
  countries.tsv  iso  name_en  name_ar  lat  lon  tz
  regions.tsv    cc   a1       name_en  name_ar  lat  lon  tz
  cities.tsv     cc   a1       name_en  name_ar  lat  lon  tz  pop

Coordinates for a region are the population weighted centre of its own
settlements, never its capital. Regions with no settlement in the dump fall back
to their country centre, which only affects a handful of uninhabited atolls.
"""
import argparse
import collections
import json
import os
import re
import subprocess
import sys
import zipfile

GEO = "https://download.geonames.org/export/dump"
CLDR = ("https://raw.githubusercontent.com/unicode-org/cldr-json/main/"
        "cldr-json/cldr-localenames-full/main/ar/territories.json")
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "assets", "data")
CACHE = os.path.join(HERE, ".build", "geo")

ARABIC = re.compile(r"[\u0600-\u06FF]")
LATIN = re.compile(r"[A-Za-z]")
# letters that Arabic place names do not use (Persian, Urdu, Uyghur additions)
NON_ARABIC = re.compile(r"[\u067E\u0686\u0698\u06A9\u06AF\u06CC\u06D5\u06C0"
                        r"\u06C1\u06C2\u06C3\u06CD\u06CF\u06D2\u06D3\u06D4]")
SKIP_COUNTRIES = {"AN", "CS", "AQ", "BV", "HM", "UM", "IO"}  # obsolete or uninhabited

# The Egyptian authority's calendar runs one day ahead of the tabular civil
# calendar; these names are the governorates as published there.
EG_AR = {
    "EG.01": "الدقهلية", "EG.02": "البحر الأحمر", "EG.03": "البحيرة", "EG.04": "الفيوم",
    "EG.05": "الغربية", "EG.06": "الإسكندرية", "EG.07": "الإسماعيلية", "EG.08": "الجيزة",
    "EG.09": "المنوفية", "EG.10": "المنيا", "EG.11": "القاهرة", "EG.12": "القليوبية",
    "EG.13": "الوادي الجديد", "EG.14": "الشرقية", "EG.15": "السويس", "EG.16": "أسوان",
    "EG.17": "أسيوط", "EG.18": "بني سويف", "EG.19": "بورسعيد", "EG.20": "دمياط",
    "EG.21": "كفر الشيخ", "EG.22": "مطروح", "EG.23": "قنا", "EG.24": "سوهاج",
    "EG.26": "جنوب سيناء", "EG.27": "شمال سيناء", "EG.28": "الأقصر",
}


def fetch(name):
    path = os.path.join(CACHE, name)
    if os.path.exists(path):
        return path
    os.makedirs(CACHE, exist_ok=True)
    url = f"{GEO}/{name}" if not name.startswith("http") else name
    print(f"  downloading {url}")
    subprocess.run(["curl", "-sL", "-o", path, url], check=True)
    if path.endswith(".zip"):
        with zipfile.ZipFile(path) as z:
            z.extractall(CACHE)
        return os.path.join(CACHE, name.replace(".zip", ""))
    return path


def clean(s):
    return (s or "").replace("\t", " ").replace("\n", " ").strip()


def usable(name):
    return (bool(name) and bool(ARABIC.search(name)) and not LATIN.search(name)
            and not NON_ARABIC.search(name) and 2 <= len(name) <= 40)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-download", action="store_true")
    args = ap.parse_args()
    if args.no_download and not os.path.isdir(CACHE):
        sys.exit(f"no cached dumps in {CACHE}")

    cities_path = fetch("cities500.zip")
    admin1_path = fetch("admin1CodesASCII.txt")
    country_path = fetch("countryInfo.txt")
    alt_path = fetch("alternateNamesV2.zip")
    cldr_path = fetch(CLDR)

    admin1 = {}
    with open(admin1_path, encoding="utf-8") as f:
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) >= 4:
                admin1[p[0]] = (p[1], p[3])

    countries = {}
    with open(country_path, encoding="utf-8") as f:
        for line in f:
            if line.startswith("#") or not line.strip():
                continue
            p = line.rstrip("\n").split("\t")
            if len(p) >= 9 and p[0] not in SKIP_COUNTRIES:
                countries[p[0]] = p[4]

    cldr = json.load(open(cldr_path, encoding="utf-8"))
    cldr = cldr["main"]["ar"]["localeDisplayNames"]["territories"]

    settlements = []
    with open(cities_path, encoding="utf-8") as f:
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) < 18 or p[8] not in countries:
                continue
            settlements.append({
                "gid": p[0], "name": p[1], "alt": p[3],
                "lat": float(p[4]), "lon": float(p[5]),
                "cc": p[8], "a1": p[10], "pop": int(p[14] or 0), "tz": p[17],
            })

    ids = {s["gid"] for s in settlements} | {g[1] for g in admin1.values()}
    arabic = {}
    preferred = set()
    with open(alt_path, encoding="utf-8") as f:
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) < 5 or p[2] != "ar" or p[1] not in ids:
                continue
            name = p[3].strip()
            if not usable(name):
                continue
            if p[4] == "1":
                arabic[p[1]] = name
                preferred.add(p[1])
            elif p[1] not in preferred:
                if p[1] not in arabic or len(name) < len(arabic[p[1]]):
                    arabic[p[1]] = name

    def fallback(alt):
        cands = [n.strip() for n in (alt or "").split(",")
                 if usable(n.strip()) and n.strip().startswith("ال")]
        cands.sort(key=lambda s: (len(s), s))
        return cands[0] if cands else ""

    buckets = collections.defaultdict(list)
    for s in settlements:
        if s["a1"]:
            buckets[(s["cc"], s["a1"])].append(s)

    regions = []
    for (cc, a1), group in sorted(buckets.items()):
        total = sum(c["pop"] for c in group) or 1
        key = f"{cc}.{a1}"
        name_en, gid = admin1.get(key, (a1, ""))
        regions.append({
            "cc": cc, "a1": a1, "name_en": name_en,
            "name_ar": EG_AR.get(key) or arabic.get(gid, ""),
            "lat": round(sum(c["lat"] * c["pop"] for c in group) / total, 4),
            "lon": round(sum(c["lon"] * c["pop"] for c in group) / total, 4),
            "tz": collections.Counter(c["tz"] for c in group).most_common(1)[0][0],
        })

    seen = {r["cc"] + "." + r["a1"] for r in regions}
    by_country = collections.defaultdict(list)
    for s in settlements:
        by_country[s["cc"]].append(s)
    for key, (name_en, gid) in sorted(admin1.items()):
        if key in seen:
            continue
        cc, a1 = key.split(".", 1)
        group = by_country.get(cc)
        if not group:
            continue
        total = sum(c["pop"] for c in group) or 1
        regions.append({
            "cc": cc, "a1": a1, "name_en": name_en, "name_ar": arabic.get(gid, ""),
            "lat": round(sum(c["lat"] * c["pop"] for c in group) / total, 4),
            "lon": round(sum(c["lon"] * c["pop"] for c in group) / total, 4),
            "tz": collections.Counter(c["tz"] for c in group).most_common(1)[0][0],
        })

    cities = [s for s in settlements if s["pop"] >= 5000]
    for s in cities:
        s["name_ar"] = arabic.get(s["gid"], "") or fallback(s["alt"])

    country_rows = []
    for iso, name_en in sorted(countries.items()):
        group = by_country.get(iso)
        if not group:
            continue
        total = sum(c["pop"] for c in group) or 1
        name_ar = cldr.get(iso) or ""
        country_rows.append({
            "iso": iso, "name_en": name_en,
            "name_ar": name_ar if usable(name_ar) else "",
            "lat": round(sum(c["lat"] * c["pop"] for c in group) / total, 4),
            "lon": round(sum(c["lon"] * c["pop"] for c in group) / total, 4),
            "tz": collections.Counter(c["tz"] for c in group).most_common(1)[0][0],
        })

    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, "countries.tsv"), "w", encoding="utf-8") as f:
        f.write("iso\tname_en\tname_ar\tlat\tlon\ttz\n")
        for r in country_rows:
            f.write(f"{r['iso']}\t{clean(r['name_en'])}\t{clean(r['name_ar'])}"
                    f"\t{r['lat']}\t{r['lon']}\t{r['tz']}\n")
    with open(os.path.join(OUT, "regions.tsv"), "w", encoding="utf-8") as f:
        f.write("cc\ta1\tname_en\tname_ar\tlat\tlon\ttz\n")
        for r in regions:
            f.write(f"{r['cc']}\t{r['a1']}\t{clean(r['name_en'])}\t{clean(r['name_ar'])}"
                    f"\t{r['lat']}\t{r['lon']}\t{r['tz']}\n")
    with open(os.path.join(OUT, "cities.tsv"), "w", encoding="utf-8") as f:
        f.write("cc\ta1\tname_en\tname_ar\tlat\tlon\ttz\tpop\n")
        for s in sorted(cities, key=lambda s: (s["cc"], s["a1"], -s["pop"])):
            f.write(f"{s['cc']}\t{s['a1']}\t{clean(s['name'])}\t{clean(s['name_ar'])}"
                    f"\t{round(s['lat'], 4)}\t{round(s['lon'], 4)}\t{s['tz']}\t{s['pop']}\n")

    print(f"countries {len(country_rows)}  regions {len(regions)}  cities {len(cities)}")
    print(f"arabic names: countries "
          f"{sum(1 for r in country_rows if r['name_ar'])}/{len(country_rows)}, "
          f"regions {sum(1 for r in regions if r['name_ar'])}/{len(regions)}, "
          f"cities {sum(1 for c in cities if c['name_ar'])}/{len(cities)}")


if __name__ == "__main__":
    main()
