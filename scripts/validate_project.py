#!/usr/bin/env python3
import json
import plistlib
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
classic = (root / "MasterMechanic" / "ClassicCases.swift").read_text()
models = (root / "MasterMechanic" / "Models.swift").read_text()
views = (root / "MasterMechanic" / "Views.swift").read_text()
extra = (root / "MasterMechanic" / "ExtraASEQuestions.swift").read_text()
storekit_path = root / "MasterMechanic" / "MasterMechanic.storekit"

block = classic.split('private static let rawSeeds = """', 1)[1].split('"""', 1)[0]
rows = [line for line in block.splitlines() if '¦' in line]
assert len(rows) == 80, f"Expected 80 classic ROs, found {len(rows)}"
ids = []
for number, row in enumerate(rows, 1):
    fields = row.split('¦')
    assert len(fields) == 10, f"RO row {number} has {len(fields)} fields instead of 10"
    assert fields[1] in {'E','A','T','S','M','D'}, f"RO row {number} has bad difficulty {fields[1]!r}"
    int(fields[4])
    assert fields[3].strip(), f"RO row {number} is missing vehicle"
    assert fields[5].strip(), f"RO row {number} is missing complaint"
    assert fields[7].strip(), f"RO row {number} is missing root cause"
    assert fields[8].strip(), f"RO row {number} is missing repair"
    assert fields[9].strip(), f"RO row {number} is missing a rotation ID"
    ids.append(fields[0])
assert len(ids) == len(set(ids)), "Classic RO IDs are not unique"

project = (root / "MasterMechanic.xcodeproj" / "project.pbxproj").read_text()
with (root / "MasterMechanic" / "Info.plist").open("rb") as plist_file:
    info = plistlib.load(plist_file)
assert info["CFBundleShortVersionString"] == "$(MARKETING_VERSION)", "App version must follow Xcode marketing version"
assert info["CFBundleVersion"] == "$(CURRENT_PROJECT_VERSION)", "App build must follow Xcode current project version"
assert project.count("Orders in Resources") == 2 and project.count("ProCatalog.swift in Sources") == 2
minimum_evidence = {"entry": 2, "apprentice": 2, "technician": 3, "senior": 3, "master": 3, "diagnostic": 4}
tools = set(re.findall(r'\.init\(id:"(\w+)", name:".+?", symbol:".+?", hint:', (root / "MasterMechanic" / "AppData.swift").read_text()))
unique = {field: set() for field in ("id", "complaint", "cause", "repair", "explanation")}
minimum_nonproductive = {"entry": 2, "apprentice": 2, "technician": 3, "senior": 3, "master": 4, "diagnostic": 5}
interactive_counts = {level: 0 for level in minimum_evidence}
instrument_tools = {"meter": "multimeter", "scan": "scan_tool", "scope": "scope"}
for level, minimum in minimum_evidence.items():
    orders = json.loads((root / "MasterMechanic" / "Orders" / f"{level}.json").read_text())
    assert len(orders) >= 100, f"{level} only has {len(orders)} Pro orders"
    for order in orders:
        key = order["id"]
        assert re.fullmatch(r"[a-z0-9-]+", key), key
        assert order["notes"].strip() and order["mileage"] > 0, key
        assert order["vehicle"]["line"] in {"car", "utility", "electric"}, key
        for field, seen in unique.items():
            value = (order["correct"] if field in ("cause", "repair") else order)[field]
            normalized = " ".join(value.casefold().split())
            assert normalized and normalized not in seen, f"{level}/{key} missing or duplicate {field}"
            seen.add(normalized)
        options = [order["correct"]] + order["alternatives"]
        assert len(options) == 4, key
        for field in ("cause", "repair"):
            texts = {option[field].strip().casefold() for option in options}
            assert len(texts) == 4 and "" not in texts, f"{key} has ambiguous {field} options"
        tests = order["inspections"]
        assert len(set(test["id"] for test in tests)) == len(tests), key
        assert len(set(test["label"] for test in tests)) == len(tests), key
        assert sum(test["productive"] for test in tests) >= minimum, key
        assert sum(not test["productive"] for test in tests) >= minimum_nonproductive[level], key
        assert len(set(test["view"] for test in tests)) >= 2, key
        assert len(set(test["toolID"] for test in tests)) >= 2, key
        for test in tests:
            assert test["toolID"] in tools and test["label"].strip() and test["finding"].strip(), key
            assert test["view"] in {"Under Hood", "Under Vehicle", "Driver Seat", "Exterior"}, key
            instrument = test.get("interactive")
            if instrument is not None:
                interactive_counts[level] += 1
                kind, readings = instrument["kind"], instrument["readings"]
                assert test["productive"] and instrument_tools[kind] == test["toolID"], key
                assert len(readings) >= 2 and len({r["label"] for r in readings}) == len(readings), key
                for reading in readings:
                    assert reading["label"].strip() and reading["value"].strip() and reading["reference"].strip(), key
                    if kind == "scope":
                        assert len(reading["samples"]) >= 3 and all(0 <= s <= 1 for s in reading["samples"]), key
    print(f"Validated {len(orders)} Pro orders in {level}")
