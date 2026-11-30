# Arka plan resimleri / Background art credits

Pixel-art parallax backgrounds by **CraftPix.net 2D Game Assets**, from OpenGameArt.org,
licensed **OGA-BY 3.0** (https://opengameart.org/content/oga-by-30-faq — free to use, modify and
redistribute, including commercially, as long as the author is credited).

| Folder | Used in | Source | Layers used (file in the original zip) |
|---|---|---|---|
| `forest/` | Level 1 | [Mountain River Landscape Pixel Game Background](https://opengameart.org/content/mountain-river-landscape-pixel-game-background) | sky = `Plan 4`, clouds = `Plan 3`, mountains = `Plan 2`, hills = `Plan 1` |
| `mountain/` | Level 2 | [Winter Pixel Art Background With Mountain](https://opengameart.org/content/winter-pixel-art-background-with-mountain) | sky = `Plan 5`, clouds = `Plan 4`, peak = `Plan 3`, slope = `Plan 2` |

The layers are the unmodified 576x324 PNGs; the game draws them at 2x with nearest-neighbour
filtering (see `scripts/effects/parallax_backdrop.gd`).
