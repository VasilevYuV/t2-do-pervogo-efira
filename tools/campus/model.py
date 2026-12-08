"""Native Roblox building parts and print graphics used to author the T2 campus."""

import math
import xml.etree.ElementTree as ET

from brand import mount

INK, STEEL, SLATE = "242331", "41434D", "697481"
PAPER, PEARL, STONE = "F3ECE1", "DCD8D2", "AFB1B3"
PINK, ROSE, BLUSH = "CD2B7E", "9C245F", "F5ACC8"
GLASS, AQUA, LIGHT = "A0CFD8", "78D6CC", "FFEEE0"
WOOD, BARK, LEAF, SAGE = "BB916D", "645647", "587F69", "88A787"
MATERIAL = {
    "smooth": 272,
    "metal": 1088,
    "concrete": 816,
    "slate": 800,
    "neon": 288,
    "wood": 512,
    "grass": 1280,
    "glass": 1568,
    "asphalt": 1376,
    "fabric": 1312,
    "carpet": 2305,
    "leather": 2309,
    "plaster": 2310,
    "limestone": 820,
    "marble": 784,
    "planks": 528,
}


def fields(parent, tag, name, values):
    node = ET.SubElement(parent, tag, name=name)
    for key, value in values:
        ET.SubElement(node, key).text = f"{value:.7g}"
    return node


def prop(obj, tag, name, value):
    ET.SubElement(obj.find("Properties"), tag, name=name).text = str(value)


def item(parent, cls, name):
    node = ET.SubElement(parent, "Item", {"class": cls})
    ET.SubElement(node, "Properties")
    prop(node, "string", "Name", name)
    return node


def model(parent, name):
    return item(parent, "Model", name)


def place_model(group, offset, scale=1, *, yaw=0):
    """Place furniture or a complete level from local coordinates."""
    basis = rotation(yaw)
    for node in group.iter("Item"):
        if node.get("class") not in ("Part", "Seat", "MeshPart", "SpawnLocation", "WedgePart", "UnionOperation"):
            continue
        frame = node.find("Properties/CoordinateFrame[@name='CFrame']")
        center = [float(frame.findtext(axis)) * scale for axis in "XYZ"]
        for r, axis in enumerate("XYZ"):
            point = sum(basis[r][k] * center[k] for k in range(3)) + offset[r]
            frame.find(axis).text = f"{point:.7g}"
        if yaw:
            axes = [[float(frame.findtext(f"R{r}{c}")) for c in range(3)] for r in range(3)]
            for r in range(3):
                for c in range(3):
                    frame.find(f"R{r}{c}").text = f"{sum(basis[r][k] * axes[k][c] for k in range(3)):.7g}"
    if scale != 1:
        for vector in group.iter("Vector3"):
            if vector.get("name") == "size":
                for value in vector:
                    value.text = f"{float(value.text) * scale:.7g}"
    return group


def ride_prompt(button, action, vehicle, *, distance=9):
    prompt = item(button, "ProximityPrompt", "Ride")
    prop(prompt, "string", "ActionText", action)
    prop(prompt, "string", "ObjectText", vehicle)
    prop(prompt, "float", "HoldDuration", 0.15)
    prop(prompt, "float", "MaxActivationDistance", distance)
    prop(prompt, "bool", "RequiresLineOfSight", "false")


def control(button, action, title, distance=9):
    ride_prompt(button, action, title, distance=distance)
    prompt = button.find("Item[@class='ProximityPrompt']")
    prompt.find("Properties/float[@name='HoldDuration']").text = "0"
    prop(prompt, "bool", "ClickablePrompt", "true")
    button.find("Properties/bool[@name='CanQuery']").text = "true"
    click = item(button, "ClickDetector", "Click")
    prop(click, "float", "MaxActivationDistance", distance)
    return button


def rotation(yaw=0, pitch=0, roll=0):
    y, x, z = map(math.radians, (yaw, pitch, roll))
    cy, sy, cx, sx, cz, sz = math.cos(y), math.sin(y), math.cos(x), math.sin(x), math.cos(z), math.sin(z)
    return (
        (cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx),
        (cx * sz, cx * cz, -sx),
        (-sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx),
    )


