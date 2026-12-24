# Weapons, loot and merchants

The second milestone of The Living Frontier, 23 December 2026: fight, take what falls, sell it, buy or mend something better, fight again. Names, histories, origins, prices and hiding places are proposals until Honri agrees. Numbers are first guesses, tuned by scripted play and not yet by hand.

Every weapon with its figures, history and where it is found: [armory-catalog.md](armory-catalog.md).

## Try it

1. Launch with `-- --bellhaven`, or start a journey. You carry four plain weapons and 25 coins.
2. Press **I**. Pick a weapon to see it turn beside its figures, compared with the one in hand. Hang four on the belt, keys **2** to **5**.
3. Find Durra at the smithy in the Artisan Quarter, stand close and press **B**. Look at Buy, Sell and Mend. A sword of the Crossing asks for skill you don't have yet and says so.
4. Press **Esc**, then **Go to the edge of the wilds**. Beat the thieves in the roofless hall (**F** to fight). Each leaves a bundle. Press **E** at it.
5. Walk on to the old tower. The chest there holds more, once.
6. Go back to Durra. Sell what you took. Sell two of one thing and watch the second fetch less. Mend what is worn.
7. Buy a bow from Sylvane and arrows from Barley or Sylvane. **F** aims, the usual attack buttons loose a light or a heavy shot.
8. Quit, start again, choose Continue. Purse, pack, wear, opened chests and shelves should be as you left them.

Worth trying to break: a full pack (40 kg), a keeper with an empty purse, Return to saved moment after opening a chest, selling the weapon in your hand, using a weapon until it breaks.

## What there is

- **57 new weapons and shields in 22 families**, and the four plain ones. Each has its own shape and figures; none is a recolor. 10 say why they can't be improved.
- **102 goods**: food, hides, materials, remains, gems, construct parts, curios, remedies, arrows and bolts.
- **30 loot tables** with sure and chance parts. Rare pieces that are one of a kind come once in a journey.
- **12 finds** in the wilds, at places the region already hides.
- **17 keepers** who trade. Farmers, bakers and fishers sell what is on their counter that day.
- Eight new skills for the new families. No people starts better with any of them.

The Bag of Infinity is not in any table or shop, and a check keeps it that way.

## Merchants

| Keeper | Trade | Buys | Mends | Purse | Weapons always | Now and then |
| --- | --- | --- | --- | --- | --- | --- |
| Durra | Smithy | weapons, materials, construct parts | smith, bonework | 420 | 10 | 4 |
| Hob | Metal stall | weapons, materials | no | 120 | 3 | 2 |
| Bryn | Pawn shop | weapons, gems, curios, materials, wares, remains, construct parts | no | 260 | 0 | 8 |
| Barley | General store | food, wares, arrows and bolts, materials, curios | no | 150 | 3 | 1 |
| Tobin | Harbor supplies | wares, curios, arrows and bolts, weapons | no | 180 | 4 | 4 |
| Sylvane | Ranger | hides, arrows and bolts, weapons, food | no | 140 | 2 | 3 |
| Eamon | Forester | hides, materials, arrows and bolts | no | 110 | 2 | 2 |
| Corin | Carpenter | materials, wares | carpenter | 160 | 4 | 4 |
| Ambrose | Leatherworker | hides, materials | leather | 170 | 1 | 2 |
| Vesper | Alchemist | remains, gems, remedies | no | 210 | 1 | 2 |
| Orsolya | Jeweler | gems | jeweler | 380 | 0 | 2 |
| Elspeth | Tailor | hides, remains | no | 120 | 0 | 0 |
| Hilde | Inn | food | no | 140 | 0 | 0 |
| Petrok | Upper tavern | food | no | 160 | 0 | 0 |
| Tycho | Clocks and curiosities | construct parts, curios, gems | no | 300 | 0 | 1 |
| Ulla | Stonemason | construct parts | mason | 130 | 0 | 0 |
| Edda | Bell warden | nothing | no | 60 | 0 | 2 |

**Works:** browsing, inspecting, buying, selling, comparing, skill needs, mending by the right craft, a purse that runs out, shelves filled each morning, less paid for a glut, and buying back for six days. Keepers give 45% of a thing's worth, Bryn a little more. No keeper pays more for a thing than another sells it for.

**Only prepared, not working:** a region's own prices, reputation, supply cut off by closed roads. All will go through one function, `Shop._index`. Today it holds only the keeper's rank and, for counter goods, how short the day's supply is.

**Not made:** improving a weapon. The catalog records which may be improved; no artisan does it yet. The Bell Warden buys nothing on purpose.

## No getting rich by loading

What a chest or a foe holds is decided by the journey's own seed and the place, not by the moment it is opened. Purse, pack, wear, opened chests and shelves are written as they change and don't go back with "Return to saved moment". A sale either happens whole or not at all. Bundles left lying last five days, forty at most.

## Provenance

| Piece | Made how | State |
| --- | --- | --- |
| Weapons, shields, arrows | Original shapes built in code (`game/combat/weapon_shapes.gd`), 90 to 1,192 triangles, painted from the project's own prop sheet | Final design unless Honri wants a sculpted version |
| Chest, satchel, cairn, bundle | Original, in code (`game/items/loot_shapes.gd`) | Bundle and cairn are plain and could be replaced |
| Fighting movements | Original, built by `game/tools/combat/` | First version |
| Spell sparks and orbs | Original, in code | Temporary |
| Sounds | Made in code | Temporary |
| Goods | Text only, no 3D picture | Unfinished |

Nothing was downloaded or bought, and no outside license applies. Honri's weapon reference sheet guided the range of families; no design on it was copied.

## Cost

Processor time on a four-core machine without a graphics card. **This is not a frame rate**; that needs Honri's laptop.

| What | Median | Worst |
| --- | --- | --- |
| Shaping a weapon the first time it is seen | 2.6 ms | 6.5 ms |
| Every time after | 0.002 ms | 0.007 ms |
| Looking for chests and bundles, twice a second | 0.01 ms | 5.9 ms when one appears |
| Filling the pack screen with 44 weapons | 10 ms | 17 ms |
| Working out a keeper's shelf | 0.09 ms | 1.3 ms |
| Saving | 0.08 ms | 0.2 ms |

A chest is 554 triangles in two pieces and a satchel 284. Only those within 60 m exist. Measure again with `godot --headless --fixed-fps 60 --script tests/run.gd -- armory cost`.

## Checks

`godot --headless --fixed-fps 60 --script tests/run.gd -- armory [part]`, with parts `records pack loot trade wield shots panels finds loop`. The last one plays the whole loop: beat a foe, take the bundle, sell, buy, wield, mend, and load it all again. Nobody has played any of this by hand.

## Known limits

- Arrows can't be picked up again.
- No gamepad button opens the pack or a shop.
- Weapons appear in the hand; there are no sheaths.
- The placeholder four-legged body can't hold weapons.
- Chests inside houses come with the buildings part of the mission.

## Where things are

| File | What |
| --- | --- |
| `game/items/weapons.json`, `goods.json`, `loot.json`, `merchants.json` | The rows. Tune here, then run `tools/armory_catalog.gd` |
| `game/items/arsenal.gd` | What an item does; rolling loot |
| `game/items/belongings.gd` | Purse, pack, belt, wear, opened chests; saved in `belongings.json` |
| `game/items/loot_chest.gd`, `spoils.gd` | Containers; what lies in the wilds |
| `game/trade/` | Shops and screens |
| `game/combat/shot.gd` | Arrows, bolts and spells |
