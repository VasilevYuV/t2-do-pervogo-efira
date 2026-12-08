"""Check the baked walking surfaces, glazing and workstation layout before opening Studio."""

import math
import xml.etree.ElementTree as ET
from itertools import combinations, pairwise
from pathlib import Path


def name(item):
    return item.findtext("Properties/string[@name='Name']")


def property_xyz(item, query):
    value = item.find("Properties/" + query)
    return tuple(float(value.findtext(axis)) for axis in "XYZ")


def position(item):
    return property_xyz(item, "CoordinateFrame[@name='CFrame']")


def size(item):
    return property_xyz(item, "Vector3[@name='size']")


def parts(item):
    return (part for part in item.iter("Item") if part.get("class") == "Part")


def child(item, key):
    return next(obj for obj in item.findall("Item") if name(obj) == key)


def top_rect(part):
    x, y, z = position(part)
    w, h, d = size(part)
    return (y + h / 2, x - w / 2, x + w / 2, z - d / 2, z + d / 2)


def overlap(a, b):
    return min(a[2], b[2]) - max(a[1], b[1]), min(a[4], b[4]) - max(a[3], b[3])


def bounds(obj):
    pos, dims = position(obj), size(obj)
    matrix = obj.find("Properties/CoordinateFrame[@name='CFrame']")
    half = [
        sum(abs(float(matrix.findtext(f"R{i}{j}"))) * d for j, d in enumerate(dims)) / 2 for i in range(3)
    ]
    return tuple((v - d, v + d) for v, d in zip(pos, half))


def check_sign_mounts(all_parts):
    printed = {
        "Indicator",
        "Identity",
        "Call",
        "Console",
        "CounterSign",
        "GateGuide",
        "RoomPlaque",
        "Directory",
        "CoveragePlan",
        "WallDisplay",
        "Storey",
        "Fascia",
    }
    boxes = {p: bounds(p) for p in all_parts}
    labels = []
    for sign in (p for p in all_parts if name(p) in printed):
        gui = sign.find("Item[@class='SurfaceGui']")
        assert gui is not None or name(sign) == "Console", name(sign)
        local_face = int(gui.findtext("Properties/token[@name='Face']")) if gui is not None else 2
        matrix = sign.find("Properties/CoordinateFrame[@name='CFrame']")
        outward = [
            float(matrix.findtext(f"R{i}{local_face % 3}")) * (1 if local_face < 3 else -1)
            for i in range(3)
        ]
        axis = max(range(3), key=lambda i: abs(outward[i]))
        side = int(outward[axis] > 0)
        box = boxes[sign]
        back = box[axis][1 - side]
        center = position(sign)
        cross = [i for i in range(3) if i != axis]
        # The back must meet the actual mounting surface, not another caption or an invisible marker.
        assert any(
            other is not sign
            and name(other) not in printed
            and abs(surface[axis][side] - back) < 0.085
            and all(surface[i][0] - 0.02 <= center[i] <= surface[i][1] + 0.02 for i in cross)
            for other, surface in boxes.items()
        ), ("Unsupported sign", name(sign), center)
        labels.append((name(sign), axis, side, box))
    for a, b in combinations(labels, 2):
        if a[1:3] != b[1:3]:
            continue
        axis, side = a[1:3]
        if abs(a[3][axis][side] - b[3][axis][side]) < 0.18:
            overlaps = [
                min(a[3][i][1], b[3][i][1]) - max(a[3][i][0], b[3][i][0]) for i in range(3) if i != axis
            ]
            assert min(overlaps) < 0.06, ("Overlapping signs", a, b)
    return len(labels)


