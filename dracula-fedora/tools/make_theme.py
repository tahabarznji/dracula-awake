#!/usr/bin/env python3
"""Writes the artwork and the light and dark stylesheets of the extension.

The drawings and colours come from Art.swift and Theme.swift in the original macOS app.
GNOME Shell recolours symbolic icons by fill only, and these icons are drawn with strokes,
so each one is written once per colour scheme instead.

Run: python3 tools/make_theme.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "extension"

# light, dark
THEME = {
    "panel": ("#F7F6F8", "#211F27"), "text": ("#1C1A21", "#F4F2F7"), "text2": ("#5F5A68", "#B3AEBD"),
    "line": ("#DEDBE3", "#393642"), "control": ("#E9E6EC", "#35323D"), "controlHover": ("#DDD9E2", "#413D4B"),
    "controlPress": ("#CFCAD6", "#514C5E"), "field": ("#FFFFFF", "#17151C"), "edge": ("#8A8593", "#7D7889"),
    "accent": ("#B81221", "#D92637"), "accentHover": ("#A00E1C", "#C91F30"), "accentPress": ("#860A16", "#AC1625"),
    "accentSoft": ("#FBE9EA", "#40212A"), "accentText": ("#B81221", "#FF9298"), "track": ("#85808D", "#77727F"),
    "bigOn": ("#D92637", "#D92637"), "bigOff": ("#6A6574", "#797384"), "day": ("#E6E2EA", "#34313C"),
    "dayText2": ("#5A5563", "#BBB6C5"), "nightText2": ("#D0D3E6", "#D0D3E6"), "waitBack": ("#FFF2D1", "#392B10"),
    "waitLine": ("#A86400", "#EFB347"), "waitText": ("#5A3600", "#FFE3AE"), "readyBack": ("#1D6B45", "#24784F"),
}


def svg(w, h, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>\n'


def line(w, h, width, color, body):
    return svg(w, h, f'<g fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" '
                     f'stroke-linejoin="round">{body}</g>')


# Top bar. Filled shapes, so GNOME recolours them to match the panel.
MENU_ON = ('<path d="M5.4 .8H12.6A4.6 4.6 0 0 1 17.2 5.4V9.6C16.7 6.6 15.2 4.9 13.2 4.9C11.2 4.9 9.7 6 9 8.3C8.3 6 6.8 '
           '4.9 4.8 4.9C2.8 4.9 1.3 6.6 .8 9.6V5.4A4.6 4.6 0 0 1 5.4 .8Z"/><circle cx="5.3" cy="9.6" r="1.8"/>'
           '<circle cx="12.7" cy="9.6" r="1.8"/><path d="M5.3 13H8.3L6.8 17ZM9.7 13H12.7L11.2 17Z"/>')
MENU_OFF = ('<path fill-rule="evenodd" d="M6.9 1H11.1Q11.7 1 12 1.5L13.9 5.2Q14.1 5.6 14 6.1L12.1 16.2Q11.95 17 11.2 '
            '17H6.8Q6.05 17 5.9 16.2L4 6.1Q3.9 5.6 4.1 5.2L6 1.5Q6.3 1 6.9 1ZM9.7 5.1A2.9 2.9 0 1 0 11.5 9.1A2.5 2.5 0 0 '
            '1 9.7 5.1Z"/>')

# The header picture
BOX = ('<path d="M42 11H70L85 37L71 101H41L27 37Z" fill="#3D1A28" stroke="#3D1A28" stroke-width="9" stroke-linejoin="round"/>'
       '<path d="M43 14H69L81.5 37L68.5 98H43.5L30.5 37Z" fill="#B81221" stroke="#B81221" stroke-width="3" stroke-linejoin="round"/>')
LID = ('<path d="M42 11H70L85 37L71 101H41L27 37Z" fill="#8E4150" stroke="#3D1A28" stroke-width="5" stroke-linejoin="round"/>'
       '<path d="M45.5 18H66.5L77 38L65.5 94H46.5L35 38Z" fill="none" stroke="#B4626E" stroke-width="2.5" stroke-linejoin="round"/>'
       '<path d="M61 35.5A10.5 10.5 0 1 0 66 51A8.5 8.5 0 0 1 61 35.5Z" fill="#F6E7B8"/>')
FACE = ('<rect width="112" height="112" fill="#FFF3DC"/><path d="M0 0H112V62C109 42 98 30 83 30C69 30 60 38 56 53C52 38 '
        '43 30 29 30C14 30 3 42 0 62Z" fill="#17121D"/><path d="M0 76Q28 90 56 90Q84 90 112 76V112H0Z" fill="#B81221"/>'
        '<path d="M41 89H53L47 102.5ZM59 89H71L65 102.5Z" fill="#fff" stroke="#fff" stroke-width="2" stroke-linejoin="round"/>')
OPEN_EYES = ('<circle cx="33" cy="63" r="15" fill="#E0283A"/><circle cx="33" cy="63" r="9" fill="#17121D"/>'
             '<circle cx="36.15" cy="59.4" r="3.06" fill="#fff"/><circle cx="79" cy="63" r="15" fill="#E0283A"/>'
             '<circle cx="79" cy="63" r="9" fill="#17121D"/><circle cx="82.15" cy="59.4" r="3.06" fill="#fff"/>')
# The header is 286 x 112, as in the original. Night sky with rounded corners baked in.
NIGHT = ('<defs><linearGradient id="n" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#16203F"/>'
         '<stop offset="1" stop-color="#3B2A55"/></linearGradient></defs><rect width="286" height="112" rx="12" fill="url(#n)"/>'
         '<g fill="#F6E7B8"><circle cx="128" cy="14" r="1.5"/><circle cx="206" cy="10" r="1.2"/>'
         '<path d="M254 72A13 13 0 1 0 268.5 91A11 11 0 0 1 254 72Z"/><circle cx="272" cy="60" r="1.2"/>'
         '<circle cx="222" cy="100" r="1.2"/><circle cx="270" cy="14" r="1.5"/></g>')

# Message pictures: (file, width, height, stroke width, colour role, drawing)
LINES = [
    ("lid-wait", 44, 36, 2.5, "waitText",
     '<rect x="8" y="3" width="28" height="22" rx="3"/><path d="M2 31H42"/><path d="M22 8.5V14.5M22 19.2V19.3" stroke-width="3"/>'),
    ("lid-ready", 44, 36, 3.5, "#FFFFFF",
     '<path d="M14 11.5L20 17.5L31 5"/><rect x="2" y="25" width="40" height="7" rx="3" fill="#FFFFFF" stroke="none"/>'),
    ("clock", 18, 18, 1.7, "text", '<circle cx="9" cy="9" r="7"/><path d="M9 5V9L11.5 10.8"/>'),
    ("battery", 18, 18, 1.7, "text",
     '<rect x="1" y="5" width="13.5" height="8" rx="2"/><path d="M16.8 8V10"/><path d="M4 8V10" stroke-width="2.4"/>'),
    ("heat", 18, 18, 1.7, "text",
     '<path d="M5.5 10.2V3.5A2 2 0 0 1 9.5 3.5V10.2A3.7 3.7 0 1 1 5.5 10.2Z"/><path d="M7.5 7V13" stroke-width="2.2"/>'
     '<path d="M13 3.5H15.5M13 7H15.5"/>'),
    ("problem", 18, 18, 1.7, "accentText",
     '<circle cx="9" cy="9" r="7"/><path d="M6.5 6.5L11.5 11.5M11.5 6.5L6.5 11.5"/>'),
    ("tick-on", 11, 11, 2, "#FFFFFF", '<path d="M1.5 6L4.2 8.7L9.5 2.5"/>'),
    ("tick-off", 11, 11, 2, "accentText", '<path d="M1.5 6L4.2 8.7L9.5 2.5"/>'),
]

CSS = """/* Written by tools/make_theme.py from the colours of the original app. Edit there. */

