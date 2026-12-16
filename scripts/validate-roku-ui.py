"""Check package references and declarative event hooks beyond BRS syntax."""
import re
import struct
from pathlib import Path
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1] / "roku"
files = list((root / "components").rglob("*.xml"))
names = set()
button_widths = {"compact": 176, "regular": 216, "wide": 256}
button_icons = set()
button_variants = set()

# Cap the requested decode size for library images, including offscreen tiles.
art_bounds = {
    "art": (224, 128), "cover": (72, 108), "avatar": (144, 144),
    "artA": (960, 540), "artB": (960, 540), "titleArt": (960, 540), "showArt": (960, 540),
    "poster": (300, 450), "portrait": (300, 450), "showPoster": (300, 450),
}


def check_png(name, width, height):
    path = root / "images" / name
    assert path.is_file(), f"Missing button asset: {name}"
    with path.open("rb") as stream:
        header = stream.read(24)
    assert len(header) == 24 and header.startswith(b"\x89PNG\r\n\x1a\n") and header[12:16] == b"IHDR", f"Invalid PNG: {name}"
    size = struct.unpack(">II", header[16:])
    assert size == (width, height), f"{name}: expected {width}x{height}, got {size}"


for file in files:
    tree = ET.parse(file).getroot()
    name = tree.attrib["name"].lower()
    assert name not in names, f"Duplicate component: {name}"
    names.add(name)
    code = ""
    for node in tree.iter():
        for field, uri in node.items():
            if not uri or not field.lower().endswith("uri"):
                continue
            if not uri.startswith("pkg:/") and node.tag != "script":
                continue
            path = root / uri[5:] if uri.startswith("pkg:/") else file.parent / uri
            assert path.is_file(), f"{file.name}: missing {uri}"
            if node.tag == "script":
                code += path.read_text() + "\n"
    if tree.get("extends") == "Task" and re.search(r"\bm\.top\.profileId\b", code, re.I):
        profile = tree.find("./interface/field[@id='profileId']")
        assert profile is not None and profile.get("type") == "integer", f"{file.name}: missing integer profileId"
    if name == "searchview":
        grid = tree.find(".//MarkupGrid[@id='results']")
        assert grid is not None and grid.get("skipFocusAnimations") == "true", (
            "Search Play requires itemFocused to reflect the incoming card immediately"
        )
    # CinemaButton builds its image URIs at runtime. Include the icon/variant
    # changes made in BrightScript when focus or action availability changes.
    buttons = list(tree.iter("CinemaButton"))
    if buttons:
        button_icons.update(b.get("icon") for b in buttons if b.get("icon"))
        button_variants.update(b.get("variant", "regular") for b in buttons)
        button_icons.update(re.findall(r'\.icon\s*=\s*"([^"]+)"', code, re.I))
        button_variants.update(re.findall(r'\.variant\s*=\s*"([^"]+)"', code, re.I))
    functions = {n.lower() for n in re.findall(r"(?im)^\s*(?:sub|function)\s+(\w+)", code)}
    for field in tree.findall("./interface/field"):
        handler = field.get("onChange")
        if handler:
            assert handler.lower() in functions, f"{file.name}: missing handler {handler}"
    for function in tree.findall("./interface/function"):
        assert function.get("name").lower() in functions, f"{file.name}: missing public function"
    for node in tree.iter("Font"):
        uri = node.get("uri", "")
        assert uri.startswith("pkg:/"), f"{file.name}: custom Font needs a packaged font URI"
        path = root / uri[5:]
        assert path.is_file() and path.suffix.lower() in {".ttf", ".otf"}, f"{file.name}: invalid font {uri}"
        assert path.read_bytes()[:4] in {b"\x00\x01\x00\x00", b"OTTO"}, f"{file.name}: invalid font header"
        assert int(node.get("size", "0")) > 0, f"{file.name}: invalid font size"
        assert "bold" not in node.attrib, f"{file.name}: use a bold font file, not an unsupported bold field"
    for node in tree.iter("Poster"):
        key = node.get("id")
        if key in art_bounds:
            for field, limit in zip(("loadWidth", "loadHeight"), art_bounds[key]):
                value = float(node.get(field, "0"))
                assert 1 <= value <= limit, f"{file.name}: {key} needs {field} between 1 and {limit}"

assert {"homeview", "heropanel", "mediarows", "moviecard", "topnavigation",
        "cinemabutton", "historytask", "mediavideo", "transportbar", "playermenu"} <= names
assert button_variants <= button_widths.keys(), f"Unknown button variants: {button_variants - button_widths.keys()}"
for variant, width in button_widths.items():
    check_png(f"action-{variant}.png", width, 52)
    check_png(f"action-{variant}-focus.png", width, 52)

check_png("skip-prompt.png", 216, 52)
for icon in sorted(button_icons):
    check_png(f"icon-{icon}.png", 24, 24)
print(f"PASS: {len(files)} XML components, asset references, button textures, handlers, font sources, artwork decode bounds")
