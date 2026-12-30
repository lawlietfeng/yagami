#!/bin/zsh
set -ea
source "$HOME/.config/yagami/imagegen.env"
set +a
out=art/chapter/props.png
[[ ! -f "$out" ]] || exit 0
uv run --no-project --with openai "$HOME/.codex/skills/.system/imagegen/scripts/image_gen.py" generate --model "$IMAGE_MODEL" --size 1536x1024 --quality high --out "$out" --no-augment --prompt "2D modern pixel art gothic side-view game prop sprite sheet. Exactly 4 columns and 2 rows on a flat pure bright magenta #ff00ff background, NO floor shadow, no gradient, no dividers, absolutely no text, no labels. Eight fully isolated objects in 8 equal cells, centered with margin, front elevation only. Top row left to right: 1 tall stone pointed arch housing an old silver full length standing mirror filled with dark blue stars, 2 gothic bronze teleport arch with small blue crystals and black void inside, 3 ornate stone altar with lit candles, 4 small apothecary supply kiosk wooden counter with canopy and potions, no people. Bottom row: 1 long horizontal dark blue stone sarcophagus with gilded ornament facing sideways perfectly flat level top for platform, 2 gothic stone pillar with gold trim, 3 same pillar broken and cracked, 4 mechanical bronze and iron winch with a red lever. Rich muted warm gold lighting, crisp blocky pixel clusters. Each of the 8 objects is entirely visible."
