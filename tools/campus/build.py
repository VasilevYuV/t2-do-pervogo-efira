"""Build two editable Roblox levels with a single local shuttle connection."""

from pathlib import Path
import xml.etree.ElementTree as ET

from architecture import curtain
from brand import include_geometry
from festival import build_festival
from model import (
    INK,
    PAPER,
    PEARL,
    SAGE,
    SLATE,
    STEEL,
    bench,
    board,
    disc,
    item,
    model,
    part,
    place_model,
    prop,
    rotation,
    sign,
)
from layout import level
from office import build_office
from street import avenue, bus_stop, tree


FESTIVAL_OFFSET = 2400
OFFICE_ROUTE = {
    "OfficeEntry": (0, 0.12, 21.5),
    "Reception": (-12, level(1), 12),
    "Turnstile": (32.5, level(1), 8.2),
    "SecureSide": (33, level(1), -6),
    "ServiceLobby2": (-22, level(2), -27),
    "ServiceLobby3": (-22, level(3), -27),
    "LiftLobby": (24, level(1), -32),
    "LiftUpper": (24, level(5), -32),
    "DispatchDesk": (85, level(5), 13),
    "YuraDesk": (56.8, level(5), 17),
    "LabBench": (79, level(5), -19),
    "StairFoot": (-72, level(1), -1),
    "Stair2": (-52, level(2), 1),
    "Stair3": (-52, level(3), 1),
    "Stair4": (-52, level(4), 1),
    "StairTop": (-52, level(5), 1),
    "Cafe": (73, level(1), 17),
    "PlanningStudio": (69, level(4), -33),
    "OfficeBoarding": (45.8, 0.12, 80.7),
    "OfficeArrival": (52, 0.12, 73.3),
}
FESTIVAL_ROUTE = {
    "FestivalBoarding": (29.8, 0.12, 80.7),
    "FestivalArrival": (33, 0.12, 72),
    "GateApproach": (0, 0.12, 49),
    "GateMeasure": (0, 0.12, 28),
    "StageMeasure": (-4, 0.12, -36),
    "FieldBench": (-41, 0.38, -4.3),
    "FinalScreen": (6, 0.12, -40),
}


def anchors(folder, locations, dx=0):
    for name, (x, y, z) in locations.items():
        yaw = 130 if name.startswith("Lift") else (17 if name == "FestivalArrival" else 0)
        part(
            folder,
            name,
            (x + dx, y, z),
            (0.2, 0.1, 0.2),
            PAPER,
            solid=False,
            alpha=1,
            shadow=False,
            rot=rotation(yaw),
        )


def landscape_edges(level):
    # Back the scenery with a local horizon; each level has its own physical perimeter.
    boundary = model(level, "LandscapeEdge")
    for z in (-158, 151):
        part(boundary, "Hedge", (0, 2.2, z), (416, 4.4, 5), "667F69", "grass")
        part(
            boundary,
            "Limit",
            (0, 24, z + (2 if z > 0 else -2)),
            (421, 48, 1),
            SAGE,
            alpha=1,
            shadow=False,
        )
    for x in (-208, 208):
        part(boundary, "Hedge", (x, 2.2, -3.5), (5, 4.4, 310), "667F69", "grass")
        part(boundary, "Limit", (x, 24, -4), (1, 48, 312), SAGE, alpha=1, shadow=False)


