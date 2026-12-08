"""Curtain walls, terraced entrance and interior circulation of the office level."""

import math

from layout import SLAB, STOREY, level

from model import (
    INK,
    LEAF,
    LIGHT,
    PEARL,
    SAGE,
    STEEL,
    WOOD,
    beam,
    color_field,
    face,
    lettering,
    item,
    model,
    part,
    prop,
    rotation,
    sign,
)

SILVER = "CCD1D2"
GLAZING = ("506678", "62788A", "566E81", "718797", "506679")


def curtain(parent, name, start, end, outward, bottom, top, *, bays=None, transparent=True):
    """Tall panes, dark mullions and projecting silver fins with continuous floor bands."""
    wall = model(parent, name)
    x1, z1 = start
    dx, dz = end[0] - x1, end[1] - z1
    length = math.hypot(dx, dz)
    bays = bays or max(2, round(length / 5.7))
    ox, oz = outward

    def strip(label, t, y, offset, span, height, depth, color, material="metal", **kw):
        size = (span, height, depth) if dx else (depth, height, span)
        return part(
            wall,
            label,
            (x1 + t * dx + ox * offset, y, z1 + t * dz + oz * offset),
            size,
            color,
            material,
            **kw,
        )

    height = top - bottom
    for i in range(bays):
        pane = strip(
            "BlueGlass",
            (i + 0.5) / bays,
            (bottom + top) / 2,
            0,
            length / bays - 0.045,
            height,
            0.32,
            GLAZING[(i * 3 + i // 3) % len(GLAZING)],
            "glass",
            alpha=0.40 if transparent else 0.04,
        )
        prop(pane, "float", "Reflectance", 0.13)
        if i % 3 == 1:
            strip(
                "OpaqueVentPanel",
                (i + 0.26) / bays,
                (bottom + top) / 2,
                0.24,
                length / bays * 0.35,
                height - 0.5,
                0.26,
                "455360",
            )
    for i in range(bays + 1):
        strip("Mullion", i / bays, (bottom + top) / 2, 0.18, 0.57, height + 0.08, 0.47, "394755")
        strip(
            "SunFin",
            i / bays,
            (bottom + top) / 2,
            0.72,
            0.30 if i % 3 else 0.49,
            height + 0.2,
            1.26 if i % 3 else 1.75,
            SILVER,
            solid=False,
        )
    y = STOREY * (math.floor(bottom / STOREY) + 1)
    while y < top - 1:
        strip("Spandrel", 0.5, y - 0.65, 0.04, length, 1.8, 0.42, "475465")
        strip("SlabEdge", 0.5, y, 0.7, length + 0.48, 0.37, 1.5, SILVER)
        y += STOREY
    for y in (bottom + 0.18, top - 0.12):
        strip("Coping", 0.5, y, 0.60, length + 0.7, 0.42, 1.25, SILVER)
    return wall


def slab(parent, name, x1, x2, z1, z2, top, thickness=0.85):
    return part(
        parent,
        name,
        ((x1 + x2) / 2, top - thickness / 2, (z1 + z2) / 2),
        (x2 - x1, thickness, z2 - z1),
        "D9D4C8",
        "smooth",
    )


def balustrade(group, a, b, height=3.45):
    """Posts and a continuous grasp rail. The inset guard has one surface per face."""
    x1, y1, z1 = a
    x2, y2, z2 = b
    length = math.hypot(x2 - x1, z2 - z1)
    for offset, thickness, color in ((0.37, 0.16, STEEL), (height, 0.27, WOOD)):
        beam(
            group,
            "Rail",
            (x1, y1 + offset, z1),
            (x2, y2 + offset, z2),
            thickness,
            color,
            "wood" if color == WOOD else "metal",
        )
    count = max(1, math.ceil(length / 6.5))
    for i in range(count + 1):
        t = (i + 0.15) / (count + 0.3)
        part(
            group,
            "Newel",
            (x1 + (x2 - x1) * t, y1 + (y2 - y1) * t + height / 2, z1 + (z2 - z1) * t),
            (0.19, height, 0.19),
            "454E50",
            "metal",
            solid=False,
        )
    # This clear guard follows the slope and prevents walking through the handrail.
    along_x = abs(x2 - x1) > abs(z2 - z1)
    pitch = math.degrees(math.atan2(y1 - y2, z2 - z1)) if not along_x and z2 > z1 else 0
    if not along_x and z2 < z1:
        pitch = math.degrees(math.atan2(y2 - y1, z1 - z2))
    size = (length, 2.42, 0.15) if along_x else (0.15, 2.42, math.hypot(length, y2 - y1))
    part(
        group,
        "GlassGuard",
        ((x1 + x2) / 2, (y1 + y2) / 2 + 1.74, (z1 + z2) / 2),
        size,
        "ACC1BA",
        "glass",
        rot=rotation(0, pitch),
        alpha=0.63,
    )


def flight(parent, x, start, end, bottom, top):
    group = model(parent, "Flight")
    rise, run = top - bottom, abs(end - start)
    pitch = math.copysign(math.degrees(math.atan2(rise, run)), start - end)
    middle = (x, (top + bottom) / 2 - 0.39, (start + end) / 2)
    part(
        group,
        "Soffit",
        middle,
        (11.8, 0.86, math.hypot(rise, run) + 0.30),
        "8B8278",
        "limestone",
        rot=rotation(0, pitch),
    )
    for i in range(16):
        z = start + (end - start) * (i + 0.5) / 16
        surface = bottom + rise * (i + 1) / 16
        part(
            group,
            "OakTread",
            (x, surface - 0.30, z),
            (11.93, 0.60, run / 16 - 0.025),
            "C7A886",
            "wood",
            solid=False,
        )
        if i in (0, 15):
            part(
                group,
                "Nosing",
                (x, surface + 0.026, z + (start - end) / 16 * 0.36),
                (11.1, 0.05, 0.13),
                "6E6356",
                solid=False,
            )
    for side in (-5.98, 5.98):
        balustrade(group, (x + side, bottom, start), (x + side, top, end))


def stairs(shell):
    stair = model(shell, "StairHall")
    height = level(6) - SLAB
    for x in (-79.35, -44.65):
        part(stair, "EnclosureSide", (x, height / 2, -24.1), (0.7, height, 40.2), "E0DFDD", "plaster")
    part(stair, "EnclosureBack", (-62, height / 2, -44.45), (35.4, height, 0.9), "969199", "concrete")
    for n in range(1, 6):
        base = level(n)
        for a, b in ((-79, -78), (-66, -58), (-46, -45)):
            part(
                stair,
                "PortalPier",
                ((a + b) / 2, base + (STOREY - SLAB) / 2, -4),
                (b - a, STOREY - SLAB, 0.52),
                "52505A",
                "metal",
            )
        part(stair, "DoorHeader", (-62, base + 15.4, -4), (34, 9.5, 0.52), "C9C6CA", "plaster")
        if n in (1, 5):
            part(
                stair,
                "EndWall",
                (-52 if n == 1 else -72, base + 5.325, -4),
                (12, 10.65, 0.52),
                "C9C6CA",
                "plaster",
            )
        sign(stair, "Storey", (-62, base + 5, -3.66), 3, 2.6, str(n), color=INK)
        if n < 5:
            mid = base + STOREY / 2
            flight(stair, -72, -4, -30, base, mid)
            slab(stair, "HalfLanding", -79, -45, -44, -30, mid)
            flight(stair, -52, -30, -4, mid, base + STOREY)
            balustrade(stair, (-65.92, mid, -30), (-58.08, mid, -30))
    return stair


def downlight(parent, x, y, z, length, *, lights=False):
    part(parent, "Housing", (x, y, z), (length + 0.35, 0.28, 0.78), "62666C", "metal", solid=False)
    strip = part(parent, "Diffuser", (x, y - 0.17, z), (length, 0.13, 0.6), LIGHT, "neon", solid=False)
    if lights:
        light = item(strip, "SurfaceLight", "Downlight")
        prop(light, "token", "Face", 4)
        prop(light, "float", "Angle", 138)
        prop(light, "float", "Range", 30)
        prop(light, "float", "Brightness", 1.45)
        color_field(light, "Color", LIGHT)


def terraces(parent):
    for side, front in ((-1, 44), (1, 38)):
        x = side * 69
        for tier, (depth, height, width) in enumerate(((16, 3.0, 60), (9, 4.75, 56))):
            z = front + (6.6 if tier == 0 else 3.4)
            part(parent, "Gabion", (x, height / 2, z), (width, height, depth), "888F8B", "slate")
            part(
                parent,
                "PlantedCrown",
                (x, height + 0.36, z),
                (width - 0.5, 0.74, depth - 0.65),
                "688568",
                "grass",
            )
            for i in range(9):
                xx = x - width / 2 + 3.5 + i * (width - 7) / 8
                part(
                    parent,
                    "TrailingIvy",
                    (xx, height - 0.06 - 0.22 * (i % 3), z + depth * 0.5),
                    (3.6 + i % 3, 1.15 + 0.6 * (i % 3), 1.0),
                    (LEAF, SAGE, "6D8364")[i % 3],
                    shape="ball",
                    solid=False,
                )
        # These short stairs climb a planted terrace beside the public entrance.
        for i in range(8):
            h = (i + 1) * 0.55
            part(
                parent,
                "GardenStep",
                (side * 34.7, h / 2, front + 12 - i * 1.3),
                (7.4, h, 1.45),
                PEARL,
                "concrete",
            )


def build_shell(office):
    shell = model(office, "BusinessPark")
    roof = level(6)
    for i, (a, b, front) in enumerate(((-101, -32, 44), (32, 103, 38))):
        wing = model(shell, ("WestWing", "EastWing")[i])
        outer, inner, out = (a, b, -1) if i == 0 else (b, a, 1)
        curtain(wing, "StreetFacade", (a, front), (b, front), (0, 1), 4.8, roof)
        part(wing, "StoneBase", ((a + b) / 2, 2.4, front), (b - a, 4.8, 0.85), "85858A", "slate")
        curtain(wing, "EndFacade", (outer, -62), (outer, front), (out, 0), 0, roof)
        curtain(wing, "EntranceReturn", (inner, 17), (inner, front), (-out, 0), 0, roof)
        part(wing, "RoofPlant", ((a + b) / 2, roof + 2, -36), (18, 4, 12), "67737E", "metal")
        for z in (-40, -38, -36, -34, -32):
            part(wing, "RoofLouvre", ((a + b) / 2, roof + 4.12, z), (16, 0.24, 0.7), STEEL, "metal")
    curtain(shell, "BridgeGlazing", (-32, 17), (32, 17), (0, 1), level(2), roof)
    entrance = model(shell, "Entrance")
    for a, b in ((-32, -7.5), (7.5, 32)):
        curtain(entrance, "LobbyGlass", (a, 17), (b, 17), (0, 1), 0.12, level(2), bays=3)
    for x in (-7.5, 7.5):
        part(entrance, "DoorJamb", (x, 5.62, 17), (0.44, 11, 1.3), STEEL, "metal")
        part(entrance, "OpenGlassLeaf", (x, 4.8, 18.8), (0.21, 9.36, 3.64), "B5C9D0", "glass", alpha=0.58)
    part(
        entrance,
        "Transom",
        (0, (11.12 + level(2)) / 2, 17),
        (15, level(2) - 11.12, 0.40),
        "859BAA",
        "glass",
        alpha=0.45,
    )
    part(entrance, "Canopy", (0, 11.65, 21.5), (34, 1.1, 11), INK, "metal")
    fascia = part(entrance, "Fascia", (0, 12.05, 27.22), (34, 2.1, 0.44), INK, "metal")
    lettering(face(fascia, 34, 2.1), "Title", "Инженерный центр", (0.07, 0.12, 0.86, 0.76), center=True)
    downlight(entrance, 0, 11.02, 23, 17, lights=True)
    part(shell, "RearWall", (1, roof / 2, -62), (204, roof, 0.80), "D8D7D9", "plaster")
    for n in range(1, 7):
        top = level(n)
        decks = model(shell, "Roof" if n == 6 else f"Level{n}Deck")
        west = (
            [(-101, -32, -62, 44)]
            if n in (1, 6)
            else [(-101, -79, -62, 44), (-45, -32, -62, 44), (-79, -45, -62, -44), (-79, -45, -4, 44)]
        )
        middle = (
            [(-32, 32, -62, 17)]
            if n == 6
            else [
                (-32, -27, -62, 17),
                (27, 32, -62, 17),
                (-27, 27, -62, -55),
                (-27, 27, -39, -15),
                (-27, 27, 1, 17),
            ]
        )
        for a, b, c, d in west + middle + [(32, 103, -62, 38)]:
            gallery = n < 6 and (a, b, c, d) == (-27, 27, -39, -15)
            deck = slab(
                decks,
                "Slab",
                a,
                b,
                c,
                d,
                top - 0.18 if gallery else top,
                SLAB - 0.18 if gallery else SLAB,
            )
            if gallery:
                for col in range(9):
                    for row in range(4):
                        part(
                            decks,
                            "StoneTile",
                            (-24 + 6 * col, top - 0.09, -36 + 6 * row),
                            (5.966, 0.18, 5.966),
                            ("A09DA4", "A6A2A8", "A5A1A7")[(col + 2 * row) % 3],
                            "smooth",
                        )
            if n in (4, 5) and (a >= 32 or b <= -32):
                deck.find("Properties/token[@name='Material']").text = "2305"
                deck.find("Properties/Color3uint8").text = str(0xFFADAAB0)
    stairs(shell)
    terraces(model(shell, "PlantedPlinth"))
    return shell
