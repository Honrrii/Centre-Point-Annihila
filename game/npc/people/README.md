# The people kit

Townspeople are assembled in the game from shared parts: 24 body builds, clothes
cut to every build, hair, faces and one set of clips per skeleton family.

```gdscript
var who := Villager.new()
who.recipe = VillagerCasting.varied(12, "baker", "dwarf")  # same seed, same person
add_child(who)
who.play("work_counter")      # held until the next play(); unknown names idle with a warning
who.animate(delta, speed)     # every frame; speed in m/s picks walk or run
who.face_toward(point, 0.1)   # -Z is forward, as for Npc
who.look_toward(point)        # eyes and head only; null to stop
who.talking = true            # talk gestures and a moving jaw over whatever they do
who.set_detail(1)             # 0 full, 1 ten poses a second, 2 frozen low mesh
who.hold("mug")               # tools come by themselves with play(); "" empties the hands
who.set_decay(0.65)           # the six undead stages, see character/decay_profile.gd
Villager.detail_for(metres)   # a sensible set_detail level
who.socket("hand_r").add_child(hammer)
```

- `villager.gd` builds and moves one body. The mesh is merged on a worker thread; `built` fires
  when it shows, `finish()` waits for it.
- `villager_recipe.gd` holds the choices and can be saved as a `.tres`.
- `villager_casting.gd` casts varied people. Looks come from the species, clothes from the trade.
- `npc/recipes/` has the named neighbours. Give one to an `Npc` as `recipe`, or call `wear()`.
- Feet follow steps and slopes at detail 0 (`character/foot_plant.gd`), except when seated.
- `people.gdshader` is the one material. The undead use a second one. Colours travel in the mesh, paint in one texture array.
- `assets/characters/people/` is generated: see `pipeline/blender/characters/kit/README.md`.

Pictures: `tests/test_people.gd`. Checks: `godot --headless --script tests/run.gd -- villagers`.
