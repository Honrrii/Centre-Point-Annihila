# Bellhaven style guide

The rules Greater Bellhaven was built to, written so the next district can be built the same way. They come from Honri's reference sheets and concept paintings, and from what held up in the engine.

**In one line:** hand-painted shapes with clear outlines, warm light against cool shade, and detail gathered where people live.

## Not this

Photographic realism, plain low-poly, the same house in rows, full saturation everywhere, heavy bloom, or simple cartoon shapes.

## Three sizes of detail

1. **Big shape.** A building reads as itself in silhouette at 100 m: the market hall's long roof with its little bell cote, the mill's sails, the domes of the upper city.
2. **Middle shapes.** Eaves, braces, arcades, awnings, chimneys, stairs. Each building has at least one that nothing beside it has.
3. **Small things.** Goods, pots, lanterns, moss, worn steps. Put these at doors, counters and seats, and leave the space between them quiet.

## Colour

| Where | Main | Accent |
| --- | --- | --- |
| Old Bellhaven | grey rubble, cream plaster, brown shake | teal and ochre boards |
| Golden Waterfront | weathered blue and teal boards, cream walls | red doors, striped awnings, brass lamps |
| Artisan Quarter | grey stone arcades, ochre plaster | each workshop's own cloth and sign |
| Upper Bellhaven | pale ashlar and flagstone, green glazed tile | gold domes, blue banners |
| Farmlands | thatch, straw yellow, dark timber | red barn doors, sunflowers |
| Wilds | bark, fern green, gold and ember leaves | crystals and glowing flowers, a few at a time |

One strong accent in a view is enough. Shade leans blue-violet, light leans honey. Black is never used; the darkest seam is warm ink.

## Materials

Every building and prop shares one material with 24 painted surfaces (`pipeline/textures/paint_surfaces.py`). Colour differences come from vertex tint, not new textures. A model may ask for a new surface only if at least three others will use it. Moss gathers on what faces up, and grime where walls meet the ground. Rain darkens and brightens the same materials; nothing has a separate wet version.

## Buildings

- **They fit everyone.** Doors 1.7 by 2.8 m (grand doors 2.4 by 3.6 m), ceilings 3.3 m, lanes 3.6 m, indoor aisles 1.3 m. Counters come in 0.72 and 1.05 m, seats in 0.32, 0.46 and 0.52 m with a gap for tails. Ramps stay under 14 degrees. The numbers live in `FIT` in `pipeline/region/plan.py`.
- **An open door is a promise.** A building that can be entered has its door standing open and its name ends in `_o`. One that can't has a shut door, and no light spilling from the doorway.
- **Built from modules.** Walls, frames, roofs, windows, stairs and shopfronts in `pipeline/blender/region/modules.py`. A new building is a page of placement, not a new model from nothing.
- **Never two alike side by side.** Turn it, tint it, or use another plan.
- **Sills are ramps.** A person's foot must never meet a step higher than a few centimetres without a slope.

## Land and plants

Plants follow reasons: willows and reeds near water, pines up high and in the cold, birch at the edge of woods, hedges along lanes, nothing on roads, doorsteps, bridges or pasture. Leaves are cards painted as clumps, and trees keep their outline at a distance. Autumn gold and red is used in patches between greens, never as a wash.

## Light and weather

`hours.gd` is the only lighting system. Late afternoon is the hero hour. Night stays readable: blue moonlight, with warm pools from lamps leading along the streets. Indoors is lit by its own lamps, dimmer and warmer than outside. Fog and rain close the view and lower contrast; they don't turn it grey.

## People

Characters come from the people kit (`game/npc/people/`). Trade decides clothes, species decides body, and neither decides personality. Town constructs stand 2 to 3 m; huge ones belong to the open wilds. Faces and hands get the detail, and cloth stays in large folds.

## Composition

Each street ends in something worth walking to. From anywhere outdoors at least one landmark shows: the great bell, the windmills, the bridge or the sky ring. Frame far with near (an awning, a branch, an arch) and leave the middle open.

## Names and files

- Building kit pieces: `kind_letter` (`house_c`), `_o` if it opens. The baker adds `__far` for the distant version and `__in` for the furnished inside.
- Anything over about 90 m away uses the far version. A new piece needs one, and `region_kit.py` makes it.
- Collision is a few boxes and ramps per piece, written in the kit script beside the shape. No mesh collision on buildings.
- One script makes each asset, with a fixed seed.
