# Constructs and wildlife of the Living Frontier

23 December 2026. Sections VI and VII of the mission. Every name, place and reason here is a proposal until Honri agrees. None of it is canon. The lands beyond Bellhaven are in [unfolding-world-creatures.md](unfolding-world-creatures.md).

## Try it

1. Start a journey, or launch with `-- --bellhaven`, then **Esc**, **Go to the edge of the wilds**.
2. Follow the giants' path west to the clearing at (-430, 46). The **stone warden** walks a ring there. Stand in front of it: it stops, and waits for you.
3. Go to (-258, -15), in the maples by the old tower. What looks like a ruin is the **old gate**. Stand within 15 m for three seconds. Walk away and it lies down again after about a quarter of a minute.
4. Be near (-317, -26) when the hour changes. The **bell keeper** rings it.
5. Walk slowly toward the deer at (-466, 214), then run at them. They notice a standing person at half the distance, a runner at one and a half times.
6. Wade into the pond at (-346, -124): trout part around you, a heron leaves, frogs go under. Come back after 8 PM for fireflies, and to the glowing caps at (-440, -200) for moths.
7. To fight: boar at (-398, 112), rakes at (-498, 168), cairns at (-446, -132) by the cave path, the shard sentinel at (-470, -110), the sleeping grove at (-444, 106), Old Thornback at (-500, 292). After dark: gloomcrawlers at (-474, -158) and the hollow stag at (-400, -248).

Coordinates are x and z in metres. The controls are the ones you know; nothing new was added.

## Constructs: design

The rule was that none of them is a person in a costume. No construct wears clothing, none has a face, and none has human anatomy. Each began from a thing that already stands in a landscape and a reason it might get up.

| Construct | Height | What it is | How it reads as alive | Where, and its temper |
| --- | --- | --- | --- | --- |
| Tor warden | 12.2 m | A hill on its knuckles: basalt forearms, turf, standing stones and one bent pine on its back | No head. Small lights in a hollow of the chest, which gather toward what it watches | Walks the western clearing. Peaceful |
| Ruin walker | 10.4 m | Four columns, a piece of roof, and a door arch carried low in front | Asleep it is a ruin; only its drums don't quite line up | Sleeps as the old gate. Curious, peaceful |
| Bell keeper | 6.8 m | A bronze bell gliding on six short legs, with turning rings and a shuttered lamp | The lamp looks at one thing at a time. It rakes the ground and rings the hours | Tends the old ground east of the clearing. Peaceful |
| Hollow grove | 15.2 m | Roots that lifted the stones they grew round: three long legs, a cage of ribs, a seed the size of a cart | The seed swings toward whatever it is minding | Dormant below the old walls. Warns, then defends |
| Shard sentinel | 7.5 m | A split geode whose pieces do not touch | Struck, the pieces drift; spent, they drop | Dormant by the spires. Warns, then defends |
| Cairnling | 1.1 m | Five stones and two feet | The stones float a little apart | Four by the cave path. They look like cairns until 3 m |

Hostile ones stay on their ground, warn before they fight, and let you leave.

### Movement

Every one of the five great constructs has idle, walk, turn left, turn right, wake, sleep, settle, look, guard (bracing), charge (gathering power), flinch, stagger, collapse and two or three attacks or gestures: 16 clips each. The rules behind them:

- **Weight comes from time.** One full stride takes 2.0 to 6.0 seconds, and between 60 and 74 percent of it a foot is down. The feet of the walk were placed first and the body solved over them, so they don't slide.
- **It lands before it settles.** A footfall is followed by the hips sinking, then the shoulders, then whatever grows on top.
- **The ground answers.** Each footfall within 60 m or so raises dust, sounds, and dips the camera a little. Turn the camera part down or off with `Tremor.strength`; it has no menu entry yet.
- **Waking is slow, 4.6 to 7 seconds.** Long enough to be seen, and to go.
- **A walker's place follows the clock.** It is drawn only when you are near, but it is always somewhere, and it is never caught starting over.

Legs of the peaceful giants are solid when you are near. Their backs can't be climbed.

## Wildlife and enemies

Twenty-two species, in 24 bodies: 13 peaceful with bones (hind, fawn and stag have one each), six that move in shoals and swarms, and five dangerous beasts.

