"""Draws the ornaments of the Celestial Sanctum as SVG, in world units: the board seen from above and the
ring that orbits it.

sanctum_board.py renders them into the pictures of the Godot app. Every shape has a class that says what it is made of,
so that the same drawing gives its colours (COLORS) and its parts (PARTS): gold, light and sunken floors. The places of
the zones are those of android/godot/scripts/places.gd.
"""

import math

# --- the field, as in places.gd ---
HALF = (6.45, 4.72)
CUT = 0.45  # of the field's corners
COLUMN, MONSTER_ROW, SPELL_ROW, EXTRA_COLUMN = 1.72, 2.0, 3.67, 1.0
PILE_COLUMN, BANISHED_ROW = 3.05, 0.36
ZONE = (0.76, 0.78)
ZONE_CUT = 0.2

COLLAR = 0.62  # the floor around the field
BOARD = (7.2, 5.5)  # half of what the board's picture shows

# --- around it ---
ORBIT = (11.0, 13.2)  # the ring's inner and outer radius
ORBIT_MARKS = 48
MEDALLION = 0.78
RAYS = 16
TICKS = 72  # around it
BAND = 0.2  # of the field's frame
STARS = 36  # strewn over the open floor

COLORS = """
.night { fill: url(#night) } .deep { fill: #0b0b2c } .band { fill: #17103f } .floor { fill: url(#floor) }
.violet { fill: url(#violet) } .indigo { fill: url(#indigo) } .gem { fill: url(#gem) } .gold { fill: url(#gold) }
.wire { fill: none; stroke: url(#gold) } .etch { fill: none; stroke: #6f6ad8; opacity: .35 }
.star { fill: #cfd2ff; opacity: .5 } .faint { fill: #6f6ad8; opacity: .18 } .light { fill: none; stroke: #9fb4ff }
"""
# Red: gold; green: what gives light; blue: a sunken floor.
PARTS = """
.night, .deep, .band, .violet, .indigo { fill: #000 } .floor { fill: #00f } .gem { fill: #0b0 } .gold { fill: #f00 }
.wire { fill: none; stroke: #f00 } .etch { fill: none; stroke: #0f0; opacity: .3 } .star { fill: #0f0; opacity: .5 }
.faint { fill: #0f0; opacity: .1 } .light { fill: none; stroke: #0f0; opacity: .8 }
"""
GRADIENTS = """
<radialGradient id="night" gradientUnits="userSpaceOnUse" cx="0" cy="0" r="8">
 <stop offset="0" stop-color="#2b2475"/><stop offset=".45" stop-color="#1a1754"/><stop offset="1" stop-color="#0e0c30"/>
</radialGradient>
<radialGradient id="indigo" gradientUnits="userSpaceOnUse" cx="0" cy="1.9" r="2.2">
 <stop offset="0" stop-color="#3340b4"/><stop offset=".5" stop-color="#1e2174"/><stop offset="1" stop-color="#0a0a2c"/>
</radialGradient>
<radialGradient id="violet" gradientUnits="userSpaceOnUse" cx="0" cy="1.9" r="2.2">
 <stop offset="0" stop-color="#8444d2"/><stop offset=".5" stop-color="#4d2596"/><stop offset="1" stop-color="#160a3c"/>
</radialGradient>
<radialGradient id="floor"><stop offset="0" stop-color="#10123c"/><stop offset=".7" stop-color="#191b56"/>
 <stop offset="1" stop-color="#252c78"/></radialGradient>
<radialGradient id="gem" cx=".38" cy=".32"><stop offset="0" stop-color="#f4f6ff"/><stop offset=".3" stop-color="#9ab6ff"/>
 <stop offset="1" stop-color="#4a3fd0"/></radialGradient>
<linearGradient id="gold" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="1.1" y2="1.5" spreadMethod="reflect">
 <stop offset="0" stop-color="#f3d28c"/><stop offset=".35" stop-color="#c98f3c"/><stop offset=".7" stop-color="#8a5420"/>
 <stop offset="1" stop-color="#c08636"/></linearGradient>
"""


