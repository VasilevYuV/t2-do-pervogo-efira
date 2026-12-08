"""Outdoor media festival. The gate, stage and their two survey pedestals are permanent landmarks."""

import math

from street import avenue, bus_stop, tree

from model import (
    AQUA,
    BLUSH,
    INK,
    LIGHT,
    PAPER,
    PEARL,
    PINK,
    ROSE,
    SLATE,
    STEEL,
    STONE,
    WOOD,
    beam,
    bench,
    board,
    disc,
    graphic,
    lettering,
    model,
    part,
    place_model,
    rotation,
    sign,
)


def survey_point(parent, name, x, z, letter, caption):
    group = model(parent, name)
    # Concentric rings are slightly raised decals in geometry. All three allow free walking.
    for i, (diameter, color) in enumerate(((5.8, PAPER), (5.46, ROSE), (4.82, SLATE))):
        disc(group, f"Target{i + 1}", (x, 0.16 + i * 0.035, z), diameter, 0.05, color)
    for offset in (-1, 1):
        part(group, "Crosshair", (x + offset * 2.55, 0.269, z), (0.65, 0.04, 0.16), PAPER, solid=False)
    px = x + 4.3
    part(group, "Foot", (px, 0.55, z), (3.15, 1.08, 2), STEEL, "metal")
    part(group, "Post", (px, 2.48, z), (2.7, 3, 0.95), PAPER)
    panel = board(group, "Marker", (px, 4.6, z + 0.59), 3.55, 3.2, INK)
    lettering(panel, "Letter", letter, (0.06, 0.06, 0.88, 0.62), BLUSH, center=True)
    lettering(panel, "Location", caption, (0.06, 0.72, 0.88, 0.2), PAPER, font=19, center=True)


def entry_gate(group):
    gate = model(group, "FestivalGate")
    for x in (18, 38):
        part(gate, "Shoe", (x, 0.45, 18), (3, 0.85, 3.2), STEEL, "metal")
        part(gate, "Pillar", (x, 6.0, 18), (1.55, 11.8, 2.2), INK, "metal")
        part(gate, "LightStrip", (x - 0.37, 6, 19.15), (0.23, 10.9, 0.12), BLUSH, "neon", solid=False)
    part(gate, "Header", (28, 11.9, 18), (21.65, 3.4, 2.25), PINK, "metal")
    for yaw, dz in ((0, 1.20), (180, -1.20)):
        face = board(gate, "FestivalWordmark", (28, 11.93, 18 + dz), 21.25, 3.07, PINK, yaw)
        lettering(face, "Name", "МЕДИАФЕСТ", (0.04, 0.11, 0.92, 0.77), PAPER, center=True)
    place_model(gate, (-43.4, 0, 15.1), 1.55)



def horizontal_truss(parent, x1, x2, y, z):
    for dy in (0, 1.45):
        for dz in (-0.65, 0.65):
            beam(parent, "Chord", (x1, y + dy, z + dz), (x2, y + dy, z + dz), 0.24, SLATE)
    spans = round((x2 - x1) / 3)
    for i in range(spans):
        a = x1 + (x2 - x1) * i / spans
        b = x1 + (x2 - x1) * (i + 1) / spans
        beam(
            parent,
            "Web",
            (a, y + (i % 2) * 1.45, z + 0.65),
            (b, y + ((i + 1) % 2) * 1.45, z + 0.65),
            0.16,
            STEEL,
        )
        if i % 2 == 0:
            beam(parent, "Spacer", (a, y + 1.45, z - 0.65), (a, y + 1.45, z + 0.65), 0.17, SLATE)


def speaker(parent, x, z):
    sp = model(parent, "SpeakerStack")
    for i in range(2):
        y = 4.2 + i * 3.8
        part(sp, "Cabinet", (x, y, z), (3.2, 3.6, 2.8), INK, "metal")
        for j, (dy, d) in enumerate(((-0.47, 1.65), (0.87, 0.66))):
            disc(sp, f"Surround{j}", (x, y + dy, z + 1.46), d, 0.12, SLATE, upright=True)
            disc(sp, "Cone", (x, y + dy, z + 1.54), d * 0.78, 0.12, STEEL, upright=True)
            disc(sp, "DustCap", (x, y + dy, z + 1.625), d * 0.33, 0.08, INK, upright=True)