| Kind | Group | Where and when | What it does |
| --- | --- | --- | --- |
| Red deer: hind, fawn, stag | grazing | Three herds, valley, maples and north wood | Graze, look up, bolt together. Sleep in cover at night. The northern herd drinks at noon and dusk |
| Hare | small mammal | Five meadows | Freezes, then runs |
| Lampback * | large grazer | Western terrace, southern valley | Calm. Moves off at a walk for people, runs from hunters. Its fronds glow after dark |
| Fernback * | armoured, plant-bearing | By the stream and the pond | Closes up and waits |
| Hedgehog | small mammal, nocturnal | Orchard and Artisan Quarter | Curls up |
| Heron | water bird | Pond, stream, ford and lake, in the shallows only | Stands, stalks, flies to another shallow |
| Mossgrouse * | ground bird | Oaks, terrace, north wood | Bursts up at your feet |
| Rook | flocking bird | Clearing and south field | Settles and rises as a crowd |
| Duskowl * | nocturnal bird | Two woods, night only | Flies from place to place without a sound |
| Emberskink * | reptile | Warm stone, by day | Suns itself, darts |
| Bellfrog * | amphibian | Pond and stream banks | Goes under |
| Trout, moss carp * | fish | Stream, pond, ford and lake, in water deep enough | Hold and drift, part round a wader |
| Dragonfly | insect | Water's edge by day | Dart and hang |
| Firefly, glow moth * | insects, nocturnal | Glades; glowing caps | Blink; drift |
| Skyveil * | fantastical flier | High over the western ridge and the north | Strings of seven or nine, never land |
| Bristleback boar | territorial | Three under the southern oaks | Warns, gores, charges |
| Rake * | pack hunter | Four in the south-west; three more at night in the north | Circles, bites, leaps. Hunts the wildlife |
| Old Thornback * | great predator | One, in the far copse | Maul, bite, slam, charge |
| Gloomcrawler * | cave dweller, nocturnal | Three at the cave mouth | Blind; feels steps |
| Hollow stag * | spirit, nocturnal | One in the upper wood | Stalks, gores, charges |

\* original design. The working names are proposals.

### How they live

- **Place.** Each home names the ground it needs: dry, water's edge, shallows or deep water. A check walks every home and refuses one that doesn't suit its kind.
- **The day.** Herds drift over their ground as the hours pass, drink, and sleep in cover. Some kinds only come out by day or by night. Fireflies and moths stay in when it rains.
- **Alarm.** One that bolts takes the others with it. Beasts frighten them from farther than people do, and boar, rakes and Old Thornback do hunt them where you can see it. A herd is faster than its hunters at first and tires after some seconds, so the slow and the young get caught.
- **Loss.** An animal that dies stays gone for two game days, and this is saved with the journey. Once a day, herds that share ground with hunters may lose one where nobody is looking, never more than half the herd. This is a small rule of thumb and not an ecology: animals don't breed, starve or move to new valleys.
- **Killing them pays nothing**: no experience, no loot. Whether hunting should exist is Honri's decision.

## Cost

Measured here without a graphics card, on a shared four-core machine, 60 steps a second, with `wild cost`. This is processor time for deciding, moving and animating. It isn't drawing time, and it isn't the laptop.

| Place | Animals | Swarms | Giants | Typical | Worst 1% |
| --- | --- | --- | --- | --- | --- |
| South-western valley, 10:00 | 22 | 2 | 2 | 0.35 ms | 0.63 ms |
| South-western valley, 22:00 | 22 | 2 | 2 | 0.35 ms | 0.85 ms |
| Clearing of the giant, 10:00 | 28 | 2 | 3 | 0.45 ms | 0.80 ms |
| Clearing of the giant, 22:00 | 29 | 3 | 3 | 0.45 ms | 0.86 ms |
| Pond, 10:00 | 19 | 5 | 3 | 0.44 ms | 0.79 ms |
| Pond, 22:00 | 19 | 6 | 3 | 0.48 ms | 0.83 ms |
| Village, 10:00 | 0 | 2 | 0 | 0.12 ms | 0.17 ms |
| Village, 22:00 | 0 | 2 | 0 | 0.10 ms | 0.17 ms |

- One mesh, one material and no texture for each animal. Everything of a kind shares its material. A swarm is one draw however many are in it.
- Triangles at full detail: animals 5,144 to 27,750; constructs 8,242 to 78,560; swarm bodies 256 to 3,820. The importer makes 4 to 11 coarser levels of each.
- At most 40 animals with bones exist at once. Beyond 28 m they animate 20 times a second, beyond 60 m nine times. Giants do the same.
- Bodies load in the background before they are needed.

Not known: the frame rate on the RX 6800M. Please try the clearing with the stone warden, and the pond at dusk, first.

## Where everything comes from

Every body, bone, clip and colour is made by the code in `pipeline/creatures/`. No model, texture, animation or sound was downloaded, bought or generated by a service. The constructs reuse the game's own painted stone. The reference pictures were used for scale and mood only. Sounds are synthesised in `game/wildlife/creature_sounds.gd` and are placeholders: no one has judged them by ear.

To change a body: edit its file in `pipeline/creatures/`, run `build_wildlife.py NAME` or `build_constructs.py NAME`, and import. To move an animal or a giant: edit `game/wildlife/homes/<land>.json`, then run `wild homes`.

## Finished and not finished

Working, with checks: all 24 animals and six constructs, their homes, hours, alarm, being hunted, losses, saving, fighting and loot.

Still rough:

- Sounds, as above.
- Animals walk round trunks and walls by feeling ahead, not by planned paths. One can give up on a place and choose another.
- Animals that fly don't perch on branches or roofs; they land on the ground.
- Fish and insects can't be caught or struck.
- The bell keeper and the tor warden have attack clips that nothing uses yet, since both are peaceful.
- Constructs of the town keep the bodies the character thread gives them.

## Decisions for Honri

1. Names marked with a star, and the names of the giants.
2. Which constructs may be hostile at all.
3. Whether hunting peaceful animals should give meat and hides, cost reputation, or stay as it is.
