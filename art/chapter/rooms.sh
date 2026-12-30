#!/bin/zsh
# 每张四幅相邻房间远景，统一同一区域色调。
set -ea
source "$HOME/.config/yagami/imagegen.env"
set +a
typeset -a scenes
scenes=(
"sunset plum and bronze, crimson broken pennants. A: interior of a gatehouse above a drawbridge with giant hanging iron chain loops and one enormous pulley. B: hidden crows nest of tangled old oak beams and black ravens in a tower belfry. C: ruined parapet of a collapsed bridge silhouetted against a black eclipse and gothic castle far away, birds in flight. D: blackened old sentry guardhouse with gothic castle beyond an arch"
"warm amber and midnight plum. A: quiet vaulted candle shrine with hundreds of tiny glowing votives around one empty alcove. B: tall empty cloister colonnade with arched windows looking out on rose garden. C: broken dangling bell rope with a frayed golden end over a reflecting pool. D: bronze lattice grate above a dark well with thin waterfall"
"cold blue fog and blue-black stone with roots. A: a long hanging ladder leading down into a vertical masonry pit. B: massive tunnel arch with river, mist and driftwood tangled against broken bars. C: miners shrine in a decaying plank shed lit by one amber candle, worn chalk drawings. D: forgotten culvert, crystal in slime and abandoned skeleton"
"teal blue water mist and dark iron. A: vaulted water inlet, enormous rusted bars and glittering east gate in distance. B: vertical flooded shaft with broken spiral stairs and heavy chains. C: raised portcullis with an iron bridge and drips. D: enormous east gate with two small turquoise lanterns"
"teal blue water mist and dark iron. A: narrow cascading channels around a submerged wheel. B: ancient bronze winding machinery and gearwheels. C: submerged dungeon ruins with prison bars. D: underwater hidden cave with pearls and submerged broken chests"
"luminous silver lilac and moonlight over still dark water, waterfall droplets. A: tide chapel with a quiet votive candle shrine beside tide marks. B: towering vertical shaft of a ruined fountain with a crescent moon high above. C: tunnel with water pouring down sides, massive stone sentry statues holding long spears frame a distant door. D: huge shut stone church doors with vertical glowing crack"
"deep ocean blue gothic sanctuary, hanging chains. A: ornate baptismal font and hundreds of tiny glowing candles. B: ruined basilica with collapsed statue and shattered arch in watery light. C: ancient standing silver mirror in a ruined chapel. D: sunset light through broken gothic pointed windows with floating golden fragments"
)
for i in {1..7}; do
  out="art/chapter/set$i.png"
  [[ -f "$out" ]] && continue
  uv run --no-project --with openai "$HOME/.codex/skills/.system/imagegen/scripts/image_gen.py" generate --model "$IMAGE_MODEL" --size 1536x1024 --quality high --out "$out" --no-augment --prompt "Exactly four full-bleed rectangular 2D sidescroller game background assets in a clean 2 by 2 grid split at exact center, four equal quadrants each landscape 3:2, zero gutters or borders. NO text, no labels, no UI, no letters, no characters. Masterful gothic fantasy modern pixel art with individually legible pixel clusters, deep layered silhouettes, muted dark shadows, atmospheric cinematic light. Each image is a distant background only, perfectly orthographic flat elevation, no foreground platform, focus landmark at upper middle. A top left B top right C bottom left D bottom right. ${scenes[$i]}" || exit 1
done
