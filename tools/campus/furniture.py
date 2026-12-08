"""Human-scale office furniture. Local +Z is the visitor-facing side."""

import math

from model import (
    PINK,
    beam,
    board,
    disc,
    face,
    graphic,
    model,
    oval,
    part,
    place_model,
    rotation,
)

OAK, WALNUT, CLOUD = "C6AB92", "8B7465", "EEECED"
FRAME, STEEL, FELT = "34313B", "A6A4AB", "57535E"
MOSS, CLAY, BLUE = "615768", "97546F", "575668"


def rug(parent, x, y, z, w, d, color):
    return part(parent, "Carpet", (x, y + 0.058, z), (w, 0.116, d), color, "carpet", solid=False)


def chair(parent, x, y, z, yaw=0, fabric=FELT):
    group = model(parent, "TaskChair")
    disc(group, "Base", (0, 0.25, 0), 0.69, 0.34, FRAME, material="metal")
    for a in range(0, 360, 72):
        xx = 0.82 * math.sin(math.radians(a))
        zz = 0.82 * math.cos(math.radians(a))
        beam(group, "CasterLeg", (0, 0.31, 0), (xx, 0.23, zz), 0.13, FRAME)
        part(group, "Caster", (xx, 0.15, zz), (0.28, 0.30, 0.30), FRAME, solid=False)
    part(group, "GasLift", (0, 0.93, 0), (0.29, 1.22, 0.29), STEEL, "metal", solid=False)
    part(group, "Seat", (0, 1.62, 0), (1.94, 0.32, 1.78), fabric, "leather")
    part(group, "Backrest", (0, 2.66, -0.85), (1.88, 1.87, 0.27), fabric, "leather", rot=rotation(0, -7))
    for side in (-1, 1):
        part(group, "ElbowSupport", (side * 0.96, 1.98, -0.12), (0.11, 0.79, 0.19), FRAME, solid=False)
        part(group, "ArmPad", (side * 0.96, 2.35, 0), (0.20, 0.17, 0.9), FRAME, solid=False)
    return place_model(group, (x, y, z), yaw=yaw)


def sofa(parent, x, y, z, yaw=0, color=MOSS, width=8):
    group = model(parent, "LoungeSofa")
    for dx in (-width / 2 + 0.48, width / 2 - 0.48):
        for dz in (-1.08, 1.08):
            part(group, "Foot", (dx, 0.29, dz), (0.29, 0.58, 0.29), WALNUT, "wood", solid=False)
    part(group, "Base", (0, 0.81, 0), (width, 0.64, 2.97), color, "smooth")
    n = max(1, round(width / 3))
    for i in range(n):
        dx = (i - (n - 1) / 2) * (width - 0.78) / n
        part(
            group,
            "SeatCushion",
            (dx, 1.34, 0.13),
            ((width - 0.83) / n - 0.055, 0.48, 2.39),
            color,
            "smooth",
        )
        part(
            group,
            "UpholsteredBack",
            (dx, 2.12, -1.08),
            ((width - 0.83) / n - 0.055, 2.04, 0.60),
            color,
            rot=rotation(0, -7),
        )
    for dx in (-width / 2 + 0.20, width / 2 - 0.20):
        part(group, "Arm", (dx, 1.51, 0), (0.4, 1.32, 2.91), color)
    return place_model(group, (x, y, z), yaw=yaw)


def plant(parent, x, y, z, scale=1):
    g = model(parent, "IndoorPlant")
    disc(g, "Pot", (0, 0.675, 0), 1.76, 1.35, "B8A58D", material="limestone", solid=True)
    disc(g, "Soil", (0, 1.38, 0), 1.60, 0.06, "66584B")
    for i in range(7):
        angle = math.radians(i * 137)
        dx, dz = math.cos(angle), math.sin(angle)
        top = 2.95 + (i % 3) * 0.76
        beam(g, "Stem", (0, 1.38, 0), (dx * 0.48, top, dz * 0.48), 0.073, "685E47", "wood")
        oval(
            g,
            "Leaf",
            (dx * 0.67, top - 0.08, dz * 0.67),
            (0.74, 1.63, 0.21),
            ("819B75", "8DAA74", "5D8064")[i % 3],
            rot=rotation(90 - i * 137, 0, 25 + (i % 3) * 9),
        )
    return place_model(g, (x, y, z), scale)


