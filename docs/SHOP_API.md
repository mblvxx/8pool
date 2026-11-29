# VAPE SHOP + Economy — API (docs/SHOP_API.md)

Файлы (новые, Main.gd не тронут):
- `scripts/Economy.gd` — деньги + инвентарь
- `scripts/VapeShop3D.gd` — процедурная витрина + каталог + покупка
- `scripts/ShopUI3D.gd` — CanvasLayer-меню в стиле PoolHUD

## Интеграция (пример в Main.gd / любой сцене)

```gdscript
var economy := Economy.new()
add_child(economy)

var vape_shop := VapeShop3D.new()
vape_shop.economy = economy
add_child(vape_shop)              # сама ставит себя в shop_position

var shop_ui := ShopUI3D.new()
add_child(shop_ui)
shop_ui.setup(vape_shop, economy)
```

## Economy.gd

- `money: int`, `inventory: Dictionary` (`item_id -> {id, category, count, charges, data}`)
- `signal money_changed(amount, delta)`
- `signal item_added/removed(item_id, count)`
- `add_money(amount: int)`, `spend_money(amount) -> bool`
- `add_item(id, item_data, count=1, charges=-1)`, `remove_item(id, count) -> bool`
- `has_item(id)`, `get_item(id) -> Dictionary`, `use_charge(id) -> bool`
- `get_items_by_category(cat) -> Array`

## VapeShop3D.gd

- `signal purchase_completed(item_id, item_data)` / `purchase_failed(item_id, reason)`
- `signal vape_refilled(vape_id, flavor_id, tank_level)`
- `signal shop_opened()` / `shop_closed()`
- `get_catalog() -> Dictionary` — `item_id -> {id, name, category, price, description, item_data}`
- `buy(item_id) -> bool` — списывает через `Economy.spend_money`, кладёт в инвентарь
- `refill_vape(flavor_id) -> bool` — заливает жидкость в выбранный вейп
  (tank_level = 100, puffs_remaining = puffs_total, flavour обновлён)
- `set_selected_vape(vape_id) -> bool`
- `interact_prompt() -> String` — "E — Открыть VAPE SHOP"
- `open_shop()` / `close_shop()` / `is_shop_open()`
- `@export shop_position: Vector3` — где стоит витрина

### item_data — вейп (совместимо с будущими системами)
`{type:"vape", puffs_total, puffs_remaining, cloud_size, power_w, tank_level, tank_capacity, flavour, fill_ml}`

### item_data — жидкость (эффекты)
`{type:"vape_liquid", flavour, flavor, effect_id, effect, fill_ml}`
Эффекты: mint=clarity, energy=speed(+15% на 12 с), coffee=alert, watermelon=relax, и т.д.

### item_data — табачное (совместимо с SmokingSystem.gd)
`{type:"cigarette_pack"|"cigar"|"iqos_stick"|"iqos_holder", puffs_total, puffs_remaining, length, charges, holder_charges}`

## ShopUI3D.gd

- `setup(vape_shop, economy)` — вызвать после добавления в дерево
- `open()` / `close()`, сигнал `item_purchased(item_id)`
- Esc закрывает; категории: вейпы, жидкости, табачное; баланс сверху

## Каталог (итоги)

| id | Категория | Цена | Описание |
|---|---|---|---|
| vape_disposable | vape | 45 | Одноразовый, 600 затяжек, cloud 1.0 |
| pod_system | vape | 110 | Pod, 1200 затяжек, cloud 1.5 |
| vape_mod | vape | 220 | Mod, 2400 затяжек, cloud 3.5 |
| smart_vape | vape | 310 | Smart с экраном, 3000 затяжек, cloud 2.5 |
| liquid_* (10 вкусов) | liquid | 18–28 | Табак, мята, манго, арбуз, лимонад, кофе, ваниль, дыня, энергетик, лаванда |
| cigarette_pack | smoking | 30 | 20 шт, puffs 20 |
| cigar | smoking | 35 | puffs 35, length 150 |
| iqos_stick | smoking | 14 | puffs 14, length 45 |
| iqos_holder | smoking | 55 | Держатель, charges 20 |