def office_street(level):
    block = model(level, "OfficeStreet")
    part(block, "Parkland", (0, -1.27, 0), (455, 2, 350), "82927E", "grass")
    for a, b, near, far in (
        (-127.5, 127.5, 44, 81.5),
        (-127.5, -101, 21, 44),
        (-32, 32, 17, 44),
        (32, 103, 38, 44),
        (103, 127.5, 21, 44),
    ):
        part(
            block,
            "Approach",
            ((a + b) / 2, -0.32, (near + far) / 2),
            (b - a, 0.85, far - near),
            "CCD0CA",
            "concrete",
        )
    avenue(level, 95, "OfficeAvenue")
    bus_stop(level, 38, 88, "Медиафест")
    for i, (x, z, height) in enumerate(
        (
            (-117, 62, 16),
            (-93, 66, 21),
            (-60, 67, 18),
            (79, 62, 18),
            (104, 59, 22),
            (122, 43, 17),
            (-23, 62, 11),
            (116, -40, 20),
        )
    ):
        tree(block, x, z, height, i)
    for x in (-104, -73, 76, 112):
        bench(block, "Bench", x, 70)
    for x in (-18, -13, 13, 18):
        disc(block, "EntryBollard", (x, 1.07, 40), 0.77, 2.14, STEEL, solid=True)
    tablet = model(block, "CampusDirectory")
    part(tablet, "StoneBlade", (-15, 5.2, 35), (7.5, 10.4, 1.05), "424D52", "slate")
    board(tablet, "TenantMark", (-15, 7.95, 35.64), 6.35, 3.45, INK, mark=((0.06, 0.12, 0.88, 0.76), 0.11))
    sign(tablet, "Directory", (-15, 4.47, 35.67), 6.4, 2.3, "Вход", color=PEARL, ink=INK)
    sign(block, "ShuttleArrow", (20, 4, 42), 9.5, 2.8, "Автобус", kicker="К ОСТАНОВКЕ", yaw=180)
    part(block, "WayfindingPost", (20, 1.95, 42), (0.39, 3.9, 0.46), STEEL, "metal")
    # Two stepped neighbours extend the street elevation visible in the reference panoramas.
    for x, z, w, h in ((-151, -13, 69, 51), (157, -38, 71, 43)):
        neighbour = model(block, "NeighbouringWing")
        part(neighbour, "OfficeBlock", (x, h / 2, z - 21), (w, h, 43), "586A76", "metal")
        curtain(
            neighbour, "Facade", (x - w / 2, z + 1), (x + w / 2, z + 1), (0, 1), 3, h, transparent=False
        )
        side = 1 if x < 0 else -1
        curtain(
            neighbour,
            "Return",
            (x + side * (w / 2 + 0.4), z - 42),
            (x + side * (w / 2 + 0.4), z + 1),
            (side, 0),
            3,
            h,
            transparent=False,
        )
        part(neighbour, "Parapet", (x, h + 0.55, z - 21), (w + 1.8, 1.1, 45), SLATE, "metal")
    for i in range(10):
        tree(block, -172 + i * 38, -117 - (i % 2) * 6, 19 + (i % 3) * 3, i)
    spawn = part(
        block,
        "Spawn",
        (2, 0.20, 55),
        (3.7, 0.12, 2.6),
        PAPER,
        solid=False,
        alpha=1,
        cls="SpawnLocation",
        shadow=False,
    )
    prop(spawn, "bool", "Neutral", "true")
    prop(spawn, "int", "Duration", 0)


def main():
    root = ET.Element("roblox", version="4")
    campus = model(root, "Campus")
    office = model(campus, "OfficeLevel")
    office_street(office)
    build_office(office)
    landscape_edges(office)
    festival = model(campus, "FestivalLevel")
    build_festival(festival)
    landscape_edges(festival)
    place_model(festival, (FESTIVAL_OFFSET, 0, 0))
    route = item(campus, "Folder", "Route")
    anchors(route, OFFICE_ROUTE)
    anchors(route, FESTIVAL_ROUTE, FESTIVAL_OFFSET)
    include_geometry(root)
    ET.indent(root, space="  ")
    output = Path(__file__).resolve().parents[2] / "assets" / "t2" / "Campus.rbxmx"
    ET.ElementTree(root).write(output, encoding="utf-8", xml_declaration=True)
    for location in (office, festival):
        name = location.findtext("./Properties/string[@name='Name']")
        count = sum(1 for obj in location.iter("Item") if obj.get("class") == "Part")
        print(f"{name}: {count} parts")


if __name__ == "__main__":
    main()
