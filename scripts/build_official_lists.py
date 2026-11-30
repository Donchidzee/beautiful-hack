#!/usr/bin/env python3
"""Builds the official lists the app bundles in Rules/Data, from public sources only.

  medicines.json  AIFA: every authorised pack and whether it needs a prescription. CC BY 4.0
  sellers.json    the online sellers authorised by the Ministry of Health

The Ministry's site blocks scripts: save its national list once from a browser into data/raw/,
in a file whose name starts with "ministero-". Until then, the regional open data of Puglia is used.

Run: python3 scripts/build_official_lists.py [--refresh]
"""
import csv
import io
import json
import os
import re
import sys
import unicodedata
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "data", "raw")
OUT = os.path.join(ROOT, "Rules", "Data")

AIFA = "https://drive.aifa.gov.it/farmaci/confezioni_fornitura.csv"
PUGLIA = ("https://dati.puglia.it/ckan/dataset/47326aa4-5377-496f-bc40-441b03050a1c/resource/"
          "ef7f6edb-c278-45a7-b524-7daafcaf0515/download/"
          "dataset-risorsa-farmacie-autorizzate-alla-vendita-online.xlsx-al-16-set-2025.csv")
ADDRESS = re.compile(r"(?:https?://)?(?:www\.)?((?:[a-z0-9-]+\.)+(?:it|com|eu|net|org|shop|store|online|info|biz))\b")
INSTITUTIONS = ("gov.it", "w3.org")


def download(url, name, refresh):
    path = os.path.join(RAW, name)
    if refresh or not os.path.exists(path):
        os.makedirs(RAW, exist_ok=True)
        request = urllib.request.Request(url, headers={"User-Agent": "FarmacoSicuro lists"})
        with urllib.request.urlopen(request, timeout=180) as response, open(path, "wb") as file:
            file.write(response.read())
    return path


def folded(text):
    """Lower case, no accents, single spaces: how the app reads the screen."""
    plain = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode().lower()
    return " ".join(re.sub(r"[^a-z0-9]+", " ", plain).split())


def supply(regime):
    regime = regime.lower()
    if regime.startswith("medicinali non soggetti"):
        return "otc"
    return "rx" if "soggetti a prescrizione" in regime else None


def combined(supplies):
    return next(iter(supplies)) if len(supplies) == 1 else "mixed"


def medicines(refresh):
    path = download(AIFA, "aifa-confezioni.csv", refresh)
    brands, ingredients, packs = {}, {}, 0
    for row in csv.DictReader(io.StringIO(open(path, encoding="utf-8").read()), delimiter=";"):
        regime = supply(row["FORNITURA"])
        if row["STATO_AMMINISTRATIVO"] != "Autorizzata" or not regime:
            continue
        packs += 1
        names = [folded(n) for n in row["PA_ASSOCIATI"].split("/") if folded(n)]
        brand = brands.setdefault(folded(row["DENOMINAZIONE"]), {"supply": set(), "names": names})
        brand["supply"].add(regime)
        if len(names) == 1:
            ingredients.setdefault(names[0], set()).add(regime)
            # «Nafazolina nitrato» is also written «nafazolina».
            first = names[0].split()[0]
            if len(first) >= 6 and first != names[0]:
                ingredients.setdefault(first, set()).add(regime)
    return packs, {
        "brands": {name: [combined(b["supply"]), " + ".join(b["names"][:2]) or "farmaco dell'elenco AIFA"]
                   for name, b in sorted(brands.items()) if len(name) >= 4},
        "ingredients": {name: combined(s) for name, s in sorted(ingredients.items())},
    }


def addresses(text):
    found = {m.group(1) for m in ADDRESS.finditer(text.lower())}
    return {a for a in found if not a.endswith(INSTITUTIONS)}


def sellers(refresh):
    hosts, sources = set(), []
    for name in sorted(os.listdir(RAW)):
        if name.startswith("ministero-"):
            found = addresses(open(os.path.join(RAW, name), encoding="utf-8", errors="ignore").read())
            hosts |= found
            sources.append(f"Ministero della Salute: {len(found)}")
    regional = set()
    for row in csv.DictReader(open(download(PUGLIA, "puglia-farmacie-online.csv", refresh), encoding="utf-8")):
        regional |= addresses(row.get("INDIRIZZO WEB") or "")
    hosts |= regional
    sources.append(f"Regione Puglia: {len(regional)}")
    return sources, {"hosts": sorted(hosts)}


def write(name, value):
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as file:
        json.dump(value, file, ensure_ascii=False, separators=(",", ":"))


def main():
    refresh = "--refresh" in sys.argv
    packs, medicine_list = medicines(refresh)
    sources, seller_list = sellers(refresh)
    write("medicines.json", medicine_list)
    write("sellers.json", seller_list)
    print(f"AIFA: {packs:,} packs, {len(medicine_list['brands']):,} medicines, "
          f"{len(medicine_list['ingredients']):,} active ingredients")
    print(f"Authorised sellers: {len(seller_list['hosts']):,} ({', '.join(sources)})")


if __name__ == "__main__":
    main()