def stage(group):
    st = model(group, "BroadcastStage")
    x, z = 42, -34
    part(st, "Deck", (x, 1.2, z), (43, 2.4, 18), INK, "metal")
    part(st, "Floor", (x, 2.49, z), (43.25, 0.19, 18.25), SLATE, "slate")
    part(st, "Apron", (x, 1.78, -24.82), (43.28, 0.3, 0.16), PINK, "neon", solid=False)
    for i in range(4):
        h = (i + 1) * 0.5
        part(st, f"Step{i + 1}", (x, h / 2, -20.83 - i * 1.13), (12.6, h, 1.2), PEARL, "concrete")
    for dx in (-20, 20):
        for dz in (-7.7, 6.4):
            part(st, "TowerFoot", (x + dx, 2.9, z + dz), (2.5, 0.8, 2.5), STEEL, "metal")
            for off in (-0.58, 0.58):
                beam(st, "TowerChord", (x + dx + off, 2.8, z + dz), (x + dx + off, 19.2, z + dz), 0.3, SLATE)
            for k in range(6):
                side = (-1) ** k
                beam(
                    st,
                    "TowerWeb",
                    (x + dx - side * 0.58, 3 + k * 2.55, z + dz),
                    (x + dx + side * 0.58, 5.55 + k * 2.55, z + dz),
                    0.19,
                    SLATE,
                )
    horizontal_truss(st, x - 20, x + 20, 18.75, z + 6.4)
    part(st, "Canopy", (x, 20.55, z - 0.9), (43.8, 0.75, 18.8), INK, "metal", rot=rotation(0, -3))
    part(st, "CanopyLip", (x, 20.52, z + 8.55), (43.9, 0.59, 0.35), PINK, "metal")
    for i in range(6):
        xx = x - 15 + i * 6
        part(
            st,
            "Spotlight",
            (xx, 18.25, z + 6.42),
            (1.15, 1.75, 1.35),
            INK,
            "metal",
            rot=rotation(0, -16),
            solid=False,
        )
        part(
            st,
            "SpotLens",
            (xx, 17.5, z + 6.88),
            (0.9, 0.23, 0.87),
            BLUSH if i % 2 else LIGHT,
            "neon",
            solid=False,
        )
    part(st, "ScreenHousing", (x, 11.0, z - 6), (32.5, 12.5, 0.95), STEEL, "metal")
    display = board(st, "FinalScreen", (x, 11, z - 5.4), 31.8, 11.8)
    graphic(display, "MagentaField", (0.69, -0.23, 0.48, 1.44), PINK, angle=19)
    graphic(display, "TopRule", (0.054, 0.13, 0.55, 0.019), PINK)
    lettering(display, "Status", "РЕПЕТИЦИЯ", (0.055, 0.17, 0.53, 0.135), BLUSH, font=19)
    lettering(display, "TitleTop", "До первого", (0.052, 0.35, 0.59, 0.245))
    lettering(display, "TitleBottom", "эфира", (0.05, 0.60, 0.57, 0.29))
    for i, h in enumerate((0.21, 0.34, 0.52, 0.72)):
        graphic(display, "Signal" + str(i), (0.725 + i * 0.062, 0.81 - h, 0.042, h), PAPER, layer=2)
    for xx in (24.8, 59.2):
        speaker(st, xx, -28.4)
    place_model(st, (-79.8, 0, -0.4), 1.9)
    camera = model(group, "MediaCamera")
    cx, cz = 17, -36
    for dx, dz in ((-1.4, 1), (1.4, 1), (0, -1.55)):
        beam(camera, "Tripod", (cx + dx, 0.18, cz + dz), (cx, 3.65, cz), 0.21, STEEL)
    part(camera, "CameraBody", (cx, 4.27, cz), (1.5, 1.17, 2.5), INK, "metal")
    disc(camera, "Objective", (cx, 4.27, cz - 1.37), 1.05, 0.8, STEEL, upright=True)
    part(camera, "Tally", (cx, 4.98, cz), (0.3, 0.23, 0.42), PINK, "neon", solid=False)


