"""Build Roku's fixed-size vector controls and contrast masks with rsvg-convert.

The original Blender backgrounds (hero-fallback, card-fallback and atmosphere)
are independent of this script. None of these textures contain library artwork.
"""
from pathlib import Path
import subprocess

OUT = Path(__file__).resolve().parents[1] / "roku/images"
INK = "#090b10"
PAPER = "#fff9f3"


def asset(name, width, height, body, view=None):
    w, h = view or (width, height)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {w} {h}">{body}</svg>'
    result = subprocess.run(["rsvg-convert"], input=svg.encode(), capture_output=True, check=True)
    file = OUT / (name + ".png")
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_bytes(result.stdout)


def stop(offset, opacity, color=INK):
    return f'<stop offset="{offset}" stop-opacity="{opacity}" stop-color="{color}"/>'


def rect(width, height, fill, radius=0, inset=0, extra=""):
    return (f'<rect x="{inset}" y="{inset}" width="{width-2*inset}" height="{height-2*inset}" '
            f'rx="{radius}" fill="{fill}" {extra}/>')


def fade(key, stops, vertical=False):
    axis = 'x2="0%" y2="100%"' if vertical else 'x2="100%" y2="0%"'
    return f'<linearGradient id="{key}" {axis}>' + "".join(stop(*p) for p in stops) + '</linearGradient>'


def veil(name, height, left, edge):
    # Half-resolution gradients stay smooth when scaled and save 5.6 MiB of texture memory.
    defs = fade("left", left) + fade("edge", edge, True)
    asset(name, 640, height // 2, f'<defs>{defs}</defs>' +
          rect(1280, height, "url(#left)") + rect(1280, height, "url(#edge)"), (1280, height))


veil("hero-shade", 432, [(0, 1), (.25, 1), (.41, .84), (.50, .72), (.69, .12), (.84, 0)],
     [(0, .90), (.18, .66), (.34, .08), (.56, 0), (.74, .46), (.83, .83), (.997, 1)])
veil("series-shade", 384, [(0, 1), (.31, 1), (.44, .86), (.55, .72), (.71, .12), (.87, 0)],
     [(0, .32), (.29, 0), (.56, 0), (.78, .56), (.98, 1)])
veil("title-shade", 720, [(0, 1), (.15, 1), (.33, .88), (.53, .74), (.66, .16), (.77, 0), (1, .03)],
     [(0, .41), (.21, 0), (.46, 0), (.62, .36), (.76, .80), (.845, 1), (1, 1)])

# The outer four corners meet the canvas. The gentle inner hairline sits on the art.
asset("card-shade", 208, 118,
      '<defs>' + fade("base", [(0, .01), (.21, .04), (.50, .64), (.78, .83), (1, .94)], True) + '</defs>' +
      rect(208, 118, "url(#base)") +
      f'<path fill="{INK}" fill-rule="evenodd" d="M0 0H208V118H0Z M10 0H198Q208 0 208 10V108Q208 118 198 118H10Q0 118 0 108V10Q0 0 10 0Z"/>' +
      rect(208, 118, "none", 9, .5, 'stroke="#ffffff" stroke-opacity=".13"'))
asset("card-focus", 218, 128, rect(218, 128, "none", 13, 1.5, f'stroke="{PAPER}" stroke-width="3"'))
asset("profiles/focus", 148, 148, rect(148, 148, "none", 29, 1.5, f'stroke="{PAPER}" stroke-width="3"'))

# Keep the scrollbar narrow as the thumb changes height. The 1px border
# contains the top and left stretch guides for Roku's nine-patch decoder.
for name, alpha in [("track", .22), ("thumb", .94)]:
    asset("reader-" + name + ".9", 20, 18,
          '<path fill="black" d="M2 0h2v1H2ZM0 8h1v2H0Z"/>' +
          f'<rect x="7" y="1" width="6" height="16" rx="3" fill="{PAPER}" opacity="{alpha}"/>')

# One narrow rim and a spread-out, soft shadow for portrait-only libraries.
asset("poster-matte", 360, 510,
      ''.join(rect(360, 510, "#000", 5, i, 'opacity=".064"') for i in range(1, 29)) +
      rect(360, 510, "#111319", 2, 29, 'stroke="#ffffff" stroke-opacity=".31"'))
for name, w, h, r, fill in [
        ("nav-focus", 116, 44, 22, PAPER), ("profile-nav-focus", 176, 44, 22, PAPER),
        ("season-focus", 240, 56, 10, "white"), ("episode-focus", 888, 56, 10, "white")]:
    asset(name, w, h, rect(w, h, fill, r))

