# BunnyHop API — точный фрагмент для вставки в Main.gd

`scripts/BunnyHop.gd` — `class_name BunnyHop extends RefCounted`, чистая логика
без зависимостей от сцены. Main.gd остаётся на своей кастомной физике
(без CharacterBody3D): позиция `_walk_pos`, вертикаль `_walk_y_offset/_walk_vel_y`,
коллизии `_resolve_walk_collision`.

## 1. Объявление состояния (вверху Main.gd)

```gdscript
# BunnyHop (CS:GO air-strafe) state
var _bhop: BunnyHop = BunnyHop.new()
var _bhop_enabled: bool = true            # toggle в настройках
var _mouse_yaw_delta: float = 0.0         # сбрасывать в конце _process
```

### mouse_yaw_delta — в _unhandled_input, где обрабатывается мышь

```gdscript
	if event is InputEventMouseMotion and _camera_mode == PoolConstants.CameraMode.WALK_3D:
		# ... существующий код поворота _walk_yaw ...
		_mouse_yaw_delta = (event as InputEventMouseMotion).relative.x * 0.002
```
И в конце `_process(delta)`: `_mouse_yaw_delta = 0.0`.

## 4. Сброс

В `_start_rack`, `_on_return_to_menu`, `_enter_shot_stance`: `_bhop.reset()`

## 5. Возвращаемые значения

`process_movement()` возвращает Dictionary:
- `velocity: Vector2` — горизонтальная скорость
- `jumped: bool` — автобхоп сработал на этом кадре
- `speed_mult: float` — bhop_speed / WALK_SPEED, для FOV-кика и HUD

## Математика air-strafe (Quake/CS:GO)

В воздухе трения нет. Скорость обновляется так:

```
proj = vel · wish_normalized
add  = AIR_SPEED_CAP - proj        # cap проекции, а не скорости!
if add > 0: vel += wish_normalized * min(air_accel * delta, add)
```

Ключевой момент: cap ограничивает **проекцию** скорости на wish-направление,
а не модуль. Если держать A/D и плавно вести мышь, угол между vel и wish
близок к 90°, проекция мала, cap не мешает — каждый кадр скорость растёт
перпендикулярно текущему движению. Также `mouse_yaw_delta` лёгко
доворачивает wish-направление против поворота, что даёт прирост даже с одинаковым WASD.

`бhop_speed` — накопленный модуль, жёсткий cap `3.5x WALK_SPEED`
(≈7.5 м/с) не даёт разогнаться бесконечно. При прыжке скорость
сохраняется полностью (0% потерь). На земле — friction (экспоненциальное
затухание, 8.5/с) и ускорение к max_ground_speed; friction пропускается
в кадр автобхопа, поэтому скорость не теряется на касании земли.
