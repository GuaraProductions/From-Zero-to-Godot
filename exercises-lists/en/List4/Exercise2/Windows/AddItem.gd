extends Window

signal operation_completed(item_name, description, icon, quantity)

@export_dir var textures_directory : String = ""

@onready var item_name_line_edit: LineEdit = %NomeItemLineEdit
@onready var description_text_edit: TextEdit = %DescricaoTextEdit
@onready var icon_option_button: OptionButton = %IconeOptionButton
@onready var quantity_slider: HSlider = %QuantidadeSlider
@onready var quantity_slider_label: Label = %QuantidadeSliderLabel

func _ready() -> void:
	quantity_slider_label.text = Numeros.formatar(quantity_slider.value)
	# Try to open the directory
	var dir = DirAccess.open(textures_directory)
	if dir == null:
		printerr("Could not open directory: %s" % textures_directory)
		return

	# Start listing
	dir.list_dir_begin()
	while true:
		var file_name = dir.get_next()
		if file_name == "":
			break  # End of listing

		# Skip subfolders
		if dir.current_is_dir():
			continue

		# Only keep .png files
		if file_name.get_extension().to_lower() == "png":
			var full_path = textures_directory.path_join(file_name)
			var tex = load(full_path) as Texture2D
			if not tex: continue

			# If it is an ImageTexture, just set a size override
			if tex is ImageTexture:
				tex.set_size_override(Vector2i(64, 64))
			else:
				# For StreamTexture or others, convert through Image
				var img = tex.get_image().duplicate()
				img.resize(64, 64)
				tex = ImageTexture.create_from_image(img)

			icon_option_button.add_icon_item(tex, file_name.get_basename())

	# End listing and release resources
	dir.list_dir_end()

func _is_text_valid(text: String) -> bool:
	return not text.is_empty()

func _on_quantity_slider_value_changed(value: float) -> void:
	quantity_slider_label.text = Numeros.formatar(value)

func _on_add_item_pressed() -> void:
	var item_name : String = item_name_line_edit.text
	var description : String = description_text_edit.text
	var icon : Texture = _get_selected_icon()
	var quantity : int = quantity_slider.value

	if not _is_text_valid(item_name):
		OS.alert("The name entered is not valid", "Error!")
		return

	if not _is_text_valid(description):
		OS.alert("The description entered is not valid", "Error!")
		return

	if not icon:
		OS.alert("The selected texture is not valid", "Error!")
		return

	operation_completed.emit(item_name, description, icon, quantity)
	close_requested.emit()

func _get_selected_icon() -> Texture:
	return icon_option_button.get_item_icon(icon_option_button.selected)

func _on_close_requested() -> void:
	item_name_line_edit.clear()
	description_text_edit.clear()
	icon_option_button.select(0)
	quantity_slider.value = 0
	hide()
