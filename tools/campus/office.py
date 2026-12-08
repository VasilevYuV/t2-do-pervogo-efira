"""Public reception and two fitted-out work floors around the central lift gallery."""

from access import reception, turnstiles
from architecture import build_shell
from elevator import build_elevator
from furniture import (
    CLOUD,
    FRAME,
    OAK,
    STEEL,
    chair,
    cup,
    map_print,
    monitor,
    plant,
    refreshments,
    shelves,
    table,
)
from layout import LEVELS, SLAB, STOREY, level
from model import INK, PAPER, PINK, beam, disc, face, graphic, lettering, model, part, place_model
from people import employee
from rooms import ceiling, lockers, lounge, meeting, partition


def island(floor, x, y, z, workers, *, places=3, variant=0):
    """A double-sided desk with a common cable tray and an equipped station at each chair."""
    room = model(floor, "DeskIsland")
    width = places * 7.2
    top = 3.10
    for side in (-1, 1):
        part(room, "Desktop", (0, top - 0.15, side * 2.05), (width, 0.30, 3.85), CLOUD)
    for dx in (-width / 2 + 0.7, width / 2 - 0.7):
        for dz in (-3.32, 3.32):
            part(room, "SteelLeg", (dx, 1.4, dz), (0.31, 2.8, 0.33), FRAME, "metal")
        part(room, "Underframe", (dx, 2.63, 0), (0.32, 0.34, 7.05), FRAME, "metal")
    part(room, "CableTray", (0, 2.55, 0), (width - 1.1, 0.29, 1.2), FRAME, "metal")
    for dx in (-width * 0.31, width * 0.31):
        part(room, "ScreenUpright", (dx, 3.64, 0), (0.18, 2.18, 0.20), STEEL, "metal")
    part(room, "AcousticDivider", (0, 4.46, 0), (width - 0.7, 1.55, 0.23), "77717E", "fabric")
    for row, side in enumerate((1, -1)):
        for i in range(places):
            dx = (i - (places - 1) / 2) * 7.2
            station = model(room, "Station")
            monitor(station, 0, top, 1.27, i + row + variant)
            part(
                station,
                "PowerDock",
                (-2.55, top + 0.13, 0.79),
                (1.23, 0.26, 0.63),
                FRAME,
                "metal",
                solid=False,
            )
            beam(station, "DisplayCable", (0, top + 0.50, 1.19), (-0.71, top + 0.05, 0.25), 0.067, FRAME)
            if (i + row + variant) % 2:
                cup(station, -2.3, top, 2.7)
            else:
                part(
                    station,
                    "Notebook",
                    (-2.38, top + 0.07, 2.65),
                    (1.07, 0.14, 1.38),
                    "9E748C",
                    "fabric",
                    solid=False,
                )
            place_model(station, (dx, 0, 0), yaw=0 if side == 1 else 180)
            chair(room, dx, 0, side * 5.0, 180 if side == 1 else 0)
            occupant = workers.get(row * places + i)
            if occupant:
                key, name, look, *line = occupant
                employee(
                    room,
                    key,
                    name,
                    dx,
                    0,
                    side * 5.0,
                    180 if side == 1 else 0,
                    look,
                    True,
                    line[0] if line else None,
                )
    return place_model(room, (x, y, z))


def cabinet_planter(parent, x, y, z):
    g = model(parent, "PlanterCabinet")
    part(g, "Plinth", (x, y + 0.17, z), (10.5, 0.34, 2.5), FRAME, "metal")
    part(g, "Cabinet", (x, y + 1.98, z), (11, 3.28, 2.82), CLOUD, "plaster")
    for i in range(3):
        xx = x + (i - 1) * 3.61
        part(g, "Drawer", (xx, y + 1.93, z + 1.48), (3.48, 2.86, 0.14), "CAC8CE", "metal", solid=False)
        part(g, "Pull", (xx + 0.94, y + 2.79, z + 1.59), (0.67, 0.09, 0.12), FRAME, "metal", solid=False)
    part(g, "Planter", (x, y + 3.89, z), (10.98, 0.54, 2.79), FRAME, "metal")
    for dx in (-3.5, 0, 3.5):
        plant(g, x + dx, y + 4.16, z, 0.60)


