# ORIGIN 2187 · 03 / Bay 07

Godot 4.8.stable, single-threaded Web export. Use a landscape WebGL2 browser with DecompressionStream. Tap Start or press Enter. Move with stick, arrows or WASD. Hold attack or Space, Shift to dodge, E for pulse. Watch red lanes, counter during recovery. No saves.

Run from combat with the matching editor and Web templates. Keep strings.csv as raw CSV using its keep import setting. Expand the Noto subset if new glyphs are needed.

    godot --headless --editor --quit
    godot --headless -s test.gd
    godot --headless -s active.gd
    godot --headless -s regression.gd
    mkdir -p ../dist
    godot --headless --export-release Web ../dist/index.html
    python3 -m http.server 8000 --directory ../dist

Fresh exports use a single index.wasm. Published index.html fetches the same bytes via 18 ordered gzip chunks (gzip -9nc index.wasm | split -b 550000 -d - runtime). Use the complete fresh export for local hosting. No JS combat logic.

results.csv records 100 stationary hold trials with different initial delays. active.csv records 30 scripted runs with varying decision intervals. These deterministic scenarios are not human timing data. 6 waves with 1.2 s breaks. Aim for 40–60 s total including breaks.

Original OpenAI-generated city, custom technician, procedural drones and audio. Noto Sans CJK KR subset (OFL.txt). Godot MIT (GODOT.txt), https://godotengine.org/license/

Parts drop on kills 1 and 3. Approach the mint diamond and tap Parts. Tap a part in the desired column to move or toggle it. One module per slot. Coil grants +25% baton damage or +15% pulse radius. Lens grants +10% damage or +35% radius. Damage rounds per hit. Retry resets inventory. Tests use a fixed physics step. See ../review.txt for raw results.