glass = fade("glass", [(0, .18, "#ffffff"), (1, .09, "#ebefff")], True)
rim = fade("rim", [(0, .51, "#ffffff"), (.46, .24, "#ffffff"), (1, .34, "#ffffff")], True)
porcelain = fade("paper", [(0, 1, "#ffffff"), (1, 1, "#fff6ed")], True)
for variant, width in [("compact", 176), ("regular", 216), ("wide", 256)]:
    asset("action-" + variant, width, 52, '<defs>' + glass + rim + '</defs>' +
          rect(width, 52, "url(#glass)", 25, .75, 'stroke="url(#rim)" stroke-width="1.5"'))
    asset("action-" + variant + "-focus", width, 52, '<defs>' + porcelain + '</defs>' +
          rect(width, 52, "url(#paper)", 26))

asset("skip-prompt", 216, 52, '<defs>' + rim + porcelain +
      fade("wash", [(0, .94, "#28232a"), (1, .93, "#0e1016")], True) + '</defs>' +
      rect(216, 52, "url(#wash)", 14, .75, 'stroke="url(#rim)" stroke-width="1.5"') +
      '<g transform="translate(12 10)">' + rect(46, 32, "url(#paper)", 9) + '</g>')
asset("up-next", 512, 168, '<defs>' + rim +
      fade("wash", [(0, .97, "#311a1e"), (.48, .94, "#14141a"), (1, .93, "#0e1016")]) + '</defs>' +
      rect(512, 168, "url(#wash)", 20, .75, 'stroke="url(#rim)" stroke-width="1.5"'))

# Leave the top of the paused frame unobscured. This gradient varies on
# only one axis, so it can be stretched horizontally at almost no cost.
asset("player-shade", 8, 256, '<defs>' +
      fade("wash", [(0, 0), (.16, .075), (.29, .39), (.38, .68), (.49, .77), (.73, .9), (1, .986)], True) + '</defs>' +
      rect(8, 256, "url(#wash)"))
asset("player-shade-live", 8, 240, '<defs>' +
      fade("wash", [(0, .94), (.29, .82), (.54, .78), (.66, .72), (.85, .17), (1, 0)], True) + '</defs>' +
      rect(8, 240, "url(#wash)"))
asset("playhead", 22, 22, '<circle cx="11" cy="11" r="11" fill="#090b10" opacity=".35"/>'
      '<circle cx="11" cy="11" r="9" fill="white"/>')
asset("choice-focus", 464, 56, '<defs>' + porcelain + '</defs>' + rect(464, 56, "url(#paper)", 12))
asset("player-panel", 640, 360, '<defs>' +
      fade("dim", [(0, .19), (.31, .27), (.51, .53), (.549, .73)]) +
      fade("glass", [(0, .96, "#191b23"), (.46, .97, "#101218"), (1, .98, INK)], True) +
      '<radialGradient id="glow" cx=".06" cy="0" r=".77">' + stop(0, .17, "#d75242") +
      stop(.56, .04, "#9e4030") + stop(1, 0, "#9e4030") + '</radialGradient></defs>' +
      rect(1280, 720, "url(#dim)") +
      '<g transform="translate(702,0)">' + rect(578, 720, "url(#glass)") + rect(578, 720, "url(#glow)") +
      '<path d="M1 0V720" stroke="#fff" stroke-width="2" opacity=".13"/></g>', (1280, 720))
asset("player-panel-live", 640, 256, '<defs>' +
      fade("glass", [(0, .98, "#211c22"), (.42, .97, "#111319"), (.91, .96, INK), (.99, 0, INK)], True) +
      fade("rim", [(0, .2, "#fff"), (.91, .13, "#fff"), (.99, 0, "#fff")], True) + '</defs>' +
      '<g transform="translate(702,0)">' + rect(578, 512, "url(#glass)") +
      rect(2, 512, "url(#rim)") + '</g>', (1280, 512))