def wall_print(parent, x, y, z, width, height, title, subtitle):
    sheet = part(parent, "WallDisplay", (x, y, z), (width, height, 0.22), INK, "metal", solid=False)
    ui = face(sheet, width, height)
    graphic(ui, "Signal", (0.05, 0.13, 0.028, 0.12), PINK)
    lettering(ui, "Subtitle", subtitle, (0.10, 0.12, 0.83, 0.14), "F4BDD5")
    lettering(ui, "Title", title, (0.05, 0.34, 0.90, 0.36), PAPER)
    for i, h in enumerate((0.08, 0.12, 0.05, 0.15, 0.10, 0.18, 0.13)):
        graphic(ui, "Reading", (0.06 + i * 0.12, 0.92 - h, 0.083, h), "A86588" if i < 6 else PINK)


def sealed_floor(floor, y):
    # Fill from structural floor to ceiling, including behind exterior windows.
    # Only the gallery, the west connecting corridor and the stair landing remain open.
    for a, b, c, d in (
        (32, 102.8, -61.6, 37.8),
        (-100.8, -79.71, -61.6, 43.8),
        (-79.71, -44.29, -61.6, -44.91),
        (-79.71, -44.29, 9, 43.8),
        (-44.29, -32, 9, 43.8),
        (-44.29, -32, -61.6, -37.7),
        (-32, -27.32, -61.6, -37.7),
        (-27.32, 27.32, -61.6, -55.32),
        (-32, 27.32, 9, 16.82),
        (27.32, 32, -61.6, 16.82),
        (-27, 27, 1.32, 9),
    ):
        part(
            floor,
            "ClosedSuite",
            ((a + b) / 2, y + (STOREY - SLAB) / 2, (c + d) / 2),
            (b - a, STOREY - SLAB, d - c),
            "BCB9BF",
            "plaster",
        )
    door = part(floor, "StaffDoor", (27.24, y + 4.65, -27), (0.16, 9.3, 6.5), "67636D", "metal")
    ui = face(door, 6.5, 9.3, side=3)
    lettering(ui, "Floor", f"{round(y / STOREY) + 1:02}", (0.12, 0.17, 0.76, 0.29), PAPER, center=True)
    lettering(ui, "Private", "Служебный вход", (0.08, 0.54, 0.84, 0.13), PAPER, center=True)
    part(floor, "DoorPull", (27.02, y + 3.7, -25.06), (0.28, 1.38, 0.17), FRAME, "metal")


def lift_gallery(floor, n, y):
    ceiling_y = y + STOREY - SLAB
    for xx in (-18, 0, 18):
        ceiling(floor, xx, y + 16.2, -27, 12.2, ceiling_y, panels=False)
    # Single floor directory on the pier at the east exit, mounted to the shaft side.
    if n not in (2, 3):
        marker = part(floor, "Directory", (27.41, y + 6.45, -9), (0.20, 5, 6.8), INK, solid=False)
        ui = face(marker, 6.8, 5, side=0)
        lettering(ui, "Storey", f"{n:02}", (0.08, 0.04, 0.82, 0.59), PAPER)
        lettering(ui, "Title", LEVELS[n - 1], (0.08, 0.69, 0.85, 0.18), "F4BED8")
    if n not in (2, 3):
        for xx, zz, length in (
            (-64, 25, 19),
            (59, -42, 18),
            (85, -19, 16),
            (58, 13, 18),
            (87, 17, 15),
            (-86, -15, 9),
            (-35, -28, 8),
            (4, 8.5, 16),
        ):
            ceiling(floor, xx, y + 16.7, zz, length, ceiling_y, panels=xx in (59, 58, 85, -64))
    else:
        ceiling(floor, -37, y + 16.4, -14, 8, ceiling_y, panels=False)


