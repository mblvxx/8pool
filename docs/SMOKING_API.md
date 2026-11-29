# Smoking System API — интеграция в Main.gd

Новые файлы: `scripts/SmokingSystem.gd`, `scripts/SmokeItemMesh3D.gd`. **Main.gd не изменяется** — текущий вейп работает как раньше.

## Подключение

```gdscript
var _smoking := SmokingSystem.new()
add_child(_smoking)
# в _process: _smoking.update(delta)
```

## Совместимость с текущим vape-кодом

`take_puff()` возвращает Dictionary с полями, которые использует
`Main._spawn_vape_smoke_puff()` / `_update_vape_puffs()`. Для VAPE значения
совпадают с текущим бурстом (18 паффов, интервал 0.036) — достаточно:

```gdscript
var exh := _smoking.take_puff()
if exh.is_empty(): return
_vape_cloud_burst_left = exh["count"]
_vape_cloud_burst_timer = exh["interval"]
# цвет/альфа/жизнь/рост дыма: exh["color"], exh["alpha"], exh["life"], exh["rise"], exh["grow"]
```

## API SmokingSystem (Node)

- `use_item(type, item_data={})` — экипировать: `SmokingSystem.Item.VAPE / CIGARETTE / CIGAR / IQOS`. item_data: `flavor_idx`, `charge`, `cut_done`
- `take_puff() -> Dictionary` — затяжка; `{}` если кулдаун / сигара не обрезана / сел заряд
- `update(delta)` — кулдауны, exhale-бурст, тление, зарядка, распад эффектов
- `apply_cut() -> bool` — сигарная гильотина перед первой затяжкой
- `light()` — зажигалка (первая затяжка авто-поджигает)
- `charge_station(delta)` / `stop_charging()` — докинг IQOS-держателя
- `get_steadiness_buff() -> float` — 0..1 бафф спокойствия прицела
- `get_dizzy_shake() -> float` — сила передоза (шейк камеры)
- `get_visual_length_ratio() -> float` — 1.0 → длина фильтра (укорачивание стика)
- `roll_ash() -> bool` — выбросить пепел-частицу?
- `get_vibrate() -> float` — вибро-wiggle IQOS-держателя
- `get_charge()` / `is_lit()` / `get_puffs_taken()` — состояние

## Сигналы

```gdscript
puff_taken(exhale_config)    # каждый дым-пафф (тление: "single":true, "smolder":true)
item_finished(type)          # докурил до фильтра / кончились затяжки
nicotine_overdose(intensity) # передоз — шейк/головокружение
charge_empty(type)           # IQOS сел — нужна станция
```

## Сеть

`exhale_config["net"]` — компактный payload для отправки удалённым игрокам
(тип, вкус, № затяжки, цвет/альфа/жизнь/рост дыма). Удалённая сторона спавнит
паффы через существующий `_spawn_vape_smoke_puff(from_opponent:=true, flavor_idx)`.

## Меши (SmokeItemMesh3D, static, кешированные)

```gdscript
var mi := MeshInstance3D.new()
mi.mesh = SmokeItemMesh3D.get_mesh(SmokingSystem.Item.CIGARETTE)
mi.material_override = SmokeItemMesh3D.get_materials(type)[0]
SmokeItemMesh3D.apply_burn_ratio(mi, 0.084, ratio, 0.30)  # укорачивание к фильтру
SmokeItemMesh3D.make_ember_mesh(r) / make_ember_material() # уголёк
SmokeItemMesh3D.make_flame_mesh() / make_flame_material()  # огонёк зажигалки
```

## Механики по типам

- **Сигарета**: 12 затяжек, укорачивание до фильтра (0.30), падающий пепел, тление между затяжками, огонёк при первой затяжке.
- **Сигара**: 30 затяжек, медленное тление, `apply_cut()` перед первой, густой дым (26 паффов, life 3.6s), сильный relax-бафф.
- **IQOS**: 14 затяжек, LED-подсветка в меше, `get_vibrate()` wiggle, без огня/пепла, пар-аэрозоль, расход заряда 0.075/затяжка, `charge_station()` на док-станции.