def part(
    parent,
    name,
    pos,
    size,
    color,
    material="smooth",
    *,
    solid=True,
    alpha=0,
    rot=None,
    shape=None,
    cls="Part",
    shadow=True,
):
    node = item(parent, cls, name)
    props = node.find("Properties")
    prop(node, "bool", "Anchored", "true")
    prop(node, "bool", "CanCollide", str(solid).lower())
    prop(node, "bool", "CanTouch", "false")
    prop(node, "bool", "CanQuery", str(solid).lower())
    prop(node, "bool", "CastShadow", str(shadow).lower())
    prop(node, "token", "Material", MATERIAL[material])
    prop(node, "Color3uint8", "Color3uint8", (255 << 24) + int(color, 16))
    prop(node, "token", "TopSurface", 0)
    prop(node, "token", "BottomSurface", 0)
    if alpha:
        prop(node, "float", "Transparency", alpha)
    if shape:
        prop(node, "token", "shape", {"ball": 0, "cylinder": 2}[shape])
    assert min(size) > 0, name
    fields(props, "Vector3", "size", zip("XYZ", size))
    basis = rot if rot is not None else rotation()
    transform = list(zip("XYZ", pos))
    transform.extend((f"R{r}{c}", basis[r][c]) for r in range(3) for c in range(3))
    fields(props, "CoordinateFrame", "CFrame", transform)
    return node


def oval(parent, name, pos, size, color, *, rot=None):
    body = part(parent, name, pos, size, color, solid=False, rot=rot)
    mesh = item(body, "SpecialMesh", "Shape")
    prop(mesh, "token", "MeshType", 3)
    fields(mesh.find("Properties"), "Vector3", "Scale", zip("XYZ", (1, 1, 1)))
    return body


def beam(parent, name, start, end, thickness, color, material="metal", *, solid=False):
    """A rectangular bar with its long local Y axis along the two endpoints."""
    delta = tuple(b - a for a, b in zip(start, end))
    length = math.hypot(*delta)
    y = tuple(v / length for v in delta)
    flat = math.hypot(y[0], y[2])
    x = (y[2] / flat, 0, -y[0] / flat) if flat else (1, 0, 0)
    z = (x[1] * y[2] - x[2] * y[1], x[2] * y[0] - x[0] * y[2], x[0] * y[1] - x[1] * y[0])
    basis = tuple(zip(x, y, z))
    center = tuple((a + b) / 2 for a, b in zip(start, end))
    return part(
        parent, name, center, (thickness, length, thickness), color, material, rot=basis, solid=solid
    )


def disc(parent, name, pos, diameter, depth, color, *, upright=False, material="smooth", solid=False):
    return part(
        parent,
        name,
        pos,
        (depth, diameter, diameter),
        color,
        material,
        shape="cylinder",
        rot=rotation(-90) if upright else rotation(0, 0, 90),
        solid=solid,
    )