def lobby(floor, y):
    reception(floor, y)
    part(floor, "EntryMat", (0, y + 0.045, 14.6), (13.7, 0.09, 4.15), "57515D", "carpet", solid=False)
    turnstiles(floor, y)
    way = part(floor, "GateGuide", (13.7, y + 6.8, 1.41), (14.7, 2.55, 0.20), INK, "metal", solid=False)
    ui = face(way, 14.7, 2.55)
    lettering(ui, "Route", "Лифты", (0.07, 0.19, 0.64, 0.62), PAPER)
    graphic(ui, "ArrowStem", (0.76, 0.47, 0.13, 0.10), PINK)
    for row, angle in ((0.37, 34), (0.57, -34)):
        graphic(ui, "Chevron", (0.84, row, 0.08, 0.10), PINK, angle=angle)
    lounge(floor, -65, y, 25, color="625B69")
    plant(floor, -80, y, 21, 1.5)
    plant(floor, -46, y, 34, 1.15)
    wall_print(floor, -66, y + 8, 6.40, 18, 5.6, "До первого эфира", "ИНЖЕНЕРНАЯ СМЕНА")
    lounge(floor, 73, y, 23, color="796979")
    refreshments(floor, 82, y, 4.35, width=15)
    plant(floor, 93, y, 29, 1.48)
    partition(floor, 44, y, -60.8, 61.9, 24, yaw=-90, caption="Бюро пропусков")
    island(floor, 72, y, -32, {0: ("PassDesk", "Лена", 2), 4: ("AccessLead", "Олег", 3)})
    lockers(floor, 72, y, -56, 7)
    cabinet_planter(floor, 72, y, -18)
    wall_print(floor, 71, y + 8, -61.48, 17, 5, "Добро пожаловать", "БЮРО ПРОПУСКОВ")
    employee(
        floor,
        "Coordinator",
        "Максим",
        59,
        y,
        -22,
        118,
        4,
        line="Для выезда на фестиваль команда собирается у автобуса.",
    )
    lockers(floor, -88, y, -55, 5)
    plant(floor, -36, y, -50, 1.22)


def instrument(parent, x, y, z):
    case = part(
        parent, "TestInstrument", (x, y + 0.69, z), (2.45, 1.38, 1.66), "79888A", "metal", solid=False
    )
    ui = face(case, 2.45, 1.38)
    graphic(ui, "Scope", (0.07, 0.13, 0.62, 0.64), "28424A")
    for i in range(5):
        graphic(
            ui,
            "Trace",
            (0.10 + i * 0.103, 0.49 - (i % 3) * 0.078, 0.10, 0.046),
            "A3E0CD",
            angle=(-11, 15)[i % 2],
            layer=2,
        )
    for i in range(2):
        graphic(ui, "Control", (0.78, 0.23 + i * 0.32, 0.12, 0.15), "D3C9A8")


def festival_model(parent, x, y, z):
    bench = model(parent, "FestivalModel")
    top = table(bench, x, y, z, 16, 9, 3.05)
    part(bench, "SitePlan", (x, top + 0.15, z), (14.8, 0.3, 7.9), "C7D0AF")
    surface = top + 0.30
    part(bench, "Footpath", (x, surface + 0.055, z + 1.3), (13, 0.11, 1.0), "D5C3A2", solid=False)
    for dx in (-5.7, -3.9):
        part(bench, "GatePost", (x + dx, surface + 0.74, z + 1.3), (0.23, 1.48, 0.36), FRAME, solid=False)
    part(bench, "EntryArch", (x - 4.8, surface + 1.57, z + 1.3), (2.18, 0.21, 0.45), PINK, solid=False)
    part(bench, "StageDeck", (x + 3.7, surface + 0.27, z - 1.55), (4.6, 0.54, 2.8), FRAME)
    part(bench, "VideoWall", (x + 3.7, surface + 1.37, z - 2.7), (4.1, 1.68, 0.24), "364F59")
    for dx in (-1.4, -0.6, 0.2):
        part(
            bench,
            "FieldTent",
            (x + dx * 2.3, surface + 0.58, z - 1.8),
            (1.47, 1.16, 1.3),
            CLOUD,
            "fabric",
        )
    for dx in (-2.6, 3.7):
        disc(bench, "MeasurePoint", (x + dx, surface + 0.16, z + 1.35), 0.66, 0.12, PINK)
    return bench