def media_booth(parent, x, z):
    group = model(parent, "PressBooth")
    for dx in (-5.3, 5.3):
        for dz in (-3.5, 3.5):
            part(group, "Post", (x + dx, 3.6, z + dz), (0.26, 7.2, 0.26), STEEL, "metal")
    part(group, "Awning", (x, 7.5, z), (12.4, 0.48, 8.7), PAPER, rot=rotation(0, -6))
    part(group, "Valance", (x, 7.24, z + 4.32), (12.4, 1.1, 0.2), ROSE, "fabric")
    part(group, "Counter", (x, 1.65, z + 0.8), (10.6, 3.25, 2.2), INK)
    part(group, "Tabletop", (x, 3.38, z + 0.8), (11, 0.22, 2.65), WOOD, "wood")
    sign(group, "PressSign", (x, 1.8, z + 1.99), 8.5, 1.6, "Пресс-центр")
    for i in range(2):
        part(group, "EquipmentCase", (x - 2 + i * 3, 0.83, z + 5.3), (2.35, 1.6, 1.55), SLATE, "metal")
        part(
            group, "CaseLatch", (x - 2 + i * 3, 1.19, z + 6.12), (0.33, 0.41, 0.08), PAPER, "metal", solid=False
        )


def mast(parent):
    group = model(parent, "RadioMast")
    x, z = 76, -34
    part(group, "Foundation", (x, 0.59, z), (8, 1.18, 8), STONE, "concrete")
    levels = (1, 8, 15, 22, 29, 35)

    def corner(y, i):
        radius = 3.8 - (y - 1) * 0.07
        a = i * math.tau / 3
        return (x + radius * math.cos(a), y, z + radius * math.sin(a))

    for low, high in zip(levels, levels[1:]):
        for i in range(3):
            beam(group, "Leg", corner(low, i), corner(high, i), 0.39, STEEL)
            beam(group, "Tie", corner(high, i), corner(high, (i + 1) % 3), 0.25, SLATE)
            beam(group, "Lattice", corner(low, i), corner(high, (i + 1) % 3), 0.19, SLATE)
    for i in range(3):
        a = i * math.tau / 3
        xx, zz = x + 2.1 * math.sin(a), z + 2.1 * math.cos(a)
        part(group, "SectorAntenna", (xx, 32.4, zz), (1.55, 6.1, 0.52), PAPER, "metal", rot=rotation(i * 120))
    part(group, "Beacon", (x, 35.9, z), (0.66, 1.2, 0.66), PINK, "neon", solid=False)

def side_screen(parent, x, y, z, word, color):
    part(parent, "ScreenBack", (x, y, z), (11.3, 21.2, 1.3), INK, "metal")
    panel = board(
        parent, "ScreenFace", (x, y, z + .76), 10.85, 20.65, color,
        mark=((.12, .07, .76, .22), .035),
    )
    for i in range(12):
        h = .095 + .22 * (.5 + .5 * math.cos(i * .81)) ** 2
        graphic(panel, "Wave", (.065 + i * .073, .52 - h / 2, .038, h), BLUSH if i % 3 else PAPER)
    lettering(panel, "Track", word, (.06, .79, .88, .10), PAPER, center=True)


def exhibition_hall(parent, name, x, z, bays, color):
    hall = model(parent, name)
    length = 12 * bays
    part(hall, "Hall", (x, 8.2, z), (36, 16.4, length), color, "concrete")
    direction = 1 if x < 0 else -1
    for i in range(bays):
        zz = z - length / 2 + i * 12 + 6
        part(hall, "NorthLightRoof", (x, 17.9, zz), (37, .7, 12.65), "687480", "metal", rot=rotation(0, -13))
        part(hall, "Clerestory", (x, 17.65, zz + 5.9), (36.5, 3.1, .36), "8EA9AC", "glass")
        part(hall, "BrickPier", (x + direction * 18.3, 8.4, zz - 5.7), (1.05, 16.8, .78), "B8A89E", "concrete")
        part(hall, "Sash", (x + direction * 18.2, 9, zz), (.42, 10.5, 9.3), "374753", "metal")
        part(hall, "WorkshopWindow", (x + direction * 18.6, 9.5, zz), (.22, 8.6, 8), "76939C", "glass")
        for off in (-2.3, 0, 2.3):
            part(hall, "GlazingBar", (x + direction * 18.75, 9.5, zz + off), (.16, 8.7, .17), PEARL, "metal")
    sign(hall, "HallSign", (x, 12.7, z + length / 2 + .16), 22, 4.1,
         "Медиапавильон" if name == "WestHall" else "Мастерские")
    return hall


