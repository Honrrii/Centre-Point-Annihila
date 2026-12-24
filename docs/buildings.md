# Buildings you can enter (The Living Frontier, milestone 3)

Every house in Bellhaven that a person could reach now has a door that opens and a furnished room behind it. Doors keep hours, homes are private, and residents go in and out of them. The one building still shut is the watchtower on its islet.

| | |
| --- | --- |
| ![Mina's cottage at dusk](images/interiors/mina-cottage-dusk.jpg) | ![A waterfront home at dusk](images/interiors/waterfront-home-dusk.jpg) |
| ![The same home inside](images/interiors/waterfront-home-inside.jpg) | ![The upper tavern](images/interiors/upper-tavern.jpg) |
| ![The pawn shop](images/interiors/pawn-shop.jpg) | ![The watermill](images/interiors/watermill-inside.jpg) |

<!-- counts -->
| Area | Buildings | Can be entered | Structures without an inside |
| --- | --- | --- | --- |
| Golden Waterfront | 25 | 25 | wash house, slip hull |
| Artisan Quarter | 18 | 18 | dye yard, bottle kiln, timber store |
| Upper Bellhaven | 31 | 31 | garden walk (2), mirror pool (2) |
| Farmlands | 15 | 15 | field shelter (3) |
| Bellhaven Wilds | 2 | 2 | ruin arch (2), ruin wall (3), ruin tower, cairn ring (2), resting giant, ranger camp (3), lookout (3), stone arch (2), rock spires (4), fallen oak (3), ruin hall (2), glow caps (3), charcoal mound (2) |
| Old village | 16 | 15 | none |
| **All** | **107** | **106 (99%)** | |

| Access | Addresses | Rule |
| --- | --- | --- |
| home | 51 | private: locked by night; by day knock, or walk in once you know them |
| civic | 13 | public in its hours |
| work | 11 | public in its hours |
| shop | 10 | public in its hours |
| store | 8 | public in its hours |
| lodging | 4 | open to callers in its hours |
| open | 4 | no door |
| guard | 3 | public in its hours |
| tavern | 3 | public in its hours |
| vacant | 1 | locked; the key is kept at the council house |
<!-- /counts -->

These tables are written by `pipeline/region/building_report.py` from the files the game loads. Ruins, stalls, shelters, kilns and lookouts have no inside, so they are listed apart and not counted as buildings. The hollow tree and the cave can be entered too, but they are not counted either.

## Try it

Start with `-- --bellhaven` to skip the opening. **E** uses whatever the prompt names.

1. **The old village, from the start.** Walk to the cottage with the striped gable. Mina, Iva, Nell and Jo leave their doors on the latch by day, so it opens without knocking. Try the chest, the lamp beside the door, and "Look closer".
2. **The hill.** Go through the gap in the stone wall west of the lane. The hill was closed off before. Jo's cottage, the spinning room, the watermill, the windmill and the hilltop hall are up there.
3. **The quay.** A gangway now leads to the harbor warehouse.
4. **Waterfront.** Go south. The general store and the pawn shop stand open in their hours. Knock at a home: somebody answers if they are in, and a message says where they are if not.
5. **Night.** Press F12 until after 21:30. Homes refuse you, the inn and the guard rooms do not. Look for lit windows and people in bed.
6. **A key.** At the council house in Upper Bellhaven, take the key to the empty house, then find it at number 25.
7. **Remembering.** Leave a door open and a lamp out, quit, and continue. Both are as you left them.

## How a door decides

| Case | What happens |
| --- | --- |
| Shop, workshop, tavern, hall in its hours | Doors stand folded back. You can close them, and they stay closed |
| The same, out of hours | Shut. Trying the door tells you when it opens. If you are inside at closing time, you can always leave |
| Home by day, stranger | Knock. If an owner is in, they let you in, and you are welcome from then on |
| Home by day, friend | Opens. Anyone you have talked to counts |
| Home by night | Locked until 7:00 |
| Empty house | Locked until you hold its key |
| A resident walking through | It opens for them and closes behind them |

What the player changes is kept in `homes.json` beside the rest of the journey: doors, lamps, chests, candles, keys and who has let you in. A new journey starts with everything shut.

## Finished, and not yet

**Works and is tested:** doors, hours, knocking, the key, lamps, rooms, walking in and out of every one, saving, residents entering, sleeping and leaving, and all 74 chests, which hold things fit for the house they stand in.

**Temporary, or missing:**

- Upstairs floors are shut. Where a full house needs more beds than its room holds, a ladder leads to a bolted hatch, and those residents are out of sight at night.
- Sleepers lie still under a quilt. There is no sleeping animation yet.
- Taking what is in somebody's chest has no consequence yet. The chest says whose it is, and nobody minds.
- Knocking is answered by a line of text. Nobody walks to the door.
- The four neighbors of the old village (Mina, Iva, Nell, Jo) have homes, but their schedules don't bring them indoors yet.
- The taproom in the old village has no keeper. A coin box stands in for one.
- Door and knocking sounds are made in code, and nobody has judged them by ear.

**Proposed, waiting for Honri:** who lives in which old village house; the new uses of formerly empty houses (sail workshop, pawn shop, guest house, map room, music school, painters' studio, spinning room, walkers' cottage); and every note that can be read in a room. They are all in `pipeline/region/households.py`, one entry per address.

## Cost

Same eight views at 12:30 in clear weather, against the version Honri played (`1424fe2`):

| View | Draw calls before | after | Triangles before | after |
| --- | --- | --- | --- | --- |
| Waterfront, middle of the lane | 960 | 974 | 1,176,340 | 1,120,080 |
| Waterfront, looking back north | 640 | 649 | 1,501,191 | 1,337,016 |
| Artisan Quarter | 1,289 | 1,300 | 935,258 | 1,020,676 |
| Upper Bellhaven, lower terrace | 604 | 599 | 1,219,752 | 1,020,290 |
| Upper Bellhaven, upper terrace | 578 | 583 | 1,002,664 | 914,859 |
| Old village lane | 1,487 | 1,518 | 1,318,142 | 1,326,437 |
| Old village plaza | 1,363 | 1,378 | 1,197,314 | 1,240,688 |
| Farmlands | 886 | 886 | 581,198 | 580,846 |

Watching 108 addresses costs about 0.3 ms of processor time five times a second, measured on the 2.1 GHz cloud machine. Video memory rose from 506 to 510 MB in the same views.

A room loads when you are within 34 m and is drawn only while its door is open or you are inside. All of it was measured on a software renderer, so it says how much is drawn, not how fast. **Frame times on a graphics card have not been measured.** Please watch the frame rate in the old village plaza and in the Artisan Quarter around noon, when most doors stand open.

## How it is made

| File | Job |
| --- | --- |
| `pipeline/region/households.py` | One entry per address: title, access, hours, furniture, wall pieces, the note |
| `pipeline/blender/region/household.py` | Makers for about 60 kinds of furniture |
| `pipeline/blender/region/rooms.py` | Lays out each room. Nothing may block a door or window, and after every piece a check confirms that a broad body still reaches everything |
| `pipeline/blender/region/old_village.py` | The space inside the old village's houses |
| `game/world/bellhaven/region/region_interiors.gd` | Doors, access, rooms, what can be handled, saving |
| `pipeline/region/people_plan.py` | Sends residents to their beds, tables and work spots along the paths `rooms.py` found |

Other code can ask `region.interiors` for `is_open(address)`, `trade_at(address)`, `chests()` and `at_point(position)`, and listen to `door_moved`.

**To change a room:** edit its entry in `households.py`, then rebuild from the root:

```
python3 pipeline/blender/region/region_kit.py /tmp/region
cd game && godot --headless --script tools/run_tool.gd -- res://tools/bake_region.gd /tmp/region kit && cd ..
python3 pipeline/region/people_plan.py /tmp/region
python3 pipeline/region/building_report.py
```

`people_plan.py` needs the land's work files in `/tmp/region` (see [greater-bellhaven.md](greater-bellhaven.md)). If a building's doors or size change, rebuild the land too. The old village's outsides are drawn by `pipeline/blender/bellhaven/village_kit.py`.

**Tests:** `tests/run.gd -- interiors [part] [addresses]`, with parts `census`, `rules`, `keep`, `handle`, `folk` and `walks_wf`, `walks_aq`, `walks_up`, `walks_fm`, `walks_ov`. The walks send the player's own body from the street to the farthest place in each room and back. `room_pictures` draws every room.

**Provenance:** every mesh and sound here is original and made in code by the scripts above, with the project's own painted surfaces. No outside assets, no paid credits. Honri's forge picture was used for mood only and is not in the repository.

## Every address

`wf` waterfront, `aq` Artisan Quarter, `up` Upper Bellhaven, `fm` farmlands, `wd` wilds, `ov` old village. Hours are the game's own clock.

<!-- addresses -->
| Address | What | Access | Hours | Lives or works there |
| --- | --- | --- | --- | --- |
| wf5 | Harbor watch house | guard | always |  |
| wf7 | Wenna and Tobin's house | home | 7:00 to 21:30 | Wenna, Tobin, Posy |
| wf8 | Osk and Hilde's house | home | 7:00 to 21:30 | Osk, Hilde, Tuck |
| wf9 | Garrick and Magda's house | home | 7:00 to 21:30 | Garrick, Magda |
| wf10 | Ysolde and Aurel's house | home | 7:00 to 21:30 | Ysolde, Aurel |
| wf11 | Linnet, Jory and Tamsin's house | home | 7:00 to 21:30 | Linnet, Jory, Tamsin |
| wf13 | Harl and Sela's house | home | 7:00 to 21:30 | Harl, Sela, Pim |
| wf14 | Oona and Isolde's house | home | 7:00 to 21:30 | Oona, Isolde |
| wf15 | Dabney and Merrit's house | home | 7:00 to 21:30 | Dabney, Merrit |
| wf16 | Neris, Calder and Ripley's house | home | 7:00 to 21:30 | Neris, Calder, Ripley |
| wf17 | Bettany and Corwin's house | home | 7:00 to 21:30 | Bettany, Corwin |
| wf18 | Sail workshop | work | 8:00 to 16:00 | Linnet |
| wf19 | General store | shop | 7:00 to 15:00 | Barley |
| wf20 | Pawn shop | shop | 8:00 to 16:00 | Bryn |
| wf21 | Thessaly and Brann's house | home | 7:00 to 21:30 | Thessaly, Marlow, Brann |
| wf22 | Sorrel and Alden's house | home | 7:00 to 21:30 | Sorrel, Alden |
| wf23 | Rook and Quill's house | home | 7:00 to 21:30 | Rook, Quill |
| wf24 | Harbor light | work | 6:00 to 22:00 |  |
| aq8 | Vesper, Pip and Ansel's house | home | 7:00 to 21:30 | Vesper, Pip, Ansel |
| aq9 | Sable and Olwen's house | home | 7:00 to 21:30 | Sable, Olwen |
| aq10 | Durra and Hob's house | home | 7:00 to 21:30 | Durra, Hob |
| aq11 | Corin, Fenna and Lupin's house | home | 7:00 to 21:30 | Corin, Fenna, Lupin |
| aq12 | Elspeth, Bram and Wat's house | home | 7:00 to 21:30 | Bram, Elspeth, Wat |
| aq13 | Ambrose, Marigold and Clover's house | home | 7:00 to 21:30 | Ambrose, Marigold, Clover |
| aq14 | Orsolya, Tavish and Ember's house | home | 7:00 to 21:30 | Orsolya, Tavish, Ember |
| aq15 | Ulla, Doran and Bryn's house | home | 7:00 to 21:30 | Ulla, Doran, Bryn |
| aq16 | Idris, Wren, Kestrel and Thane's house | home | 7:00 to 21:30 | Idris, Wren, Kestrel, Thane |
| aq17 | Barley, Ines and Hazel's house | home | 7:00 to 21:30 | Barley, Ines, Hazel |
| up0 | Gate guard room | guard | always | Vigil |
| up1 | Cassian and Liriel's house | home | 7:00 to 21:30 | Cassian, Liriel |
| up2 | Galen's house | home | 7:00 to 21:30 | Galen |
| up3 | The upper tavern | tavern | 9:00 to 23:00 | Petrok |
| up4 | Bastian and Zinnia's house | home | 7:00 to 21:30 | Bastian, Zinnia |
| up5 | Rowan and Fergus's house | home | 7:00 to 21:30 | Rowan, Fergus |
| up6 | Petrok and Anouk's house | home | 7:00 to 21:30 | Petrok, Anouk |
| up7 | Kell's house | home | 7:00 to 21:30 | Kell |
| up8 | City watch house | guard | always |  |
| up9 | Guest house | lodging | 7:00 to 22:00 |  |
| up12 | Clock and curio shop | shop | 8:00 to 16:00 | Tycho |
| up13 | Aldous and Minerve's house | home | 7:00 to 21:30 | Aldous, Minerve |
| up14 | Silas and Elowen's lodgings | home | 7:00 to 21:30 | Silas, Elowen |
| up15 | Ilario and Sorcha's house | home | 7:00 to 21:30 | Ilario, Sorcha |
| up16 | Lysander and Octavia's house | home | 7:00 to 21:30 | Lysander, Octavia |
| up17 | Percival and Rosalind's house | home | 7:00 to 21:30 | Percival, Rosalind |
| up18 | Edda and Joss's house | home | 7:00 to 21:30 | Edda, Joss |
| up19 | Mossby and Juniper's house | home | 7:00 to 21:30 | Mossby, Juniper |
| up20 | Maud and Tycho's house | home | 7:00 to 21:30 | Maud, Tycho |
| up23 | Scholars' lodging | lodging | 7:00 to 22:00 |  |
| up24 | Map room and collection | civic | 9:00 to 17:00 |  |
| up25 | Empty house, to let | vacant | with the key |  |
| up26 | Music school | civic | 9:00 to 19:00 |  |
| up27 | Painters' studio | civic | 9:00 to 17:00 |  |
| fm1 | Hanne, Joren and Annik's farmhouse | home | 7:00 to 21:30 | Hanne, Joren, Annik |
| fm3 | Bruin, Angus and Isla's farmhouse | home | 7:00 to 21:30 | Bruin, Angus, Isla |
| fm4 | Ewan, Nessa and Linden's farmhouse | home | 7:00 to 21:30 | Ewan, Nessa, Linden |
| fm5 | Seed granary | store | 6:00 to 18:00 |  |
| fm8 | Greta and Dorrit's house | home | 7:00 to 21:30 | Greta, Dorrit |
| fm9 | Remy, Coralie and Tansy's house | home | 7:00 to 21:30 | Remy, Coralie, Tansy |
| fm10 | Caspar and Ilka's house | home | 7:00 to 21:30 | Caspar, Ilka |
| fm11 | Haldor, Ragna and Torvi's house | home | 7:00 to 21:30 | Haldor, Ragna, Torvi |
| fm12 | Perrin and Yves's house | home | 7:00 to 21:30 | Perrin, Yves |
| fm14 | Harvest granary | store | 6:00 to 18:00 |  |
| wd0 | The ranger's hut | home | 7:00 to 21:30 | Sylvane, Eamon |
| wd10 | Lorcan and Signe's house | home | 7:00 to 21:30 | Lorcan, Signe |
| ov0 | Mina's cottage | home | 7:00 to 21:30 | Mina |
| ov1 | Iva's cottage | home | 7:00 to 21:30 | Iva |
| ov2 | The old forge | work | 7:00 to 16:00 |  |
| ov3 | The Lake Lane taproom | tavern | 9:00 to 23:00 |  |
| ov4 | Nell's cottage | home | 7:00 to 21:30 | Nell |
| ov5 | Boathouse | store | 5:00 to 21:00 |  |
| ov6 | Jo's cottage | home | 7:00 to 21:30 | Jo |
| ov7 | Walkers' cottage | lodging | 7:00 to 22:00 |  |
| ov8 | Hillside spinning room | work | 8:00 to 17:00 |  |
| ov9 | Watermill | work | 6:00 to 18:00 |  |
| ov10 | Hill windmill | work | 6:00 to 17:00 |  |
| ov11 | Field hands' house | lodging | 6:00 to 22:00 |  |
| ov12 | Village barn | store | 5:00 to 20:00 |  |
| ov13 | The hilltop hall | civic | always |  |
| ov14 | Harbor warehouse | store | 5:00 to 21:00 |  |
| wf0 | Fish market hall | open | always | Isolde |
| wf1 | Harbor office | civic | 8:00 to 17:00 | Wenna |
| wf2 | The waterfront inn | tavern | always | Finch |
| wf3 | Chandlery | shop | 8:00 to 17:00 | Tobin |
| wf4 | Smokehouse | work | 6:00 to 14:00 | Brann |
| wf6 | Net loft | open | 7:00 to 15:00 | Sela |
| wf12 | Boat shed | work | 6:00 to 18:00 | Garrick |
| aq0 | Smithy | shop | 7:00 to 16:00 | Durra, Bram |
| aq1 | Carpenter's workshop | work | 7:00 to 16:00 | Corin, Thane |
| aq2 | Guildhall | civic | 7:00 to 20:00 | Cobble |
| aq3 | Tailor | shop | 8:00 to 17:00 | Elspeth, Ines |
| aq4 | Bakery | shop | 4:00 to 14:00 | Fenna, Sable |
| aq5 | Alchemist | shop | 9:00 to 18:00 | Vesper, Pip |
| aq6 | Jeweler | shop | 9:00 to 17:00 | Orsolya, Ember |
| aq7 | Leatherworker | shop | 8:00 to 17:00 | Ambrose |
| up10 | Library | civic | 8:00 to 20:00 | Aldous |
| up11 | Concert hall | civic | 10:00 to 23:00 | Lysander, Octavia |
| up21 | Academy | civic | 8:00 to 19:00 | Minerve, Silas, Elowen, Ilario |
| up22 | Council house | civic | 9:00 to 18:00 |  |
| up28 | The great bell | civic | always |  |
| fm0 | Dairy barn | store | 5:00 to 19:00 | Joren |
| fm2 | Upper barn | store | 5:00 to 19:00 |  |
| fm13 | Orchard barn | store | 5:00 to 19:00 |  |
| fm6 | Isla's windmill | work | 6:00 to 17:00 | Isla |
| fm7 | Haldor's windmill | work | 6:00 to 17:00 | Haldor |
| wd6 | Hollow tree | open | always |  |
| wd7 | Cave | open | always |  |
| up29 | West glasshouse | civic | 6:00 to 20:00 |  |
| up30 | East glasshouse | civic | 6:00 to 20:00 |  |
<!-- /addresses -->
