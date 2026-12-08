"""Two facing rows of passenger lifts. Each landing opens into its own enclosed shaft."""

from layout import CARS, LEVELS, STOREY, level
from model import (
    INK,
    LIGHT,
    PAPER,
    control,
    face,
    graphic,
    item,
    lettering,
    model,
    part,
    place_model,
    prop,
)

STONE, METAL, LINER = "BCB9BC", "A5A6AD", "44434C"
OPENING = 8.4


def label(panel, w, h, name, text, color=PAPER):
    lettering(face(panel, w, h), name, text, (0.07, 0.08, 0.86, 0.84), color, center=True)


def indicator(parent, x, y, z):
    display = part(parent, "Indicator", (x, y, z), (3.3, 0.98, 0.18), INK, solid=False)
    label(display, 3.3, 0.98, "Number", "1")


def doors(parent, y, z, color):
    half = OPENING / 2
    for side, name in ((-1, "Left"), (1, "Right")):
        part(parent, name, (side * half / 2, y + 4.8, z), (half - 0.028, 9.52, 0.27), color, "metal")


def build_unit(system, name, x, z, yaw):
    unit = model(system, name)
    prop(unit, "token", "ModelStreamingMode", 1)
    landings = model(unit, "Landings")
    for n in range(1, len(LEVELS) + 1):
        y = level(n)
        landing = model(landings, f"Floor{n}")
        for side in (-1, 1):
            part(landing, "StonePier", (side * 6.6, y + 4.82, 7.82), (4.8, 9.64, 0.72), STONE, "smooth")
            part(landing, "Reveal", (side * 4.24, y + 4.8, 8.22), (0.15, 9.6, 0.12), LINER, "metal")
        part(
            landing,
            "StoneHeader",
            (0, y + (STOREY + 9.64) / 2, 7.82),
            (18, STOREY - 9.64, 0.72),
            STONE,
            "smooth",
        )
        part(landing, "DoorTrack", (0, y - 0.095, 7.575), (8.4, 0.19, 0.85), LINER, "metal")
        doors(landing, y, 7.69, METAL)
        for xx in (-8.73, 8.73):
            part(
                landing,
                "PanelJoint",
                (xx, y + STOREY / 2, 8.197),
                (0.047, STOREY - 0.05, 0.035),
                "85818A",
                "metal",
                solid=False,
            )
        part(landing, "WallWash", (5.98, y + 8.28, 8.28), (0.42, 2.04, 0.20), LINER, "metal", solid=False)
        part(landing, "Lens", (5.98, y + 8.28, 8.40), (0.18, 1.85, 0.05), "F6DECA", "neon", solid=False)
        indicator(landing, 0, y + 10.66, 8.26)
        identity = part(landing, "Identity", (-6.5, y + 5.6, 8.26), (1.45, 1.65, 0.16), INK, solid=False)
        label(identity, 1.45, 1.65, "Letter", name)
        button = part(
            landing, "Call", (6.45, y + 4.0, 8.31), (1.64, 2.55, 0.26), INK, "metal", solid=False
        )
        panel = face(button, 1.64, 2.55)
        for row, sgn in ((0.34, 1), (0.68, -1)):
            graphic(panel, "Chevron", (0.23, row, 0.34, 0.075), PAPER, angle=-38 * sgn)
            graphic(panel, "Chevron", (0.47, row, 0.34, 0.075), PAPER, angle=38 * sgn)
        control(button, "Вызвать", "Лифт " + name, 9)
    car = model(unit, "Cabin")
    y = level(1)
    part(car, "Deck", (0, y - 0.25, 0), (15.4, 0.50, 14.3), "88858B", "limestone")
    for side in (-1, 1):
        part(car, "Side", (side * 7.58, y + 5.65, -0.10), (0.24, 11.3, 14.02), "BEC0C4", "metal")
        for zz in (-4.48, 4.48):
            part(car, "RailBracket", (side * 7.28, y + 2.96, zz), (0.39, 0.19, 0.20), LINER, "metal")
        part(car, "Handrail", (side * 7.04, y + 2.96, 0), (0.18, 0.22, 9.5), LINER, "metal")
        part(car, "DoorPocket", (side * 5.83, y + 4.8, 6.90), (3.26, 9.60, 0.34), LINER, "metal")
    part(car, "Transom", (0, y + 10.45, 6.90), (15.2, 1.70, 0.34), LINER, "metal")
    part(car, "Rear", (0, y + 5.65, -7.06), (15.0, 11.30, 0.24), "95867C", "wood")
    part(car, "Ceiling", (0, y + 11.50, 0), (15.4, 0.4, 14.3), "EAE9EB")
    for xx in (-5, 5):
        lens = part(
            car, "CeilingLight", (xx, y + 11.24, 0), (0.45, 0.13, 10.8), LIGHT, "neon", solid=False
        )
        light = item(lens, "SurfaceLight", "Light")
        prop(light, "token", "Face", 4)
        prop(light, "float", "Brightness", 0.95)
        prop(light, "float", "Range", 17)
    doors(car, y, 6.65, "BCBDC4")
    indicator(car, 0, y + 7.9, -6.85)
    console = part(car, "Console", (4.6, y + 4.35, -6.78), (2.45, 3.9, 0.32), INK, "metal", solid=False)
    control(console, "Выбрать этаж", "Кабина " + name, 8)
    for n in range(1, 6):
        row, col = divmod(n - 1, 2)
        button = part(
            car,
            f"Button{n}",
            (4.12 + col * 0.96, y + 3.25 + row * 0.97, -6.53),
            (0.8, 0.78, 0.18),
            PAPER,
            "metal",
            solid=False,
        )
        label(button, 0.8, 0.78, "Number", str(n), INK)
        button.find("Properties/bool[@name='CanQuery']").text = "true"
        prop(item(button, "ClickDetector", "Choose"), "float", "MaxActivationDistance", 13)
    return place_model(unit, (x, 0, z), yaw=yaw)


def build_elevator(office):
    system = model(office, "Lifts")
    enclosure = model(office, "LiftWalls")
    height = level(6)
    for rear, center, front in ((-55, -47, -39), (1, -7, -15)):
        part(enclosure, "ShaftBack", (0, height / 2, rear), (54, height, 0.62), "54515A", "plaster")
        for x in (-27, -9, 9, 27):
            part(
                enclosure, "ShaftSide", (x, height / 2, center), (0.62, height, 15.4), "54515A", "plaster"
            )
    for spec in CARS:
        build_unit(system, *spec)
    return system