def field_hub(parent):
    hub = model(parent, "FieldLab")
    x, z = -41, -6
    part(hub, "RaisedFloor", (x, .19, z), (28, .38, 18), SLATE, "metal")
    part(hub, "Back", (x, 5.4, z - 8.7), (28, 10.8, .65), "DADED5", "metal")
    for dx in (-13.6, 13.6):
        part(hub, "SideWall", (x + dx, 5.5, z - 3.8), (.64, 11, 10), "CDD1C9", "metal")
        part(hub, "DeckPost", (x + dx, 5.48, z + 8.4), (.48, 11, .48), INK, "metal")
    part(hub, "Roof", (x, 11, z), (29.5, .8, 20), "E5E6D6", "metal")
    sign(hub, "FieldSign", (x, 10, z + 9.9), 20, 3.15, "Полевой штаб", kicker="КОМАНДА СВЯЗИ")
    part(hub, "Worktop", (x, 3.0, z - 3), (18, .45, 4.3), WOOD, "wood")
    for dx in (-7.5, 7.5):
        part(hub, "Cabinet", (x + dx, 1.5, z - 3), (2.65, 2.9, 3.8), STEEL, "metal")
    panel = board(hub, "TestStand", (x, 6.4, z - 8.2), 17, 5.2, INK)
    lettering(panel, "Title", "Сравнение замеров", (.06, .11, .86, .25))
    for i, (label, width, color) in enumerate((("А", .39, AQUA), ("Б", .17, BLUSH))):
        lettering(panel, "Sector", label, (.08, .44 + i * .24, .08, .16), color)
        graphic(panel, "Reading", (.22, .47 + i * .24, width, .09), color)
    for dx in (-4.5, 3):
        part(hub, "Handset", (x + dx, 3.31, z - 2.7), (1.3, .22, 2.05), INK, rot=rotation(12), solid=False)
        part(hub, "Display", (x + dx, 3.44, z - 2.7), (1.0, .05, 1.7), AQUA, rot=rotation(12), solid=False)
    return hub


def mixing_booth(parent):
    booth = model(parent, "FrontOfHouse")
    x, z = 32, 1
    for dx in (-9, 9):
        for dz in (-5.8, 5.8):
            part(booth, "Pole", (x + dx, 5.1, z + dz), (.38, 10.2, .38), STEEL, "metal")
        beam(booth, "Rafter", (x + dx, 10.2, z - 6.2), (x + dx, 12.5, z), .34, STEEL)
    for side in (-1, 1):
        part(booth, "Canvas", (x, 11.33, z + side * 3.3), (20.6, .38, 7.12), "F2E6DA", "fabric", rot=rotation(0, side * 19))
    part(booth, "Console", (x, 2, z), (13.5, 4, 3.8), INK, "metal")
    for i in range(10):
        part(booth, "Fader", (x - 5 + i * 1.08, 4.09, z), (.2, .09, 2.05), SLATE, "metal", solid=False)
        part(booth, "FaderCap", (x - 5 + i * 1.08, 4.19, z - .52 + i % 4 * .29),
             (.61, .15, .38), BLUSH if i > 6 else PAPER, solid=False)
    sign(booth, "MixerSign", (x, 6.7, z + 5.9), 14.0, 2.5, "Режиссёрская")


