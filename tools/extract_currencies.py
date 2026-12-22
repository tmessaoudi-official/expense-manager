#!/usr/bin/env python3
"""Write packages/engines/data/currencies.json from the two pinned standards. Run by hand, only to move a pin.

Usage: tools/extract_currencies.py <list-one.xml> <cldr-numbers-full.tgz> <cldr-core.tgz>

The three files come from the addresses in SOURCES. Their fingerprints are checked, so the same command always writes
the same file. `tool/generate_currencies.dart` then turns the file into Dart, without the network.
"""
import hashlib
import json
import pathlib
import sys
import tarfile
import xml.etree.ElementTree as ElementTree

SOURCES = {
    "iso": {
        "name": "ISO 4217 List One, published 2026-09-17",
        "url": "https://www.six-group.com/dam/download/financial-information/data-center/iso-currrency/lists/list-one.xml",
        "sha256": "33139b438657d1cee116ba737807ea71d19d6de4b90f799a09c56f0cc6a1b0ff",
    },
    "cldr-numbers-full": {
        "name": "Unicode CLDR 49.0.0",
        "url": "https://registry.npmjs.org/cldr-numbers-full/-/cldr-numbers-full-49.0.0.tgz",
        "sha256": "753da9481ac5c0d0566a23ab89c3945d7e4cb1dae6f6d5a87c0329a8640e7593",
    },
    "cldr-core": {
        "name": "Unicode CLDR 49.0.0",
        "url": "https://registry.npmjs.org/cldr-core/-/cldr-core-49.0.0.tgz",
        "sha256": "085b1c7d83f00692505c79d575c21eea89534466eb3e70b455688851a45c87bc",
    },
}
# The app's locale, and the CLDR folder it is read from.
LOCALES = {"fr-FR": "fr", "fr-TN": "fr-TN", "en-GB": "en-GB", "en-US": "en", "ar-TN": "ar-TN"}


def checked(path, source):
    data = pathlib.Path(path).read_bytes()
    found = hashlib.sha256(data).hexdigest()
    if found != source["sha256"]:
        sys.exit(f"{path} is not the pinned file: {found}")
    return data


def member(tar, name):
    return json.load(tar.extractfile("package/" + name))


def main(list_one, numbers_full, core):
    iso = ElementTree.fromstring(checked(list_one, SOURCES["iso"]))
    checked(numbers_full, SOURCES["cldr-numbers-full"])
    checked(core, SOURCES["cldr-core"])
    with tarfile.open(core) as tar:
        data = member(tar, "supplemental/currencyData.json")["supplemental"]["currencyData"]
    fractions = data["fractions"]

    locales, words = {}, {}
    with tarfile.open(numbers_full) as tar:
        def read(folder, name):
            return member(tar, f"main/{folder}/{name}.json")["main"][folder]["numbers"]

        for locale, folder in LOCALES.items():
            numbers = read(folder, "numbers")
            symbols = numbers["symbols-numberSystem-latn"]
            native = numbers.get("symbols-numberSystem-arab")
            locales[locale] = {
                "pattern": numbers["currencyFormats-numberSystem-latn"]["standard"],
                "decimal": symbols["decimal"],
                "group": symbols["group"],
                "minus": symbols["minusSign"],
                "native": native and {k: native[k] for k in ("decimal", "group", "minusSign")},
            }
            words[locale] = read(folder, "currencies")["currencies"]
        root = read("und", "currencies")["currencies"]

    currencies = {}
    for entry in iso.iter("CcyNtry"):
        code = entry.findtext("Ccy")
        if code is None or code in currencies:
            continue
        units = entry.findtext("CcyMnrUnts")
        exponent = int(units) if units.isdigit() else 0
        fraction = fractions.get(code, fractions["DEFAULT"])
        digits = int(fraction["_digits"])
        cash_digits = int(fraction.get("_cashDigits", digits))
        # CLDR counts the step in the last cash decimal. The app counts it in stored minor units.
        step = int(fraction.get("_cashRounding", 0)) * 10 ** max(exponent - cash_digits, 0)
        name = entry.findtext("CcyNm")
        row = {
            "code": code,
            "numeric": entry.findtext("CcyNbr"),
            "exponent": exponent,
            "accountable": units.isdigit(),
            "digits": min(digits, exponent),
            "cash_digits": min(cash_digits, exponent),
            "cash_step": step,
            "symbol": root.get(code, {}).get("symbol", code),
        }
        for key, locale in (("en", "en-GB"), ("fr", "fr-FR"), ("ar", "ar-TN")):
            row["name_" + key] = words[locale].get(code, {}).get("displayName", name)
        for key, locale in (("en", "en-GB"), ("fr", "fr-FR")):
            known = words[locale].get(code, {})
            row["one_" + key] = known.get("displayName-count-one", row["name_" + key])
            row["many_" + key] = known.get("displayName-count-other", row["name_" + key])
        currencies[code] = row

    for locale, entry in locales.items():
        entry["symbols"] = {
            code: words[locale][code]["symbol"]
            for code in sorted(currencies)
            if words[locale].get(code, {}).get("symbol", code) != code
        }

    countries = {}
    for region, history in data["region"].items():
        current = [
            code
            for entry in history
            for code, dates in entry.items()
            if "_to" not in dates and dates.get("_tender") != "false" and code in currencies
        ]
        if current:
            # Some countries list a neighbour's currency first: Lesotho uses the rand beside its own loti.
            own = [code for code in current if code.startswith(region)]
            countries[region] = (own or current)[0]

    out = pathlib.Path(__file__).resolve().parent.parent / "packages/engines/data/currencies.json"
    result = {
        "sources": SOURCES,
        "iso_list_version": iso.get("Pblshd"),
        "cldr_version": "49.0.0",
        "currencies": [currencies[code] for code in sorted(currencies)],
        "locales": locales,
        "countries": dict(sorted(countries.items())),
    }
    text = json.dumps(result, ensure_ascii=True, indent=1) + "\n"
    out.write_text(text, encoding="ascii")
    # A decimal count changed by hand in the file would otherwise look like the standard.
    fingerprint = hashlib.sha256(text.encode("ascii")).hexdigest()
    (out.parent / "currencies.sha256").write_text(fingerprint + "\n", encoding="ascii")
    print(f"{len(currencies)} currencies, {len(countries)} countries, {len(locales)} locales")


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
