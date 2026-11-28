"""Original vector art: spell runes, wren sigil, suit icons, tarot frame.
SVGs in assets/runes, assets/tarot; PNG renders via rsvg-convert."""
import os, subprocess

BASE = os.path.join(os.path.dirname(__file__), "..", "assets")
RUNES = os.path.join(BASE, "runes"); TAROT = os.path.join(BASE, "tarot")
os.makedirs(RUNES, exist_ok=True); os.makedirs(TAROT, exist_ok=True)
GOLD = "#E8C27A"


def svg(body, size=256, stroke=GOLD, sw=7):
    return (f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 {size} {size}' width='{size}' height='{size}'>"
            f"<g fill='none' stroke='{stroke}' stroke-width='{sw}' stroke-linecap='round' stroke-linejoin='round'>{body}</g></svg>")


RING = "<circle cx='128' cy='128' r='112'/><circle cx='128' cy='128' r='98' stroke-width='2.5' stroke-dasharray='3 9'/>"

GLYPHS = {
 "luma_light": "<path d='M128 186 V96'/><path d='M128 96 C108 120 108 146 128 160 C148 146 148 120 128 96 Z'/><path d='M92 92 L104 104 M164 92 L152 104 M128 60 V74'/>",
 "calor_warm": "<path d='M88 180 C76 156 100 144 88 120 C76 96 100 84 88 64'/><path d='M128 186 C116 162 140 150 128 126 C116 102 140 90 128 70'/><path d='M168 180 C156 156 180 144 168 120 C156 96 180 84 168 64'/>",
 "veni_fetch": "<path d='M186 128 H92'/><path d='M92 128 C92 100 120 84 146 96'/><path d='M112 108 L92 128 L112 148'/><circle cx='186' cy='128' r='10'/>",
 "aperi_open": "<path d='M96 186 V100 C96 72 160 72 160 100 V186'/><path d='M128 186 V130'/><circle cx='128' cy='118' r='10'/><path d='M80 186 H176'/>",
 "sarcire_mend": "<path d='M76 128 H180'/><path d='M92 108 L112 148 M112 108 L92 148'/><path d='M132 108 L152 148 M152 108 L132 148'/><path d='M168 108 L180 128 L168 148'/>",
 "florere_bloom": "<circle cx='128' cy='120' r='12'/><path d='M128 108 C116 84 140 84 128 108'/><path d='M140 116 C160 100 168 124 140 124'/><path d='M136 132 C152 152 128 160 128 132'/><path d='M120 132 C104 152 96 128 120 128'/><path d='M116 116 C96 100 104 84 120 110'/><path d='M128 132 V188 M128 166 C144 158 152 162 158 170'/>",
 "nix_snow": "<path d='M128 72 V184 M80 100 L176 156 M80 156 L176 100'/><path d='M116 82 L128 94 L140 82 M116 174 L128 162 L140 174'/>",
 "rosea_pink": "<path d='M128 128 C128 116 144 116 144 128 C144 146 116 148 112 128 C106 102 150 96 158 124 C168 160 112 172 98 136 C84 98 120 72 152 82'/>",
 "figura_shape": "<path d='M100 184 C60 160 156 140 128 116 C100 92 188 80 148 60'/><circle cx='170' cy='150' r='6'/><circle cx='86' cy='96' r='6'/><circle cx='176' cy='96' r='4'/>",
 "renovare_restore": "<rect x='100' y='100' width='56' height='56' transform='rotate(45 128 128)'/><circle cx='128' cy='128' r='16'/><path d='M128 58 V74 M128 182 V198 M58 128 H74 M182 128 H198 M78 78 L90 90 M166 166 L178 178 M178 78 L166 90 M78 178 L90 166'/>",
 "lux_follow": "<circle cx='96' cy='128' r='18'/><circle cx='138' cy='120' r='7'/><circle cx='162' cy='112' r='5'/><circle cx='182' cy='106' r='3'/>",
 "pluvia_rain": "<path d='M76 112 C76 86 104 78 116 92 C124 70 160 72 164 96 C188 96 192 124 168 126 H84 C76 126 76 118 76 112 Z'/><path d='M100 146 V160 M128 146 V170 M156 146 V160 M114 176 V186 M142 182 V190'/>",
 "nubes_cloud": "<path d='M70 150 C60 126 86 110 104 120 C110 90 150 88 158 112 C182 104 200 130 182 150 Z'/><path d='M110 170 V176 M134 170 V180 M158 170 V176'/>",
 "founders_rune": "<circle cx='104' cy='112' r='30'/><circle cx='152' cy='112' r='30'/><circle cx='128' cy='154' r='30'/><path d='M108 140 L128 164 L148 140'/>",
 "spring_rune_baths": "<path d='M128 72 C100 110 100 150 128 176 C156 150 156 110 128 72 Z'/><path d='M96 170 C110 180 146 180 160 170'/><path d='M86 186 C110 198 146 198 170 186'/>",
 "star_rune_observatory": "<path d='M128 70 L140 112 L184 112 L148 138 L162 180 L128 154 L94 180 L108 138 L72 112 L116 112 Z'/><circle cx='128' cy='128' r='10'/>",
 "leaf_rune_herbology": "<path d='M84 172 C84 112 132 76 180 76 C180 124 144 172 84 172 Z'/><path d='M84 172 L150 106 M116 140 L108 116 M132 124 L150 128'/>",
}

