extends Window

signal operation_completed(item, quantity)

@onready var item_option_button : OptionButton = %ItemNome
@onready var item_quantity_slider: HSlider = %ItemQuantSlider
@onready var quantity_slider_label: Label = %QuantidadeSliderLabel2

# Left untyped on purpose: the Inventory class is an inner class of the
# exercise script (or of the solution script), so this window works with both.
var inventory

func _on_about_to_popup() -> void:
	item_option_button.clear()

	var items = inventory.get_items()

	for key in items:
		var item = items[key]
		item_option_button.add_icon_item(item.texture, item.name, item.id)

	if item_option_button.item_count > 0:
		item_option_button.select(0)
		_on_item_name_item_selected(0)

func _on_remove_item_pressed() -> void:

	var id : int = item_option_button.get_item_id(item_option_button.selected)
	var quantity : int = item_quantity_slider.value

	operation_completed.emit(id, quantity)
	close_requested.emit()

func _on_item_name_item_selected(index: int) -> void:

	var inventory_id = item_option_button.get_item_id(index)

	var quantity = inventory.get_item_quantity(inventory_id)

	item_quantity_slider.visible = quantity > 1
	item_quantity_slider.max_value = quantity

func _on_item_quantity_slider_value_changed(value: float) -> void:
	quantity_slider_label.text = Numeros.formatar(value)

func _on_close_requested() -> void:
	hide()
