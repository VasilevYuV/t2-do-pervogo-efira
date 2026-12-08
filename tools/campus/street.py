"""Streetscape and passenger shuttle shared by the two level entrances."""

from model import (
    BLUSH, INK, LIGHT, PAPER, PEARL, PINK, SLATE, STEEL, STONE,
    beam, bench, board, disc, lettering, model, part, ride_prompt, rotation, sign,
)


def tree(parent, x, z, height, variant=0):
    group = model(parent, "Linden")
    disc(group, "TreePit", (x, 0.15, z), 5.2, 0.18, "626A65")
    part(group, "Trunk", (x, height * 0.25, z), (0.78, height * 0.5, 0.85), "68574B", "wood")
    crowns = ("577B58", "65855F", "728D60", "597958", "668761")
    for i, (dx, dz, y, size) in enumerate(((-.19, .03, .66, .48), (.17, .11, .68, .50),
            (.04, -.14, .73, .51), (-.05, .04, .89, .47), (.16, -.05, .83, .40))):
        cx, cz = x + dx * height, z + dz * height
        part(group, "Crown", (cx, height * y, cz), (size * height * 1.02, size * height * 1.12, size * height * .9),
             crowns[(i + variant) % len(crowns)], "grass", shape="ball", solid=False,
             rot=rotation(i * 29, 5 + i * 4, variant % 5 * 6))
        if i < 3:
            beam(group, "Bough", (x, height * .34, z), (cx, height * y, cz), .42, "68574B", "wood")


def lamp(parent, x, z):
    frame = model(parent, "StreetLight")
    part(frame, "Mast", (x, 7.8, z), (.34, 15.6, .34), SLATE, "metal")
    beam(frame, "Elbow", (x, 15.4, z), (x, 17.1, z + 1.7), .33, SLATE)
    beam(frame, "Arm", (x, 17.1, z + 1.7), (x, 17.4, z + 5.6), .29, SLATE)
    part(frame, "Head", (x, 17.35, z + 5.9), (1.05, .38, 2.3), STEEL, "metal")
    part(frame, "Lens", (x, 17.13, z + 5.9), (.82, .08, 1.9), LIGHT, "neon", solid=False)


def avenue(level, z, name):
    street = model(level, name)
    part(street, "Road", (0, -.46, z), (440, .76, 27), "525966", "asphalt")
    for line in (-1, 1):
        part(street, "Kerb", (0, .02, z + line * 13.6), (440, .4, .65), PEARL, "concrete")
        part(street, "EdgePaint", (0, -.055, z + line * 11.8), (439, .035, .17), PAPER, solid=False)
    for x in range(-210, 215, 18):
        part(street, "LaneMark", (x, -.05, z), (8, .04, .32), PAPER, solid=False)
    for i in range(8):
        part(street, "Crossing", (-38 + i * 1.7, -.04, z), (.84, .04, 22), PAPER, solid=False)
    part(street, "FacingWalk", (0, -.26, z + 19), (434, .7, 10), STONE, "concrete")
    for i, x in enumerate(range(-184, 198, 26)):
        tree(street, x, z + 29, 14 + (i % 4) * 1.6, i)
    for x in (-148, -81, -15, 89, 156):
        lamp(street, x, z - 15.5)
    return street