def call_booth(parent, x, y, z):
    booth = model(parent, "PhoneBooth")
    shell = "ECE9EC"
    part(booth, "Plinth", (0, 0.13, 0), (7.2, 0.26, 7.4), FRAME, "metal")
    for side in (-1, 1):
        part(booth, "LinedSide", (side * 3.38, 5.48, 0), (0.44, 10.44, 7.35), shell, "plaster")
        part(
            booth,
            "FeltLiner",
            (side * 3.13, 5.44, 0),
            (0.08, 10.24, 6.98),
            "6B606F",
            "fabric",
            solid=False,
        )
    part(booth, "Back", (0, 5.48, -3.50), (6.32, 10.44, 0.35), "887B88", "fabric")
    part(booth, "Cap", (0, 10.91, 0), (7.25, 0.42, 7.48), shell, "metal")
    part(booth, "Downlight", (0, 10.65, 0), (3, 0.11, 0.41), "FFE8D9", "neon", solid=False)
    part(booth, "Threshold", (0, 0.10, 3.78), (7.2, 0.20, 0.19), FRAME, "metal")
    part(booth, "FixedLite", (-2.25, 5.35, 3.56), (1.8, 10.18, 0.18), "9BB3C2", "glass", alpha=0.55)
    # Open leaf hangs against the side wall, leaving a five-stud entry at the front.
    part(booth, "Door", (2.86, 5.35, 1.05), (0.2, 10.18, 4.96), "A8BFCA", "glass", alpha=0.61)
    for yy in (1.8, 8.65):
        part(booth, "Hinge", (3.0, yy, 3.40), (0.37, 0.48, 0.26), STEEL, "metal", solid=False)
    part(booth, "Desk", (0, 3.25, -2.42), (6.27, 0.23, 1.86), OAK, "wood")
    for xx in (-2, 2):
        part(booth, "Bracket", (xx, 3.00, -2.77), (0.22, 0.27, 1.17), FRAME, "metal")
    chair(booth, 0, 0.26, -0.14, 180)
    place_model(booth, (x, y, z))


def copier(parent, x, y, z):
    g = model(parent, "PrintStation")
    part(g, "Foot", (0, 0.19, 0), (3.9, 0.38, 3.2), FRAME, "metal")
    part(g, "PaperDrawers", (0, 1.70, 0), (4.26, 2.64, 3.50), CLOUD)
    for i in range(2):
        part(g, "DrawerPull", (0, 0.95 + i * 1.07, 1.80), (2.4, 0.13, 0.11), FRAME, "metal", solid=False)
    part(g, "ScannerColumn", (-1.76, 3.5, 0), (0.75, 0.96, 3.5), CLOUD)
    part(g, "ScanBed", (0, 4.13, 0), (4.32, 0.30, 3.56), FRAME, "metal")
    part(g, "Feeder", (0.36, 4.46, -0.41), (2.78, 0.36, 1.78), CLOUD)
    lcd = part(g, "Control", (1.65, 4.33, 1.33), (0.86, 0.13, 0.61), INK, "metal", solid=False)
    graphic(face(lcd, 0.86, 0.61, side=1), "Ready", (0.12, 0.25, 0.60, 0.32), "D8B2CD")
    return place_model(g, (x, y, z))


