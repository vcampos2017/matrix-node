"""Chatty's Number Board on the panel (chatty/numbers, her records.py): today's numbers
held up against her record book, already cut down to 3 lines of 5 letters by Chatty.

    {"ts": ..., "cards": [{"lines": ["HIGH", "78F", "12DAY"], "arrow": "up", "rec": false}],
     "word": "WARM"}

One card per slide (a record glows gold), then the bottom line ("BOTTM / LINE / WARM")
when the day isn't ordinary. Pure Python, tested on a computer.
"""

STALE = 7200        # seconds: Chatty posts at least every 30 min while readings come in

GOLD = 0xFFB000
CYAN = 0x00C0FF
ORANGE = 0xFF6000
WHITE = 0xC0C0C0
ICON = {"RAIN": "drop", "DRY": "sun", "CO2": "leaf", "ZAPS": "bolt", "NODES": "nodes"}
ARROWS = ("up", "down", "level")


def fresh(body, utc):
    """The numbers message if it's recent enough (or there is no clock to tell yet)."""
    if not isinstance(body, dict):
        return None
    try:
        ts = float(body.get("ts"))
    except (TypeError, ValueError):
        ts = None
    if utc and ts and utc - ts > STALE:
        return None
    return body


def card(item, seconds=5):
    if not isinstance(item, dict):
        return None
    lines = [str(x)[:5] for x in (item.get("lines") or ())][:3]
    if len(lines) < 2:
        return None
    arrow = item.get("arrow")
    icon = ICON.get(lines[0]) or (arrow if arrow in ARROWS else "level")
    color = GOLD if item.get("rec") else (ORANGE if arrow == "up" else CYAN)
    return {"icon": icon, "color": color, "lines": lines,
            "colors": [WHITE, color, color], "scroll": None, "seconds": seconds}


def cards(body, seconds=5):
    """A card per slide, then the bottom line (if there is one)."""
    if not body:
        return []
    out = [c for c in (card(x, seconds) for x in (body.get("cards") or ())[:3]) if c]
    word = str(body.get("word") or "")[:5]
    if out and word:
        out.append({"icon": "heart", "color": GOLD, "lines": ["BOTTM", "LINE", word],
                    "colors": [WHITE, WHITE, GOLD], "scroll": None, "seconds": seconds})
    return out