def bus_stop(level, x, z, destination):
    """Board from the sidewalk on the near side of the bus. Its nose points along +X."""
    stop = model(level, "ShuttleStop")
    bus = model(stop, "Shuttle")

    def body(name, dx, y, dz, size, color, material="smooth", **options):
        return part(bus, name, (x + dx, y, z + dz), size, color, material, **options)

    body("Chassis", 0, 1.55, 0, (30, 1.4, 7.55), INK, "metal")
    body("Body", 0, 3.35, 0, (31, 3.8, 8.1), PEARL, "metal")
    body("WindowBand", .1, 6.18, 0, (30.65, 3.85, 7.95), "233744", "metal")
    body("Roof", 0, 8.25, 0, (31.4, .68, 8.26), PAPER, "metal")
    body("AirUnit", -3, 8.84, 0, (9.7, .67, 4.4), SLATE, "metal")
    for dx in (-6, -4.8, -3.6, -2.4, -1.2):
        body("Vent", dx, 9.18, 0, (.43, .05, 3.7), INK, solid=False)
    for side in (-1, 1):
        for dx in (-9.6, 9.8):
            for diameter, depth, color, inset in ((4.0, .85, INK, 3.93), (2.37, .13, SLATE, 4.39), (1.28, .15, PEARL, 4.48)):
                disc(bus, "Wheel", (x + dx, 2.03, z + side * inset), diameter, depth, color, upright=True)
        for i, dx in enumerate((-12.5, -8.1, -3.7, .7, 5.1, 12.7)):
            body("TintedWindow", dx, 6.25, side * 4.015, (3.93 if i < 5 else 3.2, 2.85, .09),
                 ("597887", "526D7C", "627D88")[i % 3], "glass")
        body("Belt", 0, 4.5, side * 4.12, (30.9, .35, .15), PINK, "metal")
        body("MirrorArm", 14, 6.9, side * 4.53, (.19, .21, 1.2), STEEL, "metal")
        body("Mirror", 14.1, 6.58, side * 5.05, (.62, .85, .38), INK, "metal")
    body("Windscreen", 15.44, 6.1, 0, (.15, 3.42, 7.45), "516F80", "glass")
    for side in (-1, 1):
        body("Headlamp", 15.56, 3.12, side * 3.05, (.15, .61, 1.18), LIGHT, "neon")
        body("TailLight", -15.55, 3.28, side * 3.1, (.14, 1.15, .53), "D65A6F", "neon")
    body("Bumper", 15.55, 2.2, 0, (.42, .59, 7.8), STEEL, "metal")
    door = body("Door", 7.8, 4.3, -4.15, (3.65, 6.3, .26), INK, "metal")
    for dx in (7.02, 8.58):
        body("DoorGlass", dx, 5.16, -4.32, (1.34, 3.91, .1), "6F909C", "glass")
        body("DoorStep", dx, 1.33, -4.34, (1.44, .28, .13), PINK)
    ride_prompt(door, "На фестиваль" if destination == "Медиафест" else "В офис", "Автобус команды")
    for side in (-1, 1):
        # A transparent print surface sits just outside the body skin between the wheels.
        panel = board(bus, "Livery", (x, 3.08, z + side * 3.964), 10.4, 1.6, PEARL,
                      180 if side < 0 else 0, mark=((.05, .12, .17, .76), .025, INK), alpha=1)
        lettering(panel, "Service", "Выездная команда", (.26, .08, .70, .82), INK, center=True)
    sign(stop, "Destination", (x + 4.1, 7.14, z - 4.12), 5.15, 1.14, destination, ink=BLUSH, yaw=180)
    shelter = model(stop, "Platform")
    sx, sz = x - 5, z - 11.8
    for end in (-1, 1):
        part(shelter, "Upright", (sx + 8.7 * end, 4.8, sz - 2.75), (.34, 9.6, .45), STEEL, "metal")
    part(shelter, "BackGlass", (sx, 4.95, sz - 2.75), (16.9, 8.15, .19), "A6CFD2", "glass", alpha=.61)
    part(shelter, "Overhang", (sx, 9.7, sz), (19.3, .51, 7.75), STEEL, "metal")
    part(shelter, "LightStrip", (sx, 9.4, sz + 2.8), (17.7, .1, .28), LIGHT, "neon", solid=False)
    bench(shelter, "WaitingBench", sx, sz, ground=.1)
    part(stop, "StopPole", (x + 13.5, 4.8, z - 10), (.36, 9.6, .36), STEEL, "metal")
    sign(stop, "StopName", (x + 13.5, 8, z - 10.29), 6.8, 3.35, destination, kicker="ШАТТЛ", yaw=180)
    return stop
