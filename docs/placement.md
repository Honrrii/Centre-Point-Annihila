# Placing things on the ground

`game/world/placement/` seats things on any land that answers `height(x, z)`, `water_over(at)` and `wade_line(at)`, and checks what already stands.

| Rule | For | Meets the ground |
| --- | --- | --- |
| `Placement.LEVEL` | tents, buildings, tables, fires | upright, on the highest ground under it; daylight on the low side gets a foot of earth or stone |
| `Placement.LEAN` | crates, barrels, bedrolls, logs, boats | lies with the slope, 17 degrees at most, no daylight under it |
| `Placement.GROW` | rocks, plants | follows part of the slope and sinks a little |
| `Placement.POST` | fences, banners, signs, lamp posts | upright, set into the ground |

```gdscript
var s := Placement.seat(land, mesh, x, z, yaw_degrees, Placement.LEVEL, {size = 1.0, taken = boxes, walk = true})
s.ok; s.why; s.words()        # may it stand there, and if not why: steep, water, taken, cut_off
s.transform; s.step; s.foot   # where it stands, metres of slope under it, the mesh that fills the low side
Placement.put(parent, s, material, kit_solids)     # makes the mesh, its foot and its collision
Placement.seat_near(land, mesh, x, z, yaw, rule, more, reach)   # the same, looking round for room
Placement.Box.of(mesh, transform)                  # for `taken`; Box.solid(row, transform) for a kit row
Placement.spot(land, x, z, body, world)            # where somebody of this size can start, or Vector3.INF

for t in PlacementCheck.look(land, get_tree().get_nodes_in_group(Placement.GROUP)):
    print(t.words())          # floats, buried, under_water, meets, cut_off, each with place and metres
PlacementCheck.spawn(land, at, body)               # "" or what is wrong with a starting place
```

A body is `{radius, height, climb}`: metres, and the steepest ground in degrees. `Placement.PERSON` is a townsperson; give a big creature its own.

A thing put down by other means joins the check with `Placement.note(node, rule)`. Metas: `placed_foot` (it stands on prepared ground), `placed_wet` (water belongs under it), `placed_group` (things with the same number may touch).

`Ctrl+F6` in a debug build outlines everything placed within 80 m: green stands well, red says why it doesn't.

Tests: `godot --headless --script tests/run.gd -- placement`.
