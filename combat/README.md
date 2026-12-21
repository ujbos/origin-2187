# ORIGIN 2187 · 02 / Bay 07

Godot 4.8.stable, single-threaded Web export. Use a landscape WebGL2 browser with DecompressionStream. Tap Start or press Enter. Move with stick, arrows or WASD. Hold attack or Space, Shift to dodge, E for pulse. Watch red lanes, counter during recovery. No saves.

Run from combat with the matching editor and Web templates. Copy strings.csv to dialog.txt after edits. Expand the Noto subset if new glyphs are needed.

    godot --headless --editor --quit
    godot --headless -s test.gd
    godot --headless -s active.gd
    mkdir -p ../dist
    godot --headless --export-release Web ../dist/index.html
    python3 -m http.server 8000 --directory ../dist

Fresh exports use a single index.wasm. Published index.html fetches the same bytes via 18 ordered gzip chunks (gzip -9nc index.wasm | split -b 550000 -d - runtime). Use the complete fresh export for local hosting. No JS combat logic.

results.csv records 100 stationary hold trials with different initial delays. active.csv records 30 scripted runs with varying decision intervals. These deterministic scenarios are not human timing data. 6 waves with 2.4 s breaks. Aim for 40–60 s total including breaks.

Original OpenAI-generated city, custom technician, procedural drones and audio. Noto Sans CJK KR subset (OFL.txt). Godot MIT (GODOT.txt), https://godotengine.org/license/
