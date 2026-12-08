"""Fit the editable four-piece T2 emblem on the printed (+Z) face of a sign."""

from copy import deepcopy
from functools import cache
from pathlib import Path
import xml.etree.ElementTree as ET


@cache
def artwork():
    path = Path(__file__).resolve().parents[2] / "assets" / "t2" / "BrandMark.rbxmx"
    return ET.parse(path).getroot()


def include_geometry(document):
    # All signs share the same two native CSG meshes and their editable solid history.
    document.append(deepcopy(artwork().find("SharedStrings")))


def mount(backing, box, relief, letter_color=None):
    x, y, w, h = box
    panel_size = backing.find("Properties/Vector3[@name='size']")
    width, height, thickness = (float(panel_size.findtext(axis)) for axis in "XYZ")
    panel_frame = backing.find("Properties/CoordinateFrame[@name='CFrame']")
    scale = min(width * w / 132, height * h / 100)
    center_x = width * (x + w / 2 - 0.5)
    center_y = height * (0.5 - y - h / 2)

    mark = ET.SubElement(backing, "Item", {"class": "Model"})
    props = ET.SubElement(mark, "Properties")
    ET.SubElement(props, "string", name="Name").text = "T2Mark"
    for original in artwork().findall("Item/Item"):
        piece = deepcopy(original)
        piece.attrib.pop("referent", None)
        mark.append(piece)
        if letter_color and piece.findtext("Properties/string[@name='Name']") != "PinkSquare":
            piece.find("Properties/Color3uint8[@name='Color3uint8']").text = str(int(letter_color, 16))
        size = piece.find("Properties/Vector3[@name='size']")
        for axis in "XY":
            size.find(axis).text = f"{float(size.findtext(axis)) * scale:.9g}"
        size.find("Z").text = f"{relief:.9g}"

        # The unions keep their authored origin, which differs from their bounding-box center.
        frame = piece.find("Properties/CoordinateFrame[@name='CFrame']")
        local = (
            center_x + scale * float(frame.findtext("X")),
            center_y + scale * float(frame.findtext("Y")),
            (thickness + relief) / 2,
        )
        for row, axis in enumerate("XYZ"):
            pos = float(panel_frame.findtext(axis))
            for col in range(3):
                component = panel_frame.findtext(f"R{row}{col}")
                pos += float(component) * local[col]
                frame.find(f"R{row}{col}").text = component
            frame.find(axis).text = f"{pos:.9g}"
