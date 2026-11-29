class_name Economy
extends Node

## Global player economy for the pool lounge: money + inventory.
## Inventory shape:
##   inventory = { item_id: { "id": String, "category": String, "count": int,
##                            "charges": int, "data": Dictionary (item_data) } }

signal money_changed(amount: int, delta: int)
signal item_added(item_id: String, count: int)
signal item_removed(item_id: String, count: int)
signal purchase_failed(item_id: String, reason: String)

const STARTING_MONEY: int = 500

var money: int = STARTING_MONEY
var inventory: Dictionary = {}

func _ready() -> void:
	reset()

func reset() -> void:
	money = STARTING_MONEY
	inventory.clear()
	money_changed.emit(money, 0)

func get_money() -> int:
	return money

func add_money(amount: int) -> void:
	if amount == 0:
		return
	money += amount
	money_changed.emit(money, amount)

func spend_money(amount: int) -> bool:
	if amount < 0:
		return false
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money, -amount)
	return true

# ------------------------------------------------------------------ inventory

func add_item(item_id: String, item_data: Dictionary = {}, count: int = 1, charges: int = -1) -> void:
	if count <= 0:
		return
	if inventory.has(item_id):
		inventory[item_id]["count"] += count
		if charges >= 0:
			inventory[item_id]["charges"] += charges
	else:
		inventory[item_id] = {
			"id": item_id,
			"category": str(item_data.get("category", "misc")),
			"count": count,
			"charges": charges if charges >= 0 else int(item_data.get("charges", 0)),
			"data": item_data,
		}
	item_added.emit(item_id, count)

func remove_item(item_id: String, count: int = 1) -> bool:
	if not inventory.has(item_id) or count <= 0:
		return false
	var entry: Dictionary = inventory[item_id]
	if int(entry["count"]) < count:
		return false
	entry["count"] = int(entry["count"]) - count
	if int(entry["count"]) <= 0:
		inventory.erase(item_id)
	item_removed.emit(item_id, count)
	return true

func has_item(item_id: String) -> bool:
	return inventory.has(item_id)

func get_item(item_id: String) -> Dictionary:
	return inventory.get(item_id, {})

func use_charge(item_id: String) -> bool:
	if not inventory.has(item_id):
		return false
	var entry: Dictionary = inventory[item_id]
	if int(entry["charges"]) <= 0:
		return false
	entry["charges"] = int(entry["charges"]) - 1
	if int(entry["charges"]) <= 0 and int(entry["count"]) <= 1:
		remove_item(item_id, 1)
	return true

func get_items_by_category(category: String) -> Array:
	var result: Array = []
	for item_id in inventory.keys():
		if str(inventory[item_id]["category"]) == category:
			result.append(inventory[item_id])
	return result
