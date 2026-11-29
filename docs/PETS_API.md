# Pet system API

`ShoulderPet3D` and `PetShop3D` are procedural; no external assets or Main.gd changes are required.

## ShoulderPet3D

Enums: `Pet.MONKEY`, `DOG`, `PENGUIN`, `PARROT`, `CROW`, `SPARROW`, `PIGEON`; slots `Slot.LEFT_SHOULDER`, `RIGHT_SHOULDER`, `HEAD`.

- `setup(id: int)` creates the stylized procedural pet. Call before attach.
- `attach_to_player(player: PoolPlayer3D, slot: int)` uses player pivots `_shoulder_l`, `_shoulder_r`, `_head`.
- `swap_slot()` cycles shoulder-left → shoulder-right → head. `detach()` removes it from its current parent.
- `get_effect_bonuses() -> Dictionary`: Dog `{steadiness_bonus: 0.12}`; Sparrow `{steadiness_bonus: 0.05}`; Penguin `{move_speed_mult: 1.10}`; Parrot `{show_trajectory_hint: bool}`; Monkey `{coin_steal_ready: bool}`; Crow `{opponent_debuff_chance: 0.05}`; Pigeon `{drunk_reduction: 0.25}`.
- Signals: `pet_effect_fired(pet_id, effect_data)` and `pet_moved_slot(new_slot)`.
- Effect payloads: Monkey `steal_coins` (`amount`, `target="opponents"`) every ~45s; Parrot `trajectory_hint` (`duration=3`) every 120s; Crow `accuracy_debuff` (`amount=0.15`, `duration=10`, `target="opponent"`) on 5%/second roll; Pigeon `drunk_reduction` (`amount=0.25`) each second. Passive effects are read through `get_effect_bonuses()`.

## PetShop3D

- `get_catalog() -> Array[Dictionary]`: each record has `id`, `name`, `price`.
- `interact_prompt() -> String`: interaction-zone prompt for HUD.
- Prices: Monkey $250, Dog $180, Penguin $320, Parrot $400, Crow $280, Sparrow $90, Pigeon $120. Pass the selected price to `Economy.gd`'s `buy()`.

## Integration hook example

```gdscript
var pet := ShoulderPet3D.new()
pet.setup(ShoulderPet3D.Pet.DOG)
add_child(pet)
pet.attach_to_player(player, ShoulderPet3D.Slot.LEFT_SHOULDER)
pet.pet_effect_fired.connect(_on_pet_effect_fired)
var bonuses := pet.get_effect_bonuses() # poll for steadiness / speed
```

Handle emitted `drunk_reduction` by calling `AlcoholSystem.set_drunk_reduction(amount)` if available, or reducing its `drunk_level`. Handle `steal_coins` via Economy/network authority and trajectory hints via AimGuide3D.