def table(parent, x, y, z, w=9, d=4, top=2.9):
    part(parent, "Worktop", (x, y + top - 0.15, z), (w, 0.30, d), OAK, "wood")
    for dx in (-w / 2 + 0.62, w / 2 - 0.62):
        for dz in (-d / 2 + 0.51, d / 2 - 0.51):
            part(
                parent,
                "Leg",
                (x + dx, y + (top - 0.30) / 2, z + dz),
                (0.23, top - 0.30, 0.23),
                FRAME,
                "metal",
            )
    return y + top


def cup(parent, x, y, z, color="E1D7CA"):
    disc(parent, "Cup", (x, y + 0.24, z), 0.44, 0.48, color)
    disc(parent, "Coffee", (x, y + 0.482, z), 0.33, 0.035, "584237")


def table_books(parent, x, y, z):
    for i, color in enumerate(("71828A", "BD8875", "DFD6C1")):
        part(
            parent,
            "Book",
            (x + i * 0.055, y + 0.11 + i * 0.23, z),
            (1.46, 0.21, 1.02),
            color,
            rot=rotation(6 - i * 5),
            solid=False,
        )


def monitor(parent, x, y, z, variant=0):
    part(parent, "MonitorFoot", (x, y + 0.08, z), (1.14, 0.16, 0.81), FRAME, "metal", solid=False)
    part(parent, "MonitorStem", (x, y + 0.60, z), (0.17, 1.06, 0.21), STEEL, "metal", solid=False)
    shell = part(parent, "Monitor", (x, y + 1.69, z), (3.12, 1.82, 0.17), FRAME, solid=False)
    ui = face(shell, 3.12, 1.82)
    graphic(ui, "Display", (0.035, 0.06, 0.93, 0.86), "292733")
    graphic(ui, "Toolbar", (0.09, 0.17, 0.35, 0.068), "CBA1B9")
    if variant % 3 == 0:
        for i, h in enumerate((0.21, 0.39, 0.28, 0.42, 0.33)):
            graphic(
                ui, "Reading", (0.13 + i * 0.155, 0.79 - h, 0.102, h), "AFA1B7" if i < 4 else "DBA0AE"
            )
    elif variant % 3 == 1:
        for i in range(6):
            graphic(ui, "MapTile", (0.09 + i % 3 * 0.185, 0.34 + i // 3 * 0.25, 0.15, 0.19), "777181")
        graphic(ui, "Road", (0.34, 0.22, 0.022, 0.65), "D3C3A0", angle=-24, layer=2)
        for i in range(3):
            graphic(ui, "Site", (0.73, 0.32 + i * 0.17, 0.11, 0.055), "DAA9B4")
    else:
        for i in range(3):
            graphic(
                ui, "Status", (0.11, 0.36 + i * 0.16, 0.055, 0.075), ("98C6B7", "DAA9B4", "98C6B7")[i]
            )
            graphic(ui, "Ticket", (0.22, 0.377 + i * 0.16, 0.56 - i * 0.081, 0.033), "B7CBC7")
    part(parent, "Keyboard", (x, y + 0.075, z + 1.12), (2.06, 0.15, 0.64), "536163", solid=False)
    part(
        parent,
        "Mouse",
        (x + 1.47, y + 0.10, z + 1.12),
        (0.38, 0.20, 0.54),
        FRAME,
        shape="ball",
        solid=False,
    )


def workplace(parent, x, y, z, yaw=0, *, wide=False, variant=0):
    g = model(parent, "Workstation")
    w = 10.6 if wide else 7.8
    surface = table(g, 0, 0, 0, w, 3.9)
    monitor(g, 0, surface, -0.42, variant)
    if wide:
        monitor(g, -3.55, surface, -0.48, variant + 1)
    cup(g, w / 2 - 0.78, surface, 0.65)
    part(
        g,
        "Notebook",
        (w / 2 - 1.11, surface + 0.065, -0.67),
        (1.18, 0.13, 1.58),
        ("A7786D", "789288")[variant % 2],
        rot=rotation(-9),
        solid=False,
    )
    chair(g, 0, 0, 2.94, 180, (FELT, BLUE)[variant % 2])
    return place_model(g, (x, y, z), yaw=yaw)


def shelves(parent, x, y, z, w=11, yaw=0):
    g = model(parent, "Bookcase")
    part(g, "Backing", (0, 3.65, -0.7), (w, 7.3, 0.32), WALNUT, "wood")
    for dx in (-w / 2 + 0.14, w / 2 - 0.14):
        part(g, "Side", (dx, 3.65, 0), (0.28, 7.3, 1.8), OAK, "wood")
    for j in range(4):
        shelf = 0.36 + j * 2.17
        part(g, "Shelf", (0, shelf, 0), (w - 0.56, 0.24, 1.7), OAK, "wood")
        if j == 3:
            continue
        count = math.floor((w - 1.5) / 0.52)
        for i in range(count):
            if (i + j * 3) % 11 in (3, 4, 5):
                continue
            h = 1.15 + (i * 7 % 5) * 0.13
            part(
                g,
                "Spine",
                (-w / 2 + 0.85 + i * 0.51, shelf + 0.12 + h / 2, 0.12),
                (0.39, h, 1.14),
                ("9B7564", "778681", "BBAA8B", "D7D1C1", "65737E", "8A756E")[(i + j) % 6],
                solid=False,
            )
    return place_model(g, (x, y, z), yaw=yaw)


def refreshments(parent, x, y, z, yaw=0, width=14):
    g = model(parent, "CoffeeBar")
    part(g, "Cabinet", (0, 1.42, 0), (width, 2.84, 3.0), "645F68")
    part(g, "Counter", (0, 2.99, 0), (width + 0.29, 0.30, 3.24), CLOUD, "limestone")
    for i in range(4):
        xx = (i - 1.5) * width / 4
        part(g, "Door", (xx, 1.48, 1.54), (width / 4 - 0.075, 2.48, 0.12), "C5C1C3")
        part(g, "Pull", (xx, 2.37, 1.655), (0.69, 0.08, 0.09), FRAME, "metal", solid=False)
    part(g, "Machine", (-width * 0.23, 4.35, -0.19), (2.2, 2.38, 1.77), FRAME, "metal")
    part(g, "CoffeeSpout", (-width * 0.23, 4.67, 0.84), (0.72, 0.41, 0.42), STEEL, "metal", solid=False)
    part(g, "DripTray", (-width * 0.23, 3.25, 0.96), (1.55, 0.16, 0.72), STEEL, "metal", solid=False)
    cup(g, -width * 0.23, 3.33, 1.02)
    for i in range(3):
        cup(g, width * 0.08 + i * 0.83, 3.14, 0.2)
    part(g, "TeaTin", (width * 0.35, 3.73, -0.45), (0.9, 1.18, 0.9), "B1A68A", "metal")
    return place_model(g, (x, y, z), yaw=yaw)


def low_table(parent, x, y, z, size=4.1):
    disc(parent, "Foot", (x, y + 0.14, z), size * 0.51, 0.26, FRAME, material="metal", solid=True)
    part(parent, "Stem", (x, y + 0.77, z), (0.34, 1.35, 0.34), STEEL, "metal", solid=False)
    disc(parent, "CoffeeTable", (x, y + 1.53, z), size, 0.23, OAK, material="wood", solid=True)
    table_books(parent, x - 0.4, y + 1.645, z)


def map_print(parent, x, y, z, w, h):
    panel = board(parent, "CoveragePlan", (x, y, z), w, h, "DEDCCE")
    for i in range(8):
        for j in range(4):
            graphic(
                panel,
                "Block",
                (0.045 + i * 0.118, 0.075 + j * 0.218, 0.089, 0.155),
                ("B7BEAC", "C6C1AE", "B9C1BF", "CBC7B1")[(i * 3 + j) % 4],
            )
    graphic(panel, "River", (0.49, -0.24, 0.064, 1.49), "8EB0B9", angle=26)
    for i in range(4):
        graphic(panel, "Boulevard", (0.15 + i * 0.19, -0.11, 0.015, 1.31), "F5EDDC", angle=-12)
    for i, (px, py) in enumerate(((0.23, 0.26), (0.40, 0.63), (0.64, 0.34), (0.78, 0.71))):
        graphic(panel, "Site", (px, py, 0.028, 0.055), PINK if i == 3 else "517F76", angle=45, layer=3)
    return panel
