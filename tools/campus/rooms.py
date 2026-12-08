"""Glazed rooms, lighting, and furniture shared by the five office floors."""

from architecture import downlight
from layout import STOREY, SLAB
from furniture import (
    CLOUD,
    FELT,
    FRAME,
    MOSS,
    STEEL,
    chair,
    cup,
    low_table,
    rug,
    sofa,
    table,
    table_books,
)
from model import beam, model, part, place_model, sign


def partition(parent, x, y, z, length, opening, *, yaw=0, caption=None):
    """Full-height glazed wall, with the title printed on one opaque door jamb."""
    g = model(parent, "Partition")
    gap = 9
    high = STOREY - SLAB
    for a, b in ((0, opening - gap / 2), (opening + gap / 2, length)):
        run = b - a
        bays = max(1, round(run / 8))
        width = run / bays
        part(g, "KickPlate", ((a + b) / 2, 0.65, 0), (run, 1.3, 0.52), "BFBDC0", "metal")
        for i in range(bays):
            xx = a + (i + 0.5) * width
            part(
                g,
                "Pane",
                (xx, (high + 1.3) / 2, 0),
                (width - 0.18, high - 1.3, 0.22),
                "ADC1C8",
                "glass",
                alpha=0.66,
                shadow=False,
            )
            part(
                g, "Manifestation", (xx, 3.92, 0.125), (width - 0.40, 0.095, 0.03), "DCD8DC", solid=False
            )
            part(
                g,
                "Frame",
                (a + i * width + 0.09, (high + 1.3) / 2, 0),
                (0.18, high - 1.3, 0.45),
                FRAME,
                "metal",
            )
    part(g, "TransomRail", (length / 2, 10.78, 0), (length, 0.29, 0.57), FRAME, "metal")
    part(g, "DoorHeader", (opening, (high + 10.8) / 2, 0), (gap, high - 10.8, 0.65), CLOUD, "plaster")
    for xx in (opening - gap / 2, opening + gap / 2):
        part(g, "DoorJamb", (xx, 5.4, 0), (0.35, 10.8, 0.68), FRAME, "metal")
        part(g, "DoorReveal", (xx, (high + 10.8) / 2, 0), (0.35, high - 10.8, 0.73), FRAME, "metal")
    if caption:
        sign(g, "RoomPlaque", (opening, 12.05, 0.413), 8.1, 1.72, caption, color=FRAME, ink=CLOUD)
    return place_model(g, (x, y, z), yaw=yaw)


def ceiling(parent, x, y, z, length, ceiling_y, *, panels=True):
    g = model(parent, "SuspendedLight")
    for dx in (-length * 0.37, length * 0.37):
        beam(g, "Cable", (x + dx, y + 0.14, z), (x + dx, ceiling_y, z), 0.082, STEEL)
    downlight(g, x, y, z, length, lights=True)
    if panels:
        for dz in (-2.1, 2.1):
            part(
                g,
                "CeilingRail",
                (x, ceiling_y - 0.13, z + dz),
                (length + 0.6, 0.26, 0.49),
                FRAME,
                "metal",
                solid=False,
            )
        for i in range(7):
            xx = x + (i - 3) * length / 7
            part(
                g,
                "AcousticFin",
                (xx, ceiling_y - 1.22, z),
                (0.22, 1.95, 6.0),
                "605865",
                "fabric",
                solid=False,
            )
    return g


def lounge(parent, x, y, z, *, color=MOSS):
    rug(parent, x, y, z, 17, 13, "ACA7AC")
    sofa(parent, x - 4.6, y + 0.117, z, 90, color, width=6.9)
    sofa(parent, x + 4.6, y + 0.117, z, -90, color, width=6.9)
    low_table(parent, x, y + 0.117, z, 3.5)


def meeting(parent, x, y, z, *, chairs=3, tones=FELT):
    length = chairs * 4.1 + 1.6
    desk_y = table(parent, x, y, z, length, 4.8)
    for i in range(chairs):
        xx = x + (i - (chairs - 1) / 2) * 4.1
        chair(parent, xx, y, z + 3.48, 180, tones)
        chair(parent, xx, y, z - 3.48, 0, tones)
    table_books(parent, x - length * 0.25, desk_y, z - 0.24)
    cup(parent, x + length * 0.21, desk_y, z + 0.67)
    part(parent, "TableOutlet", (x, desk_y + 0.036, z), (1.37, 0.07, 0.41), FRAME, solid=False)


def lockers(parent, x, y, z, count):
    for i in range(count):
        xx = x + i * 2.35
        part(parent, "Locker", (xx, y + 3.1, z), (2.31, 6.2, 2.12), "86818C", "metal")
        part(
            parent, "Door", (xx, y + 3.13, z + 1.105), (2.15, 5.85, 0.10), "C4C1C8", "metal", solid=False
        )
        part(
            parent,
            "RecessedPull",
            (xx + 0.71, y + 3.14, z + 1.18),
            (0.15, 0.66, 0.10),
            FRAME,
            solid=False,
        )
        for j in range(2):
            part(
                parent,
                "AirSlot",
                (xx, y + 5.32 + j * 0.18, z + 1.19),
                (1.08, 0.06, 0.04),
                FRAME,
                solid=False,
            )
