# Prismwild (working title): foundation design

Scope of this round: the basics only. No story. Names of places, heroes and enemies are placeholders.

## Interpretation
- **Genshin-like, light**: third-person 3D exploration (run, sprint, climb, glide, swim on one stamina pool),
  real-time combat with a switchable party, elements that react with each other. All content is original.
- **Colour cycling**: every surface stores a *palette index*, not a colour. One 256-entry palette is rewritten
  on the CPU about 20 times a second; rotating ranges animate water, lava, crystals, fire and magic, and
  keyframed entries drive day and night. This costs a 2 KB texture upload, whatever is on screen.
- **Design assets**: original low-poly models, UI and audio, produced by scripts in `tools/` and saved
  as normal Godot resources, so any of them can be replaced by hand-made art later.

## Alternatives considered
1. Third-party CC0 packs: more professional animation, but textures bypass the palette and look less unified.
2. 2D or 2.5D: cheapest, but loses climbing and gliding, which carry the exploration.
3. **Chosen**: palette-indexed low-poly 3D, no texture sampling on most surfaces.

## Budgets (Low preset)
At most 250 draw calls including about 100 for the HUD, and 100k triangles in view. No real-time shadows or
post-processing. Internal resolution starts at 70% and drops to 45% if the frame rate falls.

Measured on this PC (Intel UHD 620, 1280x720, frame cap off): Low 163-206 fps, High 119-141 fps.
No phone has been tested yet, so phone performance is unknown.

## Units
| Unit | Job |
|---|---|
| `scripts/pal.gd` | Names and base colours of palette entries, cycling ranges |
| `scripts/palette.gd` | Rotates ranges, blends day and night, uploads the palette |
| `scripts/layout.gd` | Shape of the island and positions of points of interest |
| `tools/bake.gd` | Builds models, terrain and scatter into `assets/` |
| `scripts/player.gd` | Movement states, stamina, combat, party |
| `scripts/puppet.gd` | Procedural animation of the hero skeleton |
| `scripts/avatar.gd` | The player's own hero: options on offer, cleaning of saved values, palette entries |
| `scripts/enemy.gd` | Enemy behaviour, aura and damage |
| `scripts/elements.gd` | Element and reaction rules (pure logic, tested) |
| `scripts/fx.gd` | Pooled effects and damage numbers |
| `scripts/hud.gd` | HUD, touch controls, menus |
| `scripts/game.gd` | Settings, quality presets, adaptive resolution, saving |

## Checks
`tests/test_game.gd` drives the real scene: climb, glide, swim, combos, reactions, party, respawn, save.
