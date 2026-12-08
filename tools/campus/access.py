"""Fixed counters, badge reader pedestals and paired retracting glass gate leaves."""

from brand import mount
from furniture import CLOUD, FRAME, OAK, STEEL, chair, monitor
from layout import SLAB, STOREY
from model import INK, PAPER, PINK, color_field, control, face, graphic, item, lettering, model, part, place_model, prop, rotation
from people import employee, write_frame


def reception(floor, y):
    g = model(floor, "Reception")
    # The identity graphic lives directly on the lining of the lift core.
    wall = part(g, "IdentityWall", (-12, y + 9.1, 1.58), (27, 18.2, 0.54), INK, "plaster")
    mount(wall, (0.35, 0.19, 0.30, 0.32), 0.20)
    fixture = item(wall, "Attachment", "SignLightMount")
    write_frame(fixture, "CFrame", (0, 5.6, 8.2), rotation(pitch=-20))
    light = item(fixture, "SpotLight", "SignWash")
    prop(light, "float", "Angle", 100)
    prop(light, "float", "Range", 22)
    prop(light, "float", "Brightness", 1.55)
    color_field(light, "Color", "FFF7EF")
    ui = face(wall, 27, 18.2)
    graphic(ui, "BrandRule", (0.35, 0.55, 0.30, 0.014), PINK)
    lettering(ui, "Department", "ИНЖЕНЕРНЫЙ ЦЕНТР", (0.13, 0.61, 0.74, 0.085), PAPER, center=True)
    part(g, "CounterBase", (-15, y + 1.68, 8.25), (17, 3.36, 2.7), "E5E1E3", "smooth")
    part(g, "CounterTop", (-15, y + 3.49, 8.25), (17.3, 0.26, 3.08), OAK, "wood")
    for dx in (-8, 8):
        part(g, "DeskSide", (-15 + dx, y + 1.45, 6.36), (0.35, 2.90, 1.18), FRAME, "metal")
    part(g, "Desktop", (-15, y + 2.98, 6.47), (16.35, 0.16, 1.22), OAK, "wood")
    screen = model(g, "DeskTerminal")
    monitor(screen, 0, 3.62, 0)
    place_model(screen, (-18, y, 8.28), yaw=180)
    chair(g, -18, y, 5.10)
    employee(g, "Secretary", "Алина", -18, y, 5.10, 0, 0, seated=True)
    reader = part(g, "Pass", (-12, y + 3.71, 8.85), (2.38, 0.18, 1.05), INK, solid=False)
    ui = face(reader, 2.38, 1.05, side=1)
    lettering(ui, "Badge", "ПРОПУСК", (0.07, 0.12, 0.86, 0.76), PAPER, center=True)
    control(reader, "Получить пропуск", "Алина, ресепшен", 10)
    for xx in (-25.0, 0.95):
        part(g, "PanelEdge", (xx, y + 9.1, 1.87), (0.13, 18.2, 0.06), "A08A97", "metal", solid=False)
    plaque = part(g, "CounterSign", (-15, y + 2.05, 9.68), (8.0, 1.38, 0.16), INK, solid=False)
    lettering(face(plaque, 8, 1.38), "Title", "Ресепшен", (0.06, 0.1, 0.88, 0.8), PAPER, center=True)


def turnstiles(floor, y):
    bank = model(floor, "Turnstiles")
    # At the west end the wall turns into the solid lift core. The stair landing is behind it.
    for a, b, z in ((-101, -27, 6), (27, 29, 2.5), (50, 103, 2.5)):
        part(
            bank,
            "SecurityWall",
            ((a + b) / 2, y + (STOREY - SLAB) / 2, z),
            (b - a, STOREY - SLAB, 0.56),
            CLOUD,
            "plaster",
        )
    part(
        bank,
        "ReturnWall",
        (-27, y + (STOREY - SLAB) / 2, 3.6),
        (0.54, STOREY - SLAB, 5.35),
        CLOUD,
        "plaster",
    )
    part(
        bank,
        "EastReturn",
        (27, y + (STOREY - SLAB) / 2, 1.765),
        (0.54, STOREY - SLAB, 0.91),
        CLOUD,
        "plaster",
    )
    for x in (29, 36, 43, 50):
        part(bank, "Foot", (x, y + 0.12, 2.5), (1.24, 0.24, 5.95), FRAME, "metal")
        part(bank, "Cabinet", (x, y + 2.06, 2.5), (1.03, 3.64, 5.70), STEEL, "metal")
        part(bank, "Lid", (x, y + 3.98, 2.5), (1.12, 0.20, 5.80), FRAME, "metal")
    for i in range(3):
        x = 32.5 + i * 7
        lane = model(bank, f"Lane{i + 1}")
        part(lane, "AccessBarrier", (x, y + 6, 2.5), (5.86, 12, 0.35), FRAME, alpha=1, shadow=False)
        for side, name in ((-1, "Left"), (1, "Right")):
            axis = x + side * 2.93
            part(
                lane,
                name,
                (axis - side * 1.45, y + 2.14, 2.5),
                (2.90, 3.48, 0.27),
                "93B0BC",
                "glass",
                alpha=0.35,
            )
            for height in (0.72, 3.52):
                part(
                    lane,
                    "Clamp",
                    (axis + side * 0.055, y + height, 2.5),
                    (0.36, 0.26, 0.44),
                    FRAME,
                    "metal",
                )
        for outgoing, name, z in ((False, "Reader", 5.35), (True, "Exit", -0.35)):
            xx = x - 3.5
            part(lane, "ReaderStand", (xx, y + 4.53, z), (0.25, 0.90, 0.26), STEEL, "metal")
            reader = part(lane, name, (xx, y + 5.38, z), (1.40, 1.46, 0.25), FRAME, "metal", solid=False)
            ui = face(reader, 1.4, 1.46, side=5 if outgoing else 2)
            graphic(ui, "Status", (0.12, 0.13, 0.76, 0.12), PINK if not outgoing else "ADE1CA")
            lettering(
                ui, "Mode", "Выход" if outgoing else "Вход", (0.07, 0.39, 0.86, 0.36), PAPER, center=True
            )
            control(reader, "Пройти" if outgoing else "Приложить пропуск", "Турникет " + str(i + 1), 7)
