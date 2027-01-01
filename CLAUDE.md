# Matrix node: notes for coding sessions

- Owner: Vincent (GitHub vcampos2017). Part of the Chatty node network (main repo
  vcampos2017/chatty-node: read its CLAUDE.md for the MQTT topics and the network's rules).
- Hardware: Adafruit Matrix Portal M4 (SAMD51 + ESP32 WiFi co-processor, LIS3DH, UP/DOWN
  buttons) driving a 64x32 HUB75 panel that stands on its side (32 wide x 64 tall).
- Install: Vincent copies the files in `CIRCUITPY/` to the board's CIRCUITPY drive over USB
  (Mu editor / Finder on a Mac, or a Windows PC). Give plain copy steps. Libraries must come
  from the Adafruit bundle that matches the board's CircuitPython major version.
- Started from Adafruit's Moon Phase Clock (Phil Burgess, MIT): keep that notice; never ship
  its startup splash images. The board keeps its own `fonts/` and `moon/` folders.
- Privacy: no WiFi names, real addresses, location or time zone of the owner in code, docs,
  tests, commits or PRs. Settings live in `secrets.py` on the board only (placeholders in
  `secrets_example.py`).
- Read-only node: it listens to Chatty's news and posts its own heartbeat
  (`chatty/nodes/matrix/status`, last will offline) and moon data; it never sends commands.
- RAM is small (192 KB): keep modules split (CircuitPython compiles each file in RAM), avoid
  big strings and lists, use `time.monotonic_ns()` (floats lose precision after days).
- Files: `chatty_matrix.py` app, `chatty_library.py` (mixin: the card rotation, tides),
  `chatty_screen.py` display, `chatty_panels.py` (roll call, bolt/ripple, sunrise picture,
  WiFi bars), `chatty_net.py` WiFi + MQTT, `chatty_news.py` / `chatty_cards.py` /
  `chatty_tide.py` / `chatty_moon.py` / `chatty_clock.py` / `chatty_hub.py` pure Python
  (tested on a computer), `chatty_art.py` icons, `chatty_bits.py` helpers. Keep each file
  under about 15 KB (the board compiles each one in RAM).
- Card library (2026-11-18): `cards` in secrets.py = order + seconds (clock, news, tide,
  greenhouse, roll, sun); empty cards are skipped; a Tornado Warning beats everything. No web
  requests on the board (2026-11-18: adafruit_requests + HTTPS left too little RAM for MQTT):
  Chatty fetches NOAA tides (chatty-node `node_feed.py`, CHATTY_TIDE_STATION in her env)
  and posts retained `chatty/tides`, plus `chatty/clock` every minute for when the ESP32's
  time server doesn't answer. Startup prints free memory.
- Tests: `python3 tests/test_matrix_node.py` (stand-ins in `sim/`, no packages). Pictures:
  `python3 scripts/preview_matrix.py out [fonts_dir]` (needs Pillow).
- Memory (2026-11-19): with the card library the board had only ~9 KB free before WiFi
  (3.8 KB after), so MQTT couldn't connect. Trimmed: panel at 4 bit planes, bitmap_label
  (one bitmap per line, not a tile per letter), rgbmatrix direct, one 6x10 font object,
  "rotation" in secrets.py skips the accelerometer (its library is unloaded after use),
  failed MQTT tries close their socket. Startup prints free memory at each stage.
- Precompiled (2026-11-19, Vincent OK'd): `CIRCUITPY_MPY/` = code.py + chatty_*.mpy built
  with Adafruit's mpy-cross 10.3.2 (`bash scripts/build_mpy.sh <mpy-cross>`); Vincent copies
  that folder, not the .py files (a .py on the board wins over the .mpy). Rebuild after any
  .py change: a test compares `CIRCUITPY_MPY/sources.txt` with the sources.
- Text (2026-11-19): fonts + adafruit_display_text took ~48 KB on the board, so
  `chatty_text.py` replaced them: digits for the clock from helvB12/helvR10.bdf (only
  DIGITS), card/roll text in terminalio.FONT (in flash, no RAM), moonrise arrows drawn.
  Label keeps display_text's API (.text/.x/.y/.color/.bounding_box; y = middle of line).
- CO2 (2026-11-21): when the greenhouse node has its SCD-40, the greenhouse card is followed by a
  CO2 card ("CO2 / 640 / PPM", orange with LOW/HIGH) in the same slot; no new setting needed.
- Red night glow (2026-11-22, with chatty-node's night_red.py): at night (`night_start`/`night_end`)
  `chatty_bits.dim()` gives shades of red while `chatty_bits.RED[0]` is on, so every dimmed color
  turns red. The moon BMP (shown from flash, can't be tinted) is read at night by
  `chatty_redmoon.py` into a 16-shade red Bitmap (32x32 = 512 bytes; imported only once night comes,
  about 2 KB in all; falls back to the normal moon and prints "Red moon:" if the file can't be read). A Tornado Warning turns it
  off (full color). `night_red` in secrets.py (default True). Preview: `night-red-*` pictures.
- Trends card (2026-11-23, with chatty-node's trends.py): `chatty_trend.py` reads retained `chatty/trends`
  (older than 30 min = skipped): "1009 / MB / DROP" (arrow down/up/level; FAST! red, DROP orange, RISE cyan,
  STEDY green) and, when the greenhouse moved 5+ F in 2 h or Chatty has a frost / cold-snap heads-up,
  "41F / -6F / FROST". Card name `trend` in the `cards` line (in DEFAULT after greenhouse); Chatty's heads-ups
  also join the news round. Colors go through dim(), so it glows red at night like everything else.
- Long runs (2026-11-30): a failed MQTT try before its client existed no longer crashes into a
  retry every frame (backoff is set before each try); a WiFi drop closes the old MQTT socket (the
  ESP32 has only a few); 6 rounds without Chatty reset the WiFi chip; 100 out-of-memory frames in a
  row restart the board; labels redraw into the same bitmap when the size is unchanged (less heap
  churn); the roll call keeps at most 12 names. Optional `ssid2`/`password2` (and 3) in secrets.py:
  2 failed joins move to the next WiFi, and after 3 rounds without Chatty it switches to the saved
  WiFi her `chatty/hub` note names ("wifi", kept in nvm).
- Number Board card (2026-12-31, with chatty-node's records.py `Sharer`): `chatty_numbers.py` reads retained
  `chatty/numbers` (older than 2 h = skipped): Chatty already cuts each slide to 3 lines of 5 letters
  ("HIGH / 78F / 12DAY"; a record glows gold, "REC!"), then "BOTTM / LINE / WARM" when the day isn't ordinary.
  Card name `numbers` in the `cards` line (in DEFAULT after trend). Preview: `numbers-*` pictures.
- Windows update script (2027-01-01): `scripts/update_board.cmd` (double-click on the Dell) finds the
  CIRCUITPY drive by label, robocopies code.py + chatty_*.mpy that differ (/FFT /DST, no /MIR: secrets.py,
  lib, fonts, moon untouched), offers to delete chatty_*.py that would beat a new .mpy. Keep CRLF
  (`.gitattributes` `*.cmd -text`; a test checks). Then RESET once.