def color_field(obj, name, hex_color):
    rgb = [int(hex_color[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    fields(obj.find("Properties"), "Color3", name, zip("RGB", rgb))


def layout(obj, layer, x, y, w, h):
    fields(obj.find("Properties"), "UDim2", "Position", zip(("XS", "XO", "YS", "YO"), (x, 0, y, 0)))
    fields(obj.find("Properties"), "UDim2", "Size", zip(("XS", "XO", "YS", "YO"), (w, 0, h, 0)))
    prop(obj, "int", "ZIndex", layer)


def graphic(panel, name, box, color, *, angle=0, layer=1):
    box_obj = item(panel, "Frame", name)
    layout(box_obj, layer, *box)
    color_field(box_obj, "BackgroundColor3", color)
    prop(box_obj, "int", "BorderSizePixel", 0)
    if angle:
        prop(box_obj, "float", "Rotation", angle)
    return box_obj


def lettering(panel, name, text, box, color=PAPER, *, font=20, center=False, layer=3):
    label = item(panel, "TextLabel", name)
    layout(label, layer, *box)
    prop(label, "float", "BackgroundTransparency", 1)
    canvas = panel.find("Properties/Vector2[@name='CanvasSize']")
    height = float(canvas.findtext("Y")) * box[3]
    width = float(canvas.findtext("X")) * box[2]
    prop(
        label,
        "float",
        "TextSize",
        max(8, min(100, round(min(height * 0.82, width / (max(len(text), 1) * 0.64))))),
    )
    # Studio couples these flags when reading a place. Wrapping off also disables scaling.
    prop(label, "bool", "TextWrapped", "true")
    prop(label, "bool", "TextScaled", "true")
    prop(label, "token", "Font", font)
    prop(label, "token", "TextXAlignment", 2 if center else 0)
    prop(label, "bool", "AutoLocalize", "false")
    prop(label, "string", "Text", text)
    color_field(label, "TextColor3", color)
    return label


def face(board, width, height, *, side=2):
    gui = item(board, "SurfaceGui", "Print")
    prop(gui, "token", "Face", side)
    prop(gui, "token", "SizingMode", 0)
    scale = min(52, 1100 / max(width, height))
    fields(
        gui.find("Properties"),
        "Vector2",
        "CanvasSize",
        (("X", round(width * scale)), ("Y", round(height * scale))),
    )
    prop(gui, "float", "LightInfluence", 0.12)
    prop(gui, "float", "MaxDistance", 200)
    prop(gui, "bool", "ClipsDescendants", "true")
    return gui


def board(parent, name, pos, w, h, color=INK, yaw=0, *, mark=None, alpha=0):
    base = part(parent, name, pos, (w, h, 0.18), color, rot=rotation(yaw), solid=False, alpha=alpha)
    if mark:
        mount(base, *mark)
    return face(base, w, h)


def sign(parent, name, pos, w, h, text, *, kicker=None, color=INK, ink=PAPER, accent=PINK, yaw=0):
    panel = board(parent, name, pos, w, h, color, yaw)
    graphic(panel, "Spine", (0, 0, 0.023, 1), accent)
    if kicker:
        lettering(
            panel,
            "Category",
            kicker,
            (0.065, 0.10, 0.87, 0.22),
            accent if color != PINK else PAPER,
            font=19,
        )
        lettering(panel, "Title", text, (0.055, 0.35, 0.90, 0.51), ink)
    else:
        lettering(panel, "Title", text, (0.07, 0.14, 0.86, 0.72), ink, center=True)
    return panel


def stripes(panel, x, y, width, height, color, count=4):
    for i in range(count):
        graphic(
            panel,
            f"Stripe{i + 1}",
            (x + i * width / count, y, width / count * 0.48, height),
            color,
            angle=24,
        )


def bench(parent, name, x, z, yaw=0, ground=0):
    group = model(parent, name)
    axes = rotation(yaw)

    def plank(label, lx, ly, lz, size, color, material):
        p = (x + axes[0][0] * lx + axes[0][2] * lz, ground + ly, z + axes[2][0] * lx + axes[2][2] * lz)
        return part(group, label, p, size, color, material, rot=axes)

    for i, dz in enumerate((-0.78, 0, 0.78)):
        plank(f"Slat{i + 1}", 0, 1.25, dz, (7.2, 0.32, 0.65), WOOD, "wood")
    for dx in (-2.55, 2.55):
        plank("Foot", dx, 0.57, 0, (0.55, 1.14, 2.1), INK, "metal")
    return group


def planter(parent, name, x, z, w, d, *, ground=0):
    group = model(parent, name)
    part(group, "CastStone", (x, ground + 0.78, z), (w, 1.56, d), PEARL, "concrete")
    part(group, "Soil", (x, ground + 1.59, z), (w - 0.5, 0.1, d - 0.5), "65594F")
    part(group, "Hedge", (x, ground + 1.89, z), (w - 0.8, 0.61, d - 0.85), LEAF, solid=False)
    count = max(3, round(w / 1.55))
    for i in range(count):
        dx = (i / (count - 1) - 0.5) * (w - 1.8)
        part(
            group,
            f"Foliage{i + 1}",
            (x + dx, ground + 2.12, z + (i % 2 - 0.5) * d * 0.14),
            (1.65, 1.65, 1.65),
            (SAGE, LEAF, SAGE)[i % 3],
            shape="ball",
            solid=False,
        )
    return group
