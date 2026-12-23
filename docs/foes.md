# Foes, defeat and experience

The first milestone of The Living Frontier, 23 December 2026. All titles, places and reasons are proposals until Honri agrees. All numbers are first guesses, tuned with a scripted traveler and not yet by hand.

## Try it

1. Start a journey, or launch with `-- --bellhaven` to begin in the market.
2. Press **Esc**, then **Go to the edge of the wilds**, or walk: the path leaves the Artisan Quarter to the west and climbs. The first den is a roofless hall just past the bend: two thieves and a toll breaker.
3. Press **F** as they come. Reading the flash at the hand matters more than striking quickly.
4. Follow the giants' path west, then the small trail north, to the far ruin for the band's camp and its captain.
5. After dark, look for lights over the glowing caps by the upper stream, and walk the road between the pond and the old tower.
6. Let one of them beat you once. You should wake outside the inn, seven hours later and a little poorer.

## Who they are

| Foe | Fights with | XP | Remember |
| --- | --- | --- | --- |
| Road thief | knife | 8 | Circles, dodges, runs when hurt |
| Toll breaker | sledge or beaked hammer | 14 | Slow, hard to shake |
| Ridge spear | spear | 11 | Sees far and calls the others |
| Ridge archer | bow | 12 | Shoots from 8 to 24 m, gives ground for a moment, then stands |
| Captain of the ruin | wave-edged greatsword | 70 | Guards and turns blows aside. One of a kind |
| Bone walker | old short blade | 9 | Blunt weapons break it, points slip through |
| Grave-bound | hands | 12 | Never flinches. Fire and edges hurt it most |
| Cairn warden | dusk scythe | 45 | Warns first, stays by its cairns. One of a kind |
| Hollow shade | shadow of a knife | 18 | Fades when it draws back. Night only |
| Wandering light | sparks | 10 | Harmless until you come close. Night only |

Outlaws come from every people of the region; no people is hostile by nature. No den lies near any place a resident visits: the closest is 98 m away, and a check refuses anything under 45.

## How they think

Rest, look, seek, warn, fight, run, go home, give up. They see in a cone that shortens at night, hear blows, tell others of their den, and take a moment to notice. Guardians and lights warn before they fight. Each has ground it won't leave: lead it too far and it goes home and mends. At most two of a den strike at the same time. Outlaws and the dead fight each other when they meet.

## Being beaten

A foe that falls and a foe that gives up pay the same, so mercy costs nothing. Each pays once. Most dens fill again after some game days, and those that return pay half. One-of-a-kind foes never return. All of it is saved the moment it happens, so loading an earlier moment earns nothing twice.

Finding a hidden place pays 12 XP, once. Harmless animals and peaceful people pay nothing.

When the traveler falls: darkness, then the inn, seven hours later. The night costs 8 coins and 3 more a level, or whatever is in the purse if that is less. Nothing else is lost.

## Where things are

| File | What |
| --- | --- |
| `game/foes/people_foes.gd` | The rows: health, senses, temper, dens. Tune here |
| `game/foes/bestiary.gd` | What each column means |
| `game/foes/foe_mind.gd` | How they decide |
| `game/foes/foes.gd` | Who is down, who may return, what is paid |
| `game/combat/waking.gd` | Falling and waking |

How other parts plug in: [living-frontier-contracts.md](living-frontier-contracts.md).

## Not there yet

- Beasts and constructs are described in [living-frontier-creatures.md](living-frontier-creatures.md).
- Sounds are made in code and nobody has judged them by ear.
- No frame rate has been measured with foes about on a graphics card.