.dracula-popup .popup-menu-content {{ background-color: {panel}; padding: 12px; border-radius: 16px; }}
.dracula-content {{ width: 286px; spacing: 12px; color: {text}; }}

/* Header */
.dracula-header {{ height: 112px; border-radius: 12px; background-color: {day}; spacing: 14px; }}
.dracula-header.awake {{ background-color: transparent; background-image: url("art/night.svg"); background-size: 286px 112px; }}
.dracula-picture {{ width: 112px; height: 112px; }}
.dracula-asleep {{ width: 112px; height: 112px; background-image: url("art/asleep.svg"); background-size: 112px 112px; }}
.dracula-awake {{ width: 112px; height: 112px; background-image: url("art/awake.svg"); background-size: 112px 112px; }}
.dracula-header-text {{ spacing: 1px; }}
.dracula-title {{ font-size: 16px; font-weight: bold; color: {text}; }}
.dracula-status {{ font-size: 13px; color: {dayText2}; padding-bottom: 9px; }}
.dracula-header.awake .dracula-title {{ color: #FFFFFF; }}
.dracula-header.awake .dracula-status {{ color: {nightText2}; }}

/* The big switch, which also says On or Off */
.dracula-big-switch {{ width: 76px; height: 34px; border-radius: 17px; padding: 3px; background-color: {bigOff}; }}
.dracula-big-switch:hover {{ background-color: {bigOffHover}; }}
.dracula-big-switch.on {{ background-color: {bigOn}; border: 1px solid rgba(255,255,255,0.38); padding: 2px; }}
.dracula-big-switch.on:hover {{ background-color: {accentHover}; }}
.dracula-big-switch:focus {{ box-shadow: inset 0 0 0 2px rgba(255,255,255,0.7); }}
.dracula-big-knob {{ width: 28px; height: 28px; border-radius: 14px; background-color: #FFFFFF; box-shadow: 0 1px 1px rgba(0,0,0,0.3); }}
.dracula-big-label {{ color: #FFFFFF; font-weight: bold; font-size: 14px; }}

/* The small switches */
.dracula-switch {{ width: 34px; height: 20px; border-radius: 10px; padding: 2px; background-color: {track}; }}
.dracula-switch.on {{ background-color: {accent}; }}
.dracula-switch-knob {{ width: 16px; height: 16px; border-radius: 8px; background-color: #FFFFFF; box-shadow: 0 1px 1px rgba(0,0,0,0.3); }}

/* Messages */
.dracula-lid {{ min-height: 60px; padding: 0 12px; border-radius: 12px; spacing: 12px; background-color: {waitBack};
               border: 2px solid {waitLine}; color: {waitText}; }}
.dracula-lid.ready {{ background-color: {readyBack}; border-width: 0; padding: 2px 14px; color: #FFFFFF; }}
.dracula-lid-title {{ font-size: 14px; font-weight: bold; }}
.dracula-lid-icon {{ width: 44px; height: 36px; background-size: 44px 36px; background-image: url("art/{variant}/lid-wait.svg"); }}
.dracula-lid.ready .dracula-lid-icon {{ background-image: url("art/{variant}/lid-ready.svg"); }}
.dracula-message {{ min-height: 36px; padding: 8px 10px; border-radius: 10px; spacing: 8px; background-color: {control}; }}
.dracula-message.bad {{ background-color: {accentSoft}; }}
.dracula-message-text {{ font-size: 13px; font-weight: 500; }}
.dracula-message-icon {{ width: 18px; height: 18px; background-size: 18px 18px; }}
.dracula-message-icon.timeUp {{ background-image: url("art/{variant}/clock.svg"); }}
.dracula-message-icon.battery {{ background-image: url("art/{variant}/battery.svg"); }}
.dracula-message-icon.hot {{ background-image: url("art/{variant}/heat.svg"); }}
.dracula-message-icon.refused {{ background-image: url("art/{variant}/problem.svg"); }}

/* Times */
.dracula-section {{ spacing: 8px; }}
.dracula-heading {{ font-size: 13px; font-weight: bold; color: {text2}; }}
.dracula-grid-row {{ spacing: 6px; }}
.dracula-time {{ height: 32px; border-radius: 9px; background-color: {control}; color: {text}; font-weight: 500; }}
.dracula-time:hover {{ background-color: {controlHover}; }}
.dracula-time:active {{ background-color: {controlPress}; }}
.dracula-time.selected {{ background-color: transparent; border: 2px solid {accentText}; color: {accentText}; font-weight: bold; }}
.dracula-time.selected:hover {{ background-color: {controlHover}; }}
.dracula-time.selected.awake {{ background-color: {accent}; border-width: 0; color: #FFFFFF; }}
.dracula-time.selected.awake:hover {{ background-color: {accentHover}; }}
.dracula-time.selected.awake:active {{ background-color: {accentPress}; }}
.dracula-time:focus {{ box-shadow: inset 0 0 0 2px {edge}; }}
.dracula-time-box {{ spacing: 4px; }}
.dracula-tick {{ width: 11px; height: 11px; background-size: 11px 11px; background-image: url("art/{variant}/tick-off.svg"); }}
.dracula-time.awake .dracula-tick {{ background-image: url("art/{variant}/tick-on.svg"); }}

.dracula-custom {{ spacing: 8px; }}
.dracula-entry {{ width: 64px; min-height: 0; height: 30px; padding: 0 9px; border-radius: 8px; background-color: {field};
                 color: {text}; border: 1px solid {edge}; box-shadow: none; }}
.dracula-entry:focus {{ border: 2px solid {accentText}; padding: 0 8px; }}
.dracula-entry.custom {{ border: 2px solid {accentText}; padding: 0 8px; font-weight: bold; }}
.dracula-soft {{ width: 58px; height: 30px; border-radius: 8px; background-color: {control}; color: {text}; font-weight: bold; }}
.dracula-soft:hover {{ background-color: {controlHover}; }}
.dracula-soft:active {{ background-color: {controlPress}; }}
.dracula-soft:focus {{ box-shadow: inset 0 0 0 2px {edge}; }}

/* Settings */
.dracula-settings {{ padding: 6px 0; border-top: 1px solid {line}; border-bottom: 1px solid {line}; }}
.dracula-row {{ height: 30px; padding: 0 1px; border-radius: 6px; color: {text}; }}
.dracula-row:focus {{ box-shadow: inset 0 0 0 2px {edge}; }}
.dracula-row-box {{ spacing: 8px; }}
"""


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def main():
    write(ROOT / "icons/dracula-on-symbolic.svg", svg(18, 18, f'<g fill="#bebebe">{MENU_ON}</g>'))
    write(ROOT / "icons/dracula-off-symbolic.svg", svg(18, 18, f'<g fill="#bebebe">{MENU_OFF}</g>'))
    write(ROOT / "art/asleep.svg", svg(112, 112, BOX + LID))
    write(ROOT / "art/awake.svg", svg(112, 112,
          '<defs><clipPath id="c"><path d="M12 0H86A26 26 0 0 1 112 26V86A26 26 0 0 1 86 112H12A12 12 0 0 1 0 100V12A12 12 0 0 1 12 0Z"/></clipPath></defs>'
          f'<g clip-path="url(#c)">{FACE}{OPEN_EYES}</g>'))
    write(ROOT / "art/night.svg", svg(286, 112, NIGHT))

    for i, variant in enumerate(["light", "dark"]):
        colours = {k: v[i] for k, v in THEME.items()}
        for name, w, h, width, role, body in LINES:
            write(ROOT / f"art/{variant}/{name}.svg", line(w, h, width, colours.get(role, role), body))
        colours["bigOffHover"] = ("#5E5968", "#86808F")[i]
        write(ROOT / f"stylesheet-{variant}.css", CSS.format(variant=variant, **colours))
    # Used when GNOME Shell has no colour scheme preference.
    write(ROOT / "stylesheet.css", (ROOT / "stylesheet-dark.css").read_text())


if __name__ == "__main__":
    main()
