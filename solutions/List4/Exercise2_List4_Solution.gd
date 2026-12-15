extends Control

#region AlreadyImplemented

@onready var item_list: ItemList = %ListaDeItems
@onready var icon: TextureRect = %Icone
@onready var description: Label = %Descricao
@onready var label_name: Label = %Nome
@onready var add_item: Window = $AdicionarItem
@onready var remove_item: Window = $RemoverItem

var inventory : Inventory

var selected_item_id : int = -1

func _ready():
	inventory = Inventory.new()
	add_item.visible = false
	remove_item.visible = false
	
	remove_item.inventory = inventory

func _on_add_pressed():
	
	add_item.popup_centered()
	
	var result = await add_item.operation_completed
	
	add_item.hide()
	
	if not result:
		return
		
	var name_value: String = result[0]
	var desc: String = result[1]
	var texture: Texture = result[2]
	var quantity: int = result[3]
	
	var id : int = inventory.add_item(name_value, desc, texture, quantity)
	
	_add_item_to_list(id)
	
func _add_item_to_list(id: int) -> void:
	var item : Dictionary = inventory.get_item(id)
	
	if item.is_empty():
		OS.alert("The item you want to add is invalid!\nCheck your Inventory implementation", "Error!")
		return
	
	var name_with_quantity = inventory.get_item_name_with_quantity(id)
	
	var index : int = _find_list_index(id)
	
	if index == -1:
		index = item_list.add_item(name_with_quantity, item.texture)
		item_list.set_item_metadata(index, id)
	else:
		item_list.set_item_text(index, name_with_quantity)

func _find_list_index(id: int) -> int:
	for i in item_list.item_count:
		if item_list.get_item_metadata(i) == id:
			return i
	return -1
	
func _on_remove_pressed():
	
	if inventory.is_empty():
		OS.alert("The inventory is empty!", "Error!")
		return
	
	remove_item.popup_centered()

	var result = await remove_item.operation_completed
	
	if not result:
		return
		
	var id: int = result[0]
	var quantity: int = result[1]
	
	inventory.remove_item(id, quantity)
	
	_update_item_list(id)
	
func _update_item_list(id: int) -> void:
	var item : Dictionary = inventory.get_item(id)
	var index : int = _find_list_index(id)
	
	if index == -1:
		return
	
	if item.is_empty():
		item_list.remove_item(index)
		if selected_item_id == id:
			icon.texture = null
			description.text = ""
			label_name.text = ""
		return
	
	var name_with_quantity = inventory.get_item_name_with_quantity(id)
	
	item_list.set_item_text(index, name_with_quantity)

func _on_lista_de_items_item_selected(index: int) -> void:
	selected_item_id = item_list.get_item_metadata(index)
	var item = inventory.get_item(selected_item_id)
	
	icon.texture = item.texture
	description.text = item.description
	label_name.text = item.name

#endregion

class Item:
	var id : int
	var quantity : int
	var name : String
	var description : String
	var texture : Texture
	
	func _init(p_id: int = -1,
				p_quantity: int = 0,
				p_name: String = "",
				p_description: String = "",
				p_texture: Texture = null) -> void:
		id = p_id
		quantity = p_quantity
		name = p_name
		description = p_description
		texture = p_texture
		
	func to_dict() -> Dictionary:
		return {
			"id": id,
			"quantity": quantity,
			"name": name,
			"description": description,
			"texture": texture
		}

class Inventory:

	const MAX_ITEM_QUANTITY: int = 50
	var _items: Dictionary = {}

	func _init() -> void:
		_items = {}

	func is_empty() -> bool:
		return _items.is_empty()

	func add_item(name: String,
					description: String,
					texture: Texture = null,
					quantity: int = 1) -> int:
		# Find next available ID
		var new_id = 0
		while _items.has(new_id):
			new_id += 1
		
		# Create new item
		var new_item = Item.new(new_id, quantity, name, description, texture)
		_items[new_id] = new_item
		
		return new_id

	func remove_item(id: int, quantity: int) -> bool:
		if not _items.has(id):
			return false
		
		var item: Item = _items[id]
		item.quantity -= quantity
		
		# If no items left, remove from dictionary
		if item.quantity <= 0:
			_items.erase(id)
		
		return true

	func get_item(id: int) -> Dictionary:
		if _items.has(id):
			return _items[id].to_dict()
		return {}

	func get_item_name(id: int) -> String:
		if _items.has(id):
			return _items[id].name
		return ""

	func get_item_name_with_quantity(id: int) -> String:
		if _items.has(id):
			var item: Item = _items[id]
			return "%s (%d)" % [item.name, item.quantity]
		return ""

	func get_item_description(id: int) -> String:
		if _items.has(id):
			return _items[id].description
		return ""

	func get_item_quantity(id: int) -> int:
		if _items.has(id):
			return _items[id].quantity
		return -1

	func get_items() -> Dictionary:
		return _items.duplicate()