def backline(parent):
    gear = model(parent, "StageEquipment")
    # A rehearsal has instruments and microphone stands already on the raised deck.
    for dx, dz, diameter in ((0, 0, 3.3), (-2.1, -.8, 1.8), (1.6, -.9, 1.65)):
        x, z = 4 + dx, -65 + dz
        disc(gear, "DrumShell", (x, 6.7, z), diameter, 2, "643F59", upright=True)
        disc(gear, "DrumHead", (x, 6.7, z + 1.05), diameter * .95, .13, PEARL, upright=True)
    for dx in (-3.6, 2.8):
        beam(gear, "CymbalStand", (4 + dx, 4.94, -64), (4 + dx, 9.0, -64), .16, STEEL)
        disc(gear, "Cymbal", (4 + dx, 9.0, -64), 2.7, .14, "D3AB78", material="metal")
    for x, z in ((-9, -55), (12, -53)):
        disc(gear, "MicFoot", (x, 5.03, z), 1.35, .18, INK)
        beam(gear, "MicStand", (x, 5.02, z), (x, 9.8, z), .14, STEEL)
        beam(gear, "MicBoom", (x, 9.65, z), (x-.9, 10.25, z-.38), .13, STEEL)
        part(gear, "Microphone", (x-.95, 10.25, z-.4), (.59, .25, .27), INK)
    for x, z in ((-57, -51), (-61.5, -52), (55, -55), (59, -55)):
        part(gear, "RoadCase", (x, 1.5, z), (3.9, 2.6, 2.6), "454C54", "metal")
        for y in (.35, 2.75):
            part(gear, "Edge", (x, y, z), (3.98, .15, 2.69), STONE, "metal", solid=False)
        for side in (-1, 1):
            part(gear, "Catch", (x + side * 1.27, 2.16, z+1.34), (.4, .5, .10), PEARL, "metal", solid=False)
    for x in (-29, 25):
        part(gear, "CableRamp", (x, .19, -43), (12.5, .22, 1.75), INK, solid=False)
        for i in range(7):
            part(gear, "RampGrip", (x - 5.2 + i * 1.7, .33, -43), (.51, .06, 1.45),
                 "D9B77F", solid=False, rot=rotation(12))


def build_festival(level):
    avenue(level, 95, "FestivalRoad")
    bus_stop(level, 22, 88, "Офис")
    ground = model(level, "FestivalGrounds")
    part(ground, "Meadow", (0, -1.3, 0), (455, 2, 350), "82937B", "grass")
    part(ground, "Esplanade", (0, -.32, -7), (155, .85, 179), "BCC1BF", "concrete")
    part(ground, "Platform", (0, -.24, 75.8), (250, .72, 11.8), PEARL, "concrete")
    for x in (-62, 62):
        part(ground, "Promenade", (x, .126, -5), (11, .06, 145), "D7D5C8", "concrete", solid=False)
    for z in (-59, -29, 1, 31, 61):
        part(ground, "PavingJoint", (0, .126, z), (150, .04, .13), STONE, solid=False)
    entry_gate(ground)
    survey_point(ground, "GateSurvey", 0, 28, "А", "У входа")
    stage(ground)
    backline(ground)
    survey_point(ground, "StageSurvey", -4, -36, "Б", "У сцены")
    rig = model(ground, "StageWings")
    for side in (-1, 1):
        x = side * 47.3
        for off in (-5.25, 5.25):
            part(rig, "SideTower", (x + off, 13.5, -65), (.64, 27, .72), STEEL, "metal")
        side_screen(rig, x, 16.2, -63.8, "МЕДИАФЕСТ" if side < 0 else "ПРЯМОЙ ЭФИР", "793E72" if side < 0 else "9A366B")
    for x in (-27, 27):
        part(ground, "AudienceBarrier", (x, 1.65, -33), (23, 3.3, .55), STEEL, "metal")
        for dx in (-10, 10):
            part(ground, "BarrierFoot", (x + dx, .24, -33), (1.4, .45, 2.4), SLATE, "metal")
    exhibition_hall(level, "WestHall", -102, -35, 8, "A08177")
    exhibition_hall(level, "EastHall", 103, -72, 7, "8F8580")
    field_hub(ground)
    mixing_booth(ground)
    media_booth(ground, 58, 18)
    mast(ground)
    for i, (x, z) in enumerate(((-68, 54), (-67, 28), (69, 44), (72, 7), (-72, -27), (64, -84))):
        tree(ground, x, z, 15 + i % 3 * 2, i)
        bench(ground, "ParkBench", x + (5 if x < 0 else -5), z + 4, 90)
    for x in (-28, 28):
        for i, z in enumerate((54, 31, 16)):
            pole = model(ground, "FestivalStandard")
            part(pole, "Pole", (x, 8.1, z), (.29, 16.2, .29), STEEL, "metal")
            panel = board(pole, "Banner", (x + 1.6, 12.4, z), 3, 7.5, ("A13D72", "50445D", "BF537F")[i],
                          mark=((.10, .09, .80, .27), .018))
            for k in range(3):
                graphic(panel, "Ribbon", (.17 + k * .22, .51 - k * .05, .09, .3), BLUSH, angle=18)
    for z in (-120, 130):
        for i in range(10):
            tree(ground, -170 + i * 37, z + i % 2 * 6, 19 + i % 4 * 2, i)