def work_floor(floor, y, n):
    is_lab = n == 5
    partition(floor, -100.7, y, 11, 68.4, 39, caption="Брифинг" if is_lab else "Переговорная")
    partition(floor, 43, y, -61.6, 53, 33, yaw=-90, caption="Лаборатория" if is_lab else "Планирование")
    partition(floor, 43, y, -8.6, 46.3, 23, yaw=-90, caption="Диспетчерская" if is_lab else "Проектная")
    partition(floor, 43.35, y, -8.6, 59.3, 32, caption=None)
    part(
        floor,
        "MeetingReturn",
        (-32.14, y + (STOREY - SLAB) / 2, 14),
        (0.35, STOREY - SLAB, 6),
        CLOUD,
        "plaster",
    )
    meeting(floor, -69, y, 28, chairs=4)
    plant(floor, -95, y, 34, 1.28)
    shelves(floor, -89, y, 13, 11)
    lounge(floor, -16, y, 10, color="71687A")
    refreshments(floor, -89, y, -55, width=14)
    lockers(floor, -51, y, -57, 5)
    if is_lab:
        island(
            floor,
            64,
            y,
            9,
            {
                0: ("Yura", "Юра", 1, "Сверь показания у входа и сцены. Потом сравним их вместе."),
                4: ("RadioOperator", "Софья", 2),
            },
            variant=2,
        )
        island(floor, 87, y, 22, {1: ("Dispatcher", "Вера", 5), 5: ("FieldLead", "Антон", 3)}, variant=1)
        island(
            floor, 63, y, -42, {1: ("LabEngineer", "Фарид", 3), 3: ("RadioAnalyst", "Нина", 0)}, places=2
        )
        festival_model(floor, 82, y, -27)
        s = table(floor, 89, y, -48, 12, 4)
        instrument(floor, 88, s, -48)
        map_print(floor, 76, y + 7.3, -61.51, 17, 7)
        wall_print(floor, 52, y + 9, -61.48, 15, 6, "Радиосеть", "ЦЕНТР МОНИТОРИНГА")
    else:
        island(
            floor, 61, y, -44, {0: ("Planner", "Аня", 2), 4: ("TransportLead", "Михаил", 1)}, variant=1
        )
        island(floor, 85, y, -22, {1: ("RFPlanner", "Лев", 4), 5: ("SurveyLead", "Ирина", 0)}, variant=0)
        island(floor, 62, y, 10, {2: ("Designer", "Полина", 5), 3: ("Estimator", "Роман", 3)}, variant=2)
        island(floor, 87, y, 24, {0: ("PlannerEast", "Мария", 2), 4: ("Surveyor", "Тимур", 1)}, variant=1)
        map_print(floor, 73, y + 8, -61.51, 20, 8)
        employee(floor, "ProjectLead", "Майя", -66.95, y, 24.52, 0, 5, True)
    for xx, zz in ((59, -21), (88, 4)):
        cabinet_planter(floor, xx, y, zz)
    plant(floor, 97, y, 31, 1.27)
    plant(floor, -36, y, -53, 1.25)
    lounge(floor, -90, y, -24, color="665C68")
    call_booth(floor, -91, y, -5)
    copier(floor, 49, y, 1)
    copier(floor, 92, y, -55)


def build_office(level_model):
    office = model(level_model, "Office")
    build_shell(office)
    build_elevator(office)
    for n, key in enumerate(
        ("Lobby", "ProjectFloor", "LearningFloor", "PlanningFloor", "EngineeringFloor"), 1
    ):
        floor = model(office, key)
        y = level(n)
        lift_gallery(floor, n, y)
        if n == 1:
            lobby(floor, y)
        elif n in (2, 3):
            sealed_floor(floor, y)
        else:
            work_floor(floor, y, n)
    return office