# ---- shapes ------------------------------------------------------------------------------------------------------------
def points(corners):
    return " ".join(f"{x:.3f},{y:.3f}" for x, y in corners)


def polygon(corners, kind, extra=""):
    return f'<polygon class="{kind}" points="{points(corners)}" {extra}/>'


def path(corners, width, kind="wire", closed=False):
    return (
        f'<path class="{kind}" stroke-width="{width}" '
        f'd="M{" L".join(f"{x:.3f} {y:.3f}" for x, y in corners)}{"Z" if closed else ""}"/>'
    )


def disc(x, y, radius, kind):
    return f'<circle class="{kind}" cx="{x:.3f}" cy="{y:.3f}" r="{radius}"/>'


def ring(x, y, radius, width, kind="wire"):
    return f'<circle class="{kind}" fill="none" stroke-width="{width}" cx="{x:.3f}" cy="{y:.3f}" r="{radius}"/>'


def placed(shapes, x=0.0, y=0.0, turn=0.0, scale=(1, 1)):
    """Shapes drawn around the origin, moved to a place."""
    return (
        f'<g transform="translate({x:.3f} {y:.3f}) rotate({turn:.2f}) scale({scale[0]:.3f} {scale[1]:.3f})">'
        f"{shapes}</g>"
    )


def everywhere(shapes):
    """Shapes of one quarter, mirrored into all four."""
    return "".join(placed(shapes, scale=(x, y)) for x in (1, -1) for y in (1, -1))


def cut_box(half_x, half_y, cut):
    """A rectangle around the origin without its corners."""
    x, y = half_x, half_y
    return [
        (x - cut, -y),
        (x, cut - y),
        (x, y - cut),
        (x - cut, y),
        (cut - x, y),
        (-x, y - cut),
        (-x, cut - y),
        (cut - x, -y),
    ]


def sparkle(size, waist=0.16, kind="gold", tips=4):
    """A star of slender rays."""
    corners = []
    for i in range(tips * 2):
        turn = math.pi * i / tips
        radius = size if i % 2 == 0 else size * waist
        corners.append((radius * math.sin(turn), -radius * math.cos(turn)))
    return polygon(corners, kind)


def crescent(radius, kind="gold"):
    """A moon that opens to the right."""
    return (
        f'<path class="{kind}" d="M0 {-radius} A{radius} {radius} 0 1 0 0 {radius} '
        f'A{radius * 1.18:.3f} {radius * 1.18:.3f} 0 0 1 0 {-radius}Z"/>'
    )


def thinning(start, end, width, kind="gold"):
    """A stroke along x that is widest in its first third and runs out into points."""
    crest = start + (end - start) * 0.3
    return polygon(
        [(start, 0), (crest, -width / 2), (end, 0), (crest, width / 2)], kind
    )


def diamond(size, kind="gold"):
    return polygon([(0, -size), (size, 0), (0, size), (-size, 0)], kind)


# ---- the field ---------------------------------------------------------------------------------------------------------
def zones():
    """The middle of every zone, and what lies there."""
    places = []
    for column in range(-2, 3):
        places += [
            (column * COLUMN, MONSTER_ROW, "monster"),
            (column * COLUMN, SPELL_ROW, "spell"),
        ]
    for side in (-1, 1):
        places += [
            (side * PILE_COLUMN * COLUMN, row, "pile")
            for row in (MONSTER_ROW, SPELL_ROW)
        ]
    places.append((PILE_COLUMN * COLUMN, BANISHED_ROW, "pile"))
    both = [(x * side, y * side, kind) for x, y, kind in places for side in (1, -1)]
    return [
        *both,
        (-EXTRA_COLUMN * COLUMN, 0, "monster"),
        (EXTRA_COLUMN * COLUMN, 0, "monster"),
    ]


def bracket(half_x, half_y, cut, arm, width):
    """The golden corners of a frame, each a little way along both sides."""
    corner = [
        (half_x - cut - arm, half_y),
        (half_x - cut, half_y),
        (half_x, half_y - cut),
        (half_x, half_y - cut - arm),
    ]
    return everywhere(path(corner, width))


