# Centre Point Annihila • Art Bible

**Draft 0.1 for Henry’s review** · [Project vision](PROJECT_VISION.md) · [Petra’s workflow](AGENTS.md) · [Claude’s workflow](CLAUDE.md)

## What belongs in Annihila?

Imagine the player sees a creature disappear behind a wall. Two hooked ears rise above the stones. The player should recognize the pika before seeing its face. Approach the same wall from the other side and the painted fur, worn metal and warm pendant reward a closer look.

Use the silhouette and prop readability of League of Legends and the landscape composition of World of Warcraft as points of reference. Design original creatures, architecture and ornament around Annihila’s own stories.

## Bellgrove • first visual study

These three concept paintings are the starting references. Bellgrove is a visual study pending placement in the lore. Bellhaven in [the campaign atlas](lore.js) remains a separate setting.

| Painting | What to carry into 3D | What can simplify first |
| --- | --- | --- |
| Bellgrove Pika, Keeper of Bells | Wide hooked ears, lifted chin, cream cheek fans, planted paws, red petal collar and hanging amber drop | Fine whiskers, tiny leaf veins, individual strands |
| Golden Bellflower Roadside Shrine | Heavy stone foot, curling teal stalk, gold bands, split flower canopy and suspended light | Small chips and secondary blossoms |
| Bellgrove Sanctuary Beneath Giant Bellflowers | Nearby flowers frame a winding path toward a huge tree. The bridge carries the eye into the cool valley beyond. | Distant flower clusters and masonry seams |

The collar, canopy and giant blossoms repeat one local idea at three scales. A curved red shell protects a warm light. In a new Bellgrove design, choose where the motif serves a purpose. A traveler might shelter beneath the petals of a waystation. A plain fence beside it gives the eye somewhere to rest.

![Seven proposed Bellgrove paint swatches with sRGB hex values](art/bellgrove-palette.svg)

These are suggested starting colors for Krita, visually estimated from the paintings. Deep leaf and jade anchor the cool forms. Petal red and coral draw attention. Cream separates the face from the ears. Plum keeps the underside colorful. Reserve peak amber brightness for the smallest focal area. Test the painted colors under neutral light before tuning emission.

## Drawing and modeling

- **Creatures.** Start with a solid black shape. For the pika, preserve the gaps around both ear tips and between the legs. Build the cheek fur as overlapping wedges. Keep the brow low enough to preserve its determined expression.
- **People.** Start with occupation, posture and one recognizable tool. A proposed Bellhaven net mender could carry a broad coil of rope on one hip. Check the silhouette alongside a fisher before adding embroidery.
- **Buildings.** Show how the structure stands and how people enter it. In Bellgrove, try low stone supports, curved roof edges and a single bright entrance. Preserve open space behind the entrance silhouette.
- **Terrain.** Group rocks and foliage into broad masses. Use contrast at turns in the path. Soften distant edges and shift shadows toward the surrounding air color. Keep enough plain ground for feet, clues and hazards to read.

## Surface and light

| Material | Paint in Krita | Check in motion |
| --- | --- | --- |
| Fur | Broad color changes along the growth direction, broken tips at the outline | Clumps hold together as the head turns |
| Petals | Deep folds, warm thin edges, a few tapered veins | Overlapping layers separate in shade |
| Metal | Restrained gold midtones, darker recesses | A moving highlight describes the bevel without a second painted glare |
| Stone | Large planes and selective edge wear | Chips stay quiet at walking distance |
| Amber | Bright core and saturated rim | The drop keeps its outline with bloom off |

Keep directional shadows on a separate layer for concept presentation. Rotate the light around the exported asset to catch painted shadows that fight scene lighting. At dusk let warm lamps guide the route. Avoid brightening every flower equally.

## Movement and effects

Prototype a listening pose. One ear turns toward a sound, the head follows, then the pendant swings and settles. Keep the paws planted during the turn. Check that the pendant clears the chest. This is an animation proposal and implies no new ability.

For the proposed Bellhaven market, distinguish the Tintinnel’s brass thread from ordinary decoration through a traveling pulse and a continuous visible line. Test it against wet planks in grayscale with audio muted. Keep decorative particles away from the clue.

## First review • one pika, one shrine, one bend in the path

1. **Petra** prepares a Krita color study and a Blender blockout. Place the pika beside the shrine, then move it in front of the stalk to test overlap. Use a player proxy for scale.
2. **Claude** imports one representative asset after engine selection. Record scale, camera settings, lighting and any material changes. Agree on budgets after measuring the scene on target hardware.
3. **Henry** reviews the approach, side view and close-up. Can you identify the creature from its ears? Does the shrine frame the path? Can you distinguish the pendant from the lamp in shade?
4. Capture the same view in color, grayscale and silhouette. If the creature disappears, adjust spacing, pose or value separation before adding detail. Label concept, Blender and runtime captures separately.

Record approvals here with the date, reference revision, scope and reason. Until reviewed, keep the study separate from approved game lore and production budgets. See the linked workflows for source files, rights and handoff requirements.

## Open visual decisions

- **Regional range.** Proposed default is a shared painterly finish with regional shape languages. A colder region could use vertical stone silhouettes and pale reflected light.
- **Camera.** Compare a shoulder-height approach with an elevated view before locking proportions. From above, check whether the ears hide the face and whether the canopy hides the path.
- **Tripo comparison.** The paintings were reviewed for this draft. The mesh remains unverified. Compare matched front, three-quarter, side and rear views with the concept before choosing a production reference. Treat unseen surfaces as design proposals.