for name, g in GLYPHS.items():
    p = os.path.join(RUNES, f"rune_{name}.svg")
    open(p, "w").write(svg(RING + g))
    subprocess.run(["rsvg-convert", "-w", "512", "-h", "512", p, "-o", p.replace(".svg", ".png")], check=True)

# Wren sigil: the castle emblem (magic door knocker, charm, journal stamp). Original geometric wren.
WREN = ("<path d='M70 150 C70 112 104 92 140 98 C160 80 186 84 192 96 L206 100 L192 108 C192 140 168 168 130 172 "
        "C108 174 90 168 80 160 L46 172 L60 150 Z'/>"
        "<circle cx='176' cy='100' r='4' fill='" + GOLD + "'/>"
        "<path d='M100 128 C118 120 140 124 152 138'/><path d='M108 142 C122 136 138 140 146 150'/>"
        "<path d='M120 172 L114 196 M140 170 L138 196 M106 196 H124 M128 196 H148'/>")
open(os.path.join(RUNES, "wren_sigil.svg"), "w").write(svg(RING + WREN))
subprocess.run(["rsvg-convert", "-w", "512", "-h", "512", os.path.join(RUNES, "wren_sigil.svg"), "-o", os.path.join(RUNES, "wren_sigil.png")], check=True)

# Suit icons
SUITS = {
 "cups_teacup": "<path d='M76 108 H168 V140 C168 170 146 186 122 186 C98 186 76 170 76 140 Z'/><path d='M168 118 C196 118 196 154 166 154'/><path d='M60 196 H184'/><path d='M104 92 C96 80 112 72 104 60 M128 92 C120 80 136 72 128 60'/>",
 "wands_candle": "<rect x='106' y='100' width='44' height='92' rx='4'/><path d='M128 100 V88'/><path d='M128 88 C114 72 120 54 128 44 C136 54 142 72 128 88 Z'/><path d='M84 200 H172'/><path d='M150 120 C156 128 154 136 150 140'/>",
 "swords_quill": "<path d='M76 196 L176 64'/><path d='M176 64 C204 60 200 100 168 120 C150 132 120 150 104 164 C116 136 136 100 176 64 Z'/><path d='M140 112 L156 96 M128 128 L146 112'/>",
 "pentacles_seaglass": "<path d='M128 64 L180 100 L170 166 L112 192 L72 150 L82 92 Z'/><path d='M104 100 L120 92 M96 120 L100 112'/>",
}
for name, g in SUITS.items():
    p = os.path.join(TAROT, f"suit_{name}.svg")
    open(p, "w").write(svg(g))
    subprocess.run(["rsvg-convert", "-w", "256", "-h", "256", p, "-o", p.replace(".svg", ".png")], check=True)

# Tarot card frame, 600x1000: art window, name plate, wren emblem, corner stars
CORNER = "<g transform='translate({x} {y})'><circle r='10'/><path d='M0 -22 V-14 M0 14 V22 M-22 0 H-14 M14 0 H22'/></g>"
corners = "".join(CORNER.format(x=x, y=y) for x, y in [(56, 56), (544, 56), (56, 944), (544, 944)])
frame = (f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 600 1000' width='600' height='1000'>"
         f"<rect x='0' y='0' width='600' height='1000' rx='36' fill='#1E2430'/>"
         f"<g fill='none' stroke='{GOLD}' stroke-linecap='round' stroke-linejoin='round'>"
         f"<rect x='18' y='18' width='564' height='964' rx='26' stroke-width='5'/>"
         f"<rect x='34' y='34' width='532' height='932' rx='18' stroke-width='2' stroke-dasharray='2 10'/>"
         f"<rect x='76' y='110' width='448' height='660' rx='10' stroke-width='4'/>"
         f"<path d='M120 70 H480 M150 86 H450' stroke-width='3'/>"
         f"<rect x='110' y='800' width='380' height='70' rx='35' stroke-width='4'/>"
         f"<g stroke-width='3'>{corners}</g>"
         f"<g transform='translate(268 880) scale(0.25)' stroke-width='10'>{WREN}</g>"
         f"</g>"
         f"<text x='300' y='845' text-anchor='middle' font-family='Georgia, serif' font-size='30' fill='{GOLD}'>CARD NAME</text>"
         f"<text x='300' y='104' text-anchor='middle' font-family='Georgia, serif' font-size='22' fill='{GOLD}'>XVII</text>"
         f"<text x='300' y='450' text-anchor='middle' font-family='Georgia, serif' font-size='22' fill='#5A6475'>card art here (448 x 660)</text>"
         f"</svg>")
fp = os.path.join(TAROT, "tarot_card_frame_600x1000.svg")
open(fp, "w").write(frame)
subprocess.run(["rsvg-convert", fp, "-o", fp.replace(".svg", ".png")], check=True)
print(len(GLYPHS), "runes; wren sigil; 4 suit icons; tarot frame")