def zone(place):
    """A sunken pane. Monster Zones lead with a golden frame, the others keep to engraved lines and slight corners."""
    x, y = ZONE
    parts = polygon(cut_box(x, y, ZONE_CUT), "floor")
    outline = cut_box(x, y, ZONE_CUT)
    if place == "monster":
        parts += path(
            cut_box(x - 0.08, y - 0.08, ZONE_CUT - 0.03), 0.008, "light", True
        )
        parts += ring(0, 0, 0.46, 0.009, "etch") + ring(0, 0, 0.41, 0.005, "etch")
        parts += placed(sparkle(0.41, 0.07, "faint"))
        parts += path(outline, 0.018, "wire", True)
        parts += bracket(x, y, ZONE_CUT, 0.2, 0.046)
    elif place == "spell":
        parts += path(outline, 0.016, "etch", True)
        parts += diamond(0.16, "faint") + placed(sparkle(0.3, 0.05, "faint"))
        parts += bracket(x, y, ZONE_CUT, 0.09, 0.024)
    else:
        parts += path(outline, 0.016, "etch", True)
        parts += path(cut_box(x - 0.1, y - 0.1, ZONE_CUT - 0.04), 0.008, "etch", True)
        square = [(0.3, 0), (0, 0.3), (-0.3, 0), (0, -0.3)]
        parts += path(square, 0.01, "etch", True) + diamond(0.07, "faint")
        parts += bracket(x, y, ZONE_CUT, 0.03, 0.024)
    return parts


def star_chart():
    """What is engraved in the open floor: circles, a star of twelve points and small stars, barely lighter than it."""
    parts = "".join(
        ring(0, 0, radius, width, "etch")
        for radius, width in (
            (1.35, 0.02),
            (1.5, 0.01),
            (3.1, 0.012),
            (4.3, 0.02),
            (4.45, 0.01),
        )
    )
    tips = [
        (4.3 * math.sin(math.tau * i * 5 / 12), 4.3 * math.cos(math.tau * i * 5 / 12))
        for i in range(12)
    ]
    parts += path(tips, 0.012, "etch", True)
    for i in range(72):
        turn = math.tau * i / 72
        near, far = 4.45, 4.62 if i % 6 else 4.8
        parts += path(
            [
                (near * math.sin(turn), near * math.cos(turn)),
                (far * math.sin(turn), far * math.cos(turn)),
            ],
            0.012,
            "etch",
        )
    for i in range(STARS):
        # The golden angle strews them evenly.
        turn, far = i * 2.39996, 0.72 * math.sqrt(i + 3)
        parts += placed(
            sparkle(0.05 + 0.05 * (i % 4 == 0), 0.2, "star"),
            far * math.sin(turn),
            far * math.cos(turn) * 0.72,
        )
    return parts


def medallion():
    """The sun in the middle of the field, within the scale of an astronomer's dial."""
    parts = disc(0, 0, MEDALLION, "deep") + ring(0, 0, MEDALLION, 0.05)
    parts += ring(0, 0, MEDALLION - 0.17, 0.012)
    for i in range(TICKS):
        near = MEDALLION - (0.12 if i % 6 else 0.15)
        parts += placed(
            path([(0, -near), (0, 0.045 - MEDALLION)], 0.009 if i % 6 else 0.016),
            turn=i * 360 / TICKS,
        )
    for i in range(RAYS * 2):
        length, wide = ((0.56, 0.036), (0.3, 0.02), (0.44, 0.028), (0.3, 0.02))[i % 4]
        ray = polygon([(0, -length), (wide, -0.2), (0, -0.16), (-wide, -0.2)], "gold")
        parts += placed(ray, turn=i * 180 / RAYS)
    parts += disc(0, 0, 0.17, "gem") + ring(0, 0, 0.2, 0.022)
    return parts


