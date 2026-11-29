# Bar System API — интеграция в Main.gd

Новые файлы (Main.gd не тронут):
- `scripts/BarZone3D.gd` — процедурная барная зона (стойка, полки, бутылки, стулья, неоновая вывеска)
- `scripts/Bartender3D.gd` — бармен в стиле PoolPlayer3D (idle: протирание бокала; pour: налив)
- `scripts/AlcoholSystem.gd` — меню напитков/закусок, опьянение, эффекты, рвота
- `scripts/VomitOverlay.gd` — шейдер-оверлей «забрызганное стекло»

## 1. BarZone3D (визуал)
```gdscript
var bar := BarZone3D.new()
add_child(bar)
bar.setup(Vector3(3.5, floor_y, -3.0), 180.0)  # позиция + поворот
# Точки заказа (глобальные координаты, перед стойкой):
var points := bar.get_interact_points()  # Array[Vector3], 3 шт.
```
Взаимодействие: если игрок (FirstPerson walk) ближе ~0.9 м к любой точке — показать подсказку «Заказать».

## 2. Bartender3D
```gdscript
var bartender := Bartender3D.new()
bar.add_child(bartender)
bartender.position = Vector3(0, 0, -1.0)  # за стойкой (локально к BarZone3D)
# При заказе:
bartender.start_pour()   # 2.2 c анимация налива, потом вернётся в idle
```

## 3. AlcoholSystem
```gdscript
var alcohol := AlcoholSystem.new()
add_child(alcohol)
# В _process/_physics_process:
alcohol.update(delta)

# Заказ (проверь деньги игрока перед вызовом!):
alcohol.order_drink("whiskey")   # или vodka/tequila/absinthe/... — ключи в AlcoholSystem.DRINKS
alcohol.order_snack("wings")     # ключи в AlcoholSystem.SNACKS
alcohol.get_drunk_level()        # 0..100
```

### Модификаторы для геймплея (читать в Main каждый кадр):
| Свойство | Влияние |
|---|---|
| `aim_accuracy_mult` | множитель разброса прицела (виски ↓, абсент ↓↓) |
| `confidence_mult` | множитель допуска aim assist / «смелости» |
| `control_mult` | чувствительность винта (текила ↓) |
| `shot_speed_mult` | множитель силы удара (водка/текила ↑) |
| `move_speed_mult` | скорость ходьбы (опьянение замедляет до −45%) |
| `camera_shake_amp` | амплитуда шейка камеры (абсент + drunk>35) |

Пример в Main:
```gdscript
camera_shake_offset = Vector3(randf_range(-1,1), randf_range(-1,1), 0) * alcohol.camera_shake_amp
walk_speed = BASE_SPEED * alcohol.move_speed_mult
shot_power = input_power * alcohol.shot_speed_mult
aim_spread = BASE_SPREAD / alcohol.aim_accuracy_mult  # аккуратно: mult < 1 → разброс больше
```

### Сигналы:
- `drink_ordered(drink_id, price)` / `snack_ordered(snack_id, price)` — HUD-тост, списание денег
- `drunk_changed(level)` — шкала опьянения в HUD
- `vomit_triggered(world_pos, net_payload)` — рвота при drunk >= 85
- `effect_started(effect_id, duration)` / `effect_ended(effect_id)`

## 4. VomitOverlay
```gdscript
var overlay := VomitOverlay.new()
add_child(overlay)
# Локально (подключить к alcohol.vomit_triggered):
overlay.trigger(8.0)
```
Оверлей сам находит себя через группу `vomit_overlay`; `AlcoholSystem.receive_remote_vomit(payload)`
автоматически дёргает его при сетевой рвоте.

## 5. Сетевой хук (PoolNetwork)
При `vomit_triggered(world_pos, net_payload)` — payload уже готов к RPC:
```gdscript
alcohol.vomit_triggered.connect(func(_wp, payload):
    PoolNetwork.send_vomit(payload)  # добавь метод в PoolNetwork по образцу send_call_pocket()
)
# На удалённой стороне при приёме:
alcohol.receive_remote_vomit(payload)  # пачкает экран на 8 с
```
Payload: `{"type":"vomit","world_pos":[x,y,z],"screen_dirty_seconds":8.0,"drunk_level":float}`

## Баланс
Порог рвоты 85; рвота снижает drunk на 30 (рефрактерность через `_last_vomit_drunk`).
Закуски: −5..−12 опьянения + мини-бафф. Трезвение: 0.35/с. Виски-уверенность стакается при повторных заказах.