for level in ("technician", "senior", "master", "diagnostic"):
    assert interactive_counts[level] >= 5, (level, interactive_counts[level])
assert sum(interactive_counts.values()) >= 32, interactive_counts
print(f"Validated {sum(interactive_counts.values())} interactive instrument tests")

assert "example.com" not in models, "Placeholder production URL remains in Models.swift"
assert "ImportedCaseHook.swift" not in (root / "MasterMechanic.xcodeproj" / "project.pbxproj").read_text()
assert not (root / "MasterMechanic" / "ImportedCaseHook.swift").exists(), "Legacy global array operator hook still exists"
assert '$6.99 / month' not in views, "Hard-coded storefront price remains in the UI"
assert "practiceTest(area:area.0, questionCount:20)" in views, "Training view is not using randomized practice tests"

config = json.loads(storekit_path.read_text())
products = list(config.get("products", []))
for group in config.get("subscriptionGroups", []):
    products.extend(group.get("subscriptions", []))
product_ids = {item.get("productID") for item in products}
expected_product = "com.revpointstudios.mastermechanic.pro"
assert expected_product in product_ids, "Local StoreKit product ID does not match app code"
unlock = next(item for item in products if item.get("productID") == expected_product)
assert unlock.get("type") == "NonConsumable", "Pro must be configured as a non-consumable one-time purchase"

base_questions = len(re.findall(r'\n\s*q\("a[1-8]"', (root / "MasterMechanic" / "AppData.swift").read_text()))
scenario_count = extra.count('s("')
assert base_questions >= 8, f"Expected at least eight built-in ASE questions, found {base_questions}"
assert scenario_count >= 160, f"Expected at least 160 ASE concept scenarios, found {scenario_count}"
assert 'for variant in 0..<3' in extra, "ASE bank no longer generates three variants per concept"

assert (root / "PRIVACY.md").exists()
assert (root / "SUPPORT.md").exists()
assert (root / "MasterMechanicTests" / "MasterMechanicTests.swift").exists()
assert (root / "MasterMechanic.xcodeproj" / "xcshareddata" / "xcschemes" / "MasterMechanic.xcscheme").exists()

icon_contents = json.loads((root / "MasterMechanic" / "Assets.xcassets" / "AppIcon.appiconset" / "Contents.json").read_text())
has_icon_filename = any(item.get("filename") for item in icon_contents.get("images", []))
assert has_icon_filename, "Final 1024x1024 App Store icon is not assigned"

print(f"Validated {len(rows)} classic repair orders")
print(f"Validated {base_questions + scenario_count * 3}+ ASE-style question variants")
print("Validated one-time StoreKit Pro unlock, production URLs, randomized practice tests, and app icon")