def border():
    """The field's frame: one dark band between a strong and a slight golden bar."""
    x, y = HALF
    outer, inner = cut_box(x, y, CUT), cut_box(x - BAND, y - BAND, CUT - 0.08)
    parts = f'<path class="band" fill-rule="evenodd" d="M{points(outer)}Z M{points(inner)}Z"/>'
    parts += path(outer, 0.085, closed=True) + path(inner, 0.024, closed=True)
    return parts


def field():
    """Everything within the frame."""
    parts = polygon(cut_box(*HALF, CUT), "night") + star_chart()
    # The horizon between the halves.
    for side in (1, -1):
        parts += placed(
            thinning(2.66, 5.1, 0.035) + placed(diamond(0.06), 2.62, 0),
            scale=(side, 1),
        )
    parts += medallion()
    for x, y, kind in zones():
        parts += placed(zone(kind), x, y)
    return parts + border()


def moon_phases():
    """The moon grows and wanes along x, the only ornament of each side of the collar."""
    parts = disc(0, 0, 0.15, "gold") + disc(0, 0, 0.115, "gem")
    for side in (1, -1):
        for i, thickness in enumerate((0.78, 0.4)):
            radius = 0.1 - i * 0.02
            moon = disc(0, 0, radius, "gold")
            moon += disc(radius * thickness, 0, radius * 0.96, "deep")
            parts += placed(moon, side * (0.36 + i * 0.27), 0, scale=(side, 1))
        parts += placed(thinning(0.84, 3.3, 0.02), scale=(side, 1))
    return parts


def collar():
    """The dark floor around the field, with the phases of the moon in the middle of each side."""
    x, y = HALF
    outline = cut_box(x + COLLAR, y + COLLAR, CUT + 0.3)
    parts = polygon(outline, "deep") + path(outline, 0.05, closed=True)
    parts += path(
        cut_box(x + COLLAR - 0.1, y + COLLAR - 0.1, CUT + 0.27), 0.008, "etch", True
    )
    for side in (1, -1):
        parts += placed(moon_phases(), 0, side * (y + 0.32))
        parts += placed(moon_phases(), side * (x + 0.32), 0, 90)
    return parts


def board():
    return collar() + field()


# ---- around the board --------------------------------------------------------------------------------------------------
def orbit():
    """A flat ring that carries the moon's phases and a scale of stars."""
    near, far = ORBIT
    middle = (near + far) / 2
    band = f'<circle class="deep" r="{middle}" style="fill:none;stroke-width:{far - near};stroke:#0f0d38"/>'
    parts = "".join(
        ring(0, 0, radius, width)
        for radius, width in (
            (near + 0.06, 0.1),
            (near + 0.3, 0.03),
            (far - 0.3, 0.03),
            (far - 0.06, 0.1),
        )
    )
    for i in range(ORBIT_MARKS * 6):
        length = 0.24 if i % 6 == 0 else 0.12
        turn = 360 * i / (ORBIT_MARKS * 6)
        parts += placed(
            path([(0, far - 0.34), (0, far - 0.34 - length)], 0.018), turn=turn
        )
    for i in range(ORBIT_MARKS):
        phase = i % 8
        sign = disc(0, 0, 0.36, "gold") + disc(0, 0, 0.31, "deep")
        if i % 2:
            sign = sparkle(0.4, 0.2) + disc(0, 0, 0.07, "gem")
        elif phase == 4:
            sign += disc(0, 0, 0.24, "gem")
        else:
            sign += placed(crescent(0.24), turn=0 if phase < 4 else 180)
        parts += placed(placed(sign, 0, middle - 0.08), turn=360 * i / ORBIT_MARKS)
    return band + parts


def drawing(shapes, corner, size, pixels, style):
    """An SVG document: `corner` and `size` say which part of the shapes it shows, `style` whether colours or parts."""
    width, height = (round(side * pixels / 4) * 4 for side in size)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" preserveAspectRatio="none" '
        f'viewBox="{corner[0]} {corner[1]} {size[0]} {size[1]}"><defs>{GRADIENTS}</defs>'
        f"<style>.wire, .etch, .light {{ stroke-linecap: round; stroke-linejoin: round }} {style}</style>{shapes}</svg>"
    )