# CinemaButton tints a single 24px glyph for both focus states.
icons = {
    "done": '<path d="M4 13l5 5L20 6"/>',
    "play": '<path fill="currentColor" stroke="none" d="M5 4.5C5 2.9 6.6 2.2 8 3L20 10.4Q22.1 12 20 13.6L8 21C6.6 21.8 5 21.1 5 19.5Z"/>',
    "pause": '<rect x="5" y="3" width="5" height="18" rx="1.3" fill="currentColor" stroke="none"/><rect x="14" y="3" width="5" height="18" rx="1.3" fill="currentColor" stroke="none"/>',
    "down": '<circle cx="12" cy="12" r="10"/><path d="M7.5 10l4.5 4.5 4.5-4.5"/>',
    "up": '<circle cx="12" cy="12" r="10"/><path d="M7.5 14l4.5-4.5 4.5 4.5"/>',
    "more": '<path d="M9 5l7 7-7 7"/>',
    "seek": '<path d="M8 6l-6 6 6 6M16 6l6 6-6 6"/>',
    "restart": '<path d="M4 10a8.5 8.5 0 1 1 1 6 M4 4v6h6"/>',
    "manage": '<path d="M14 5l5 5M3 21l5.5-1.5L21 7a1.6 1.6 0 0 0 0-2.3l-2-2a1.6 1.6 0 0 0-2.3 0L4.5 15Z"/>',
    "skip": '<path d="M18.5 4v16"/><path fill="currentColor" stroke="none" d="M3 5Q3 2.6 5.2 4l10.4 6.8q1.7 1.2 0 2.4L5.2 20Q3 21.4 3 19Z"/>',
    "list": '<path d="M3 5h1m4 0h13M3 12h1m4 0h13M3 19h1m4 0h13"/>',
    "clear": '<path d="M5 5l14 14M5 19L19 5"/>',
    "options": '<circle cx="12" cy="12" r="9.5"/><path d="M12 7v10M7.65 9.5l8.7 5M7.65 14.5l8.7-5"/>',
    "about": '<circle cx="12" cy="12" r="9.5"/><path d="M12 11v6M12 7v.2"/>',
}
simple = {
    "icon-account": (40, '<circle cx="12" cy="12" r="9.75"/><circle cx="12" cy="9" r="3"/><path d="M5.5 19a6.7 6.7 0 0 1 13 0"/>'),
    "search-empty": (72, '<circle cx="10" cy="10" r="7"/><path d="M15 15l6 6M7 10h.1M10 10h.1M13 10h.1"/>'),
    "icon-back": (24, '<path d="M20 12H4m7-7-7 7 7 7"/>'),
    "icon-scroll": (24, '<path d="m6 9 6-6 6 6M6 15l6 6 6-6"/>'),
    "icon-captions": (26, '<rect x="1.6" y="4" width="20.8" height="16" rx="3"/><path d="M10 10a2.6 2.6 0 1 0 0 4m8-4a2.6 2.6 0 1 0 0 4"/>'),
}


def icon(name, size, glyph, color, weight):
    body = (f'<g color="{color}" stroke="{color}" stroke-linecap="round" stroke-linejoin="round" '
            f'stroke-width="{weight}" fill="none">{glyph}</g>')
    asset(name, size, size, body, (24, 24))


for key, glyph in icons.items():
    icon("icon-" + key, 24, glyph, "white", 2.15)
for key, (size, glyph) in simple.items():
    icon(key, size, glyph, "white", 1.65)

# Hand-lettered, compact, single-colour lockup: readable over a live backdrop.
letters = [
    (0, 'M49 31H32V20Q32 14 26 14T20 20V72Q20 78 26 78T32 72V54H26V40H49V73Q49 92 26 92T3 73V19Q3 0 26 0T49 19Z'),
    (56, 'M1 1H25Q47 1 47 20V32Q47 43 38 47L50 91H32L22 52H18V91H1ZM18 15V38H24Q30 38 30 32V21Q30 15 24 15Z'),
    (110, 'M0 91L14 1H37L51 91H34L32 74H18L16 91ZM20 60H30L25 20Z'),
    (158, 'M0 1H18L26 67L34 1H51L37 91H14Z'),
    (210, 'M0 1H18L27 34L35 1H53L35 55V91H18V55Z'),
    (267, 'M0 1H42V16H17V39H38V54H17V91H0Z'),
    (315, 'M0 1H17V76H40V91H0Z'),
    (361, 'M0 1H17V91H0Z'),
    (384, 'M0 1H18L27 29L36 1H53L36 45L54 91H35L26 61L17 91H0L17 45Z'),
]
word = ''.join(f'<path transform="translate({x},0)" d="{d}"/>' for x, d in letters)
asset('wordmark', 600, 120,
      f'<g transform="translate(2,4) scale(1.132,1)" fill="#ff493e" fill-rule="evenodd">{word}</g>', (500, 100))
