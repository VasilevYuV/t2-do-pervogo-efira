"""Pose Studio's stock Classic R6 avatar using its original joints and catalog clothes."""

import base64
import json
from copy import deepcopy
from pathlib import Path
import xml.etree.ElementTree as ET

from model import fields, item, part, place_model, prop, rotation

HERE = Path(__file__).resolve().parent
TEMPLATE = ET.parse(HERE.parents[1] / "assets/t2/ClassicR6.rbxmx").find("Item")
RIG = json.loads((HERE / "classic_rig.json").read_text())
# Classic shirt, pants and hair catalog IDs. The template textures are baked for edit mode.
OUTFITS = (
    ("DFAD91", "62724852", "144076436", "382538503"),
    ("B98263", "17877340", "398633584", "382537806"),
    ("EAC2A2", "376526888", "855776103", "382537806"),
    ("A77055", "62234425", "144076436", "382538503"),
    ("D8A286", "63690008", "398633584", "382538503"),
    ("ECBBA9", "62724852", "855776103", "382537806"),
)
IDENTITY = rotation()


def write_frame(obj, name, pos, basis=IDENTITY):
    props = obj.find("Properties")
    old = props.find(f"CoordinateFrame[@name='{name}']")
    if old is not None:
        props.remove(old)
    return fields(
        props,
        "CoordinateFrame",
        name,
        list(zip("XYZ", pos)) + [(f"R{i}{j}", basis[i][j]) for i in range(3) for j in range(3)],
    )


def product(left, right):
    return tuple(
        tuple(sum(left[i][k] * right[k][j] for k in range(3)) for j in range(3)) for i in range(3)
    )


def vector(basis, point):
    return [sum(row[j] * point[j] for j in range(3)) for row in basis]


def content(obj, name, url):
    node = ET.SubElement(obj.find("Properties"), "Content", name=name)
    ET.SubElement(node, "url").text = "rbxassetid://" + url


def set_value(obj, tag, name, value):
    p = obj.find(f"Properties/{tag}[@name='{name}']")
    if p is None:
        prop(obj, tag, name, value)
    else:
        p.text = str(value)


def employee(parent, key, display, x, y, z, yaw, outfit, seated=False, line=None):
    worker = deepcopy(TEMPLATE)
    parent.append(worker)
    set_value(worker, "string", "Name", key)
    prop(worker, "BinaryString", "Tags", base64.b64encode(b"OfficeWorker").decode())
    prop(worker, "token", "ModelStreamingMode", 1)
    # Referents are global to the model file, even between different avatars.
    for obj in worker.iter("Item"):
        obj.set("referent", key + obj.get("referent"))
    for ref in worker.iter("Ref"):
        if ref.text and ref.text.startswith("RBX"):
            ref.text = key + ref.text
    nodes = {obj.findtext("Properties/string[@name='Name']"): obj for obj in worker.findall("Item")}
    humanoid = nodes["Humanoid"]
    set_value(humanoid, "token", "DisplayDistanceType", 2)
    prop(humanoid, "string", "DisplayName", display)
    item(humanoid, "Animator", "Animator")
    root = nodes["HumanoidRootPart"]
    torso = nodes["Torso"]
    torso.remove(torso.find("Item[@class='Decal']"))
    skin, hair_id, shirt_id, pants_id = OUTFITS[outfit % len(OUTFITS)]
    for name, obj in nodes.items():
        if obj.get("class") != "Part":
            continue
        set_value(obj, "bool", "Anchored", str(obj is root).lower())
        set_value(obj, "bool", "CanCollide", "false")
        set_value(obj, "bool", "CanTouch", "false")
        set_value(obj, "bool", "CanQuery", "false")
        set_value(obj, "bool", "Massless", str(obj is not root).lower())
        color = (
            skin
            if name in ("Head", "Right Arm", "Left Arm")
            else ("282735" if "Leg" in name else "393541")
        )
        for old in obj.findall("Properties/int[@name='BrickColor']"):
            obj.find("Properties").remove(old)
        set_value(obj, "Color3uint8", "Color3uint8", 0xFF000000 + int(color, 16))
    set_value(worker, "Ref", "PrimaryPart", root.get("referent"))
    center = (0, 3.26 if seated else 3, 0)
    write_frame(root, "CFrame", center)
    joints = sorted(RIG["joints"], key=lambda j: j[0] != "RootJoint")
    for name, p0, p1, c0, c1 in joints:
        angle = 82 if seated and "Hip" in name else (51 if seated and "Shoulder" in name else 0)
        base0 = [c0[i : i + 3] for i in (3, 6, 9)]
        base1 = [c1[i : i + 3] for i in (3, 6, 9)]
        posed = product(rotation(pitch=angle), base0)
        joint = item(nodes[p0], "Motor6D", name)
        prop(joint, "Ref", "Part0", nodes[p0].get("referent"))
        prop(joint, "Ref", "Part1", nodes[p1].get("referent"))
        write_frame(joint, "C0", c0[:3], posed)
        write_frame(joint, "C1", c1[:3], base1)
        basis = product(posed, list(zip(*base1)))
        pivot = vector(basis, c1[:3])
        pos = [center[i] + c0[i] - pivot[i] for i in range(3)]
        write_frame(nodes[p1], "CFrame", pos, basis)
    for cls, slot, id_ in (("Shirt", "ShirtTemplate", shirt_id), ("Pants", "PantsTemplate", pants_id)):
        content(item(worker, cls, cls), slot, RIG["catalog"][id_][cls.lower()])
    hair = RIG["catalog"][hair_id]
    accessory = item(worker, "Accessory", hair["name"])
    prop(accessory, "token", "AccessoryType", 2)
    attach = hair["cf"]
    head_y = center[1] + 1.5
    pos = (-attach[0], head_y + 0.6 - attach[1], -attach[2])
    handle = part(accessory, "Handle", pos, hair["size"], skin, solid=False, shadow=True)
    handle.set("referent", key + "HairHandle")
    set_value(handle, "bool", "Anchored", "false")
    set_value(handle, "bool", "Massless", "true")
    mesh = item(handle, "SpecialMesh", "Mesh")
    prop(mesh, "token", "MeshType", 5)
    fields(mesh.find("Properties"), "Vector3", "Scale", zip("XYZ", hair["scale"]))
    content(mesh, "MeshId", hair["mesh"])
    content(mesh, "TextureId", hair["texture"])
    write_frame(item(handle, "Attachment", "HairAttachment"), "CFrame", attach)
    weld = item(handle, "Weld", "AccessoryWeld")
    prop(weld, "Ref", "Part0", handle.get("referent"))
    prop(weld, "Ref", "Part1", nodes["Head"].get("referent"))
    write_frame(weld, "C0", attach)
    write_frame(weld, "C1", (0, 0.6, 0))
    if line:
        prompt = item(nodes["Head"], "ProximityPrompt", "Speak")
        prop(prompt, "string", "ObjectText", display)
        prop(prompt, "string", "ActionText", "Поговорить")
        prop(prompt, "float", "MaxActivationDistance", 7)
        prop(prompt, "bool", "RequiresLineOfSight", "false")
        prop(item(nodes["Head"], "StringValue", "Line"), "string", "Value", line)
    return place_model(worker, (x, y, z), yaw=yaw + 180)