def inspect():
    root = ET.parse(Path(__file__).resolve().parents[1] / "assets/t2/Campus.rbxmx").getroot()
    campus = child(root, "Campus")
    office_level = child(campus, "OfficeLevel")
    office = child(office_level, "Office")
    structure = child(office, "BusinessPark")
    all_parts = list(parts(office))
    signs = check_sign_mounts(all_parts)
    seats = [p for p in all_parts if name(p) == "Seat"]
    bank = child(office, "Lifts")
    units = bank.findall("Item")
    assert [name(u) for u in units] == list("ABCDEF")
    surfaces = [
        (name(p), top_rect(p))
        for p in parts(structure)
        if name(p) in {"Slab", "HalfLanding", "StoneTile"}
    ]
    surfaces.extend(
        ("Approach", top_rect(p))
        for p in parts(child(office_level, "OfficeStreet"))
        if name(p) == "Approach"
    )
    for unit in units:
        car = child(unit, "Cabin")
        deck = top_rect(child(car, "Deck"))
        for n in range(1, 6):
            landing = child(child(unit, "Landings"), f"Floor{n}")
            sill = top_rect(child(landing, "DoorTrack"))
            top = 0.12 + 21 * (n - 1)
            assert abs(sill[0] - top) < 0.001
            # The threshold butts against BOTH the passenger cabin and the landing tiles.
            surfaces.extend([(name(unit) + " sill", sill), (name(unit) + " car", (top, *deck[1:]))])
            join = min(abs(sill[i] - deck[j]) for i, j in ((3, 4), (4, 3)))
            assert join < 0.002, (name(unit), n, join)
            blade = child(landing, "Left")
            other = child(landing, "Right")
            assert 0.012 < abs(position(blade)[0] - position(other)[0]) - size(blade)[0] < 0.04
    for (ka, a), (kb, b) in combinations(surfaces, 2):
        if abs(a[0] - b[0]) < 0.035:
            assert min(overlap(a, b)) < 0.008, f"Coplanar walk surfaces {ka}/{kb}: {a}/{b}"
    for wall in structure.iter("Item"):
        panes = [p for p in wall.findall("Item") if name(p) == "BlueGlass"]
        for a, b in pairwise(panes):
            assert math.dist(position(a), position(b)) - max(size(a)[::2]) > 0.018

    people = [m for m in office.iter("Item") if m.find("Item[@class='Humanoid']") is not None]
    assert len(people) >= 15
    for person in people:
        torso = child(person, "Torso")
        assert child(person, "Humanoid").get("class") == "Humanoid" and child(person, "Shirt") is not None
        assert len(list(person.iterfind(".//Item[@class='Motor6D']"))) == 6
        root_parts = {v.get("referent") for v in person.iter("Item")}
        for ref in person.iter("Ref"):
            assert ref.text in root_parts or ref.text in ("null", None), (name(person), ref.text)
        pos = position(torso)
        if name(person) != "Coordinator":
            assert any(
                abs(position(ch)[0] - pos[0]) < 0.02
                and abs(position(ch)[2] - pos[2]) < 0.02
                and 1.4 < pos[1] - position(ch)[1] < 1.9
                for ch in seats
            ), f"Missing chair under {name(person)}"

    islands = [v for v in office.iter("Item") if name(v) == "DeskIsland"]
    stations = 0
    for group in islands:
        desks = [top_rect(v) for v in parts(group) if name(v) == "Desktop"]
        for v in group.findall("Item"):
            if name(v) != "Station":
                continue
            stations += 1
            for key in ("MonitorFoot", "Keyboard", "Mouse", "PowerDock"):
                obj = child(v, key)
                x, y, z = position(obj)
                assert any(
                    abs(top - (y - size(obj)[1] / 2)) < 0.012 and a < x < b and c < z < d
                    for top, a, b, c, d in desks
                ), ("Unsupported desk equipment", key, x, y, z)
    assert stations >= 40
    for light in (v for v in office.iter("Item") if name(v) == "SuspendedLight"):
        for cable in (v for v in parts(light) if name(v) == "Cable"):
            mount = position(cable)[1] + size(cable)[1] / 2
            assert abs((mount + 0.85 - 0.12) / 21 - round((mount + 0.85 - 0.12) / 21)) < 0.001
    for floor in ("ProjectFloor", "LearningFloor"):
        enclosed = child(office, floor)
        assert all(
            p.findtext("Properties/float[@name='Transparency']", "0") == "0"
            for p in parts(enclosed)
            if name(p) == "ClosedSuite"
        )
        assert not any(name(p) == "Station" for p in enclosed.iter("Item"))

    print(
        f"{len(surfaces)} walk surfaces, {signs} sign mounts, 30 lift thresholds, {stations} equipped desks and {len(people)} Roblox rigs checked"
    )


if __name__ == "__main__":
    inspect()
