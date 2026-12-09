class_name IconesEquipamentos
extends RefCounted

const TEXTURAS: Dictionary = {
	&"syntax_error": preload("res://assets/equipamentos/drops/syntax_error.png"),
	&"null_pointer": preload("res://assets/equipamentos/drops/null_pointer.png"),
	&"memory_leak": preload("res://assets/equipamentos/drops/memory_leak.png"),
	&"segmentation_fault": preload("res://assets/equipamentos/drops/segmentation_fault.png"),
	&"fork_bomb": preload("res://assets/equipamentos/drops/fork_bomb.png"),
	&"race_condition": preload("res://assets/equipamentos/drops/race_condition.png"),
	&"deadlock": preload("res://assets/equipamentos/drops/deadlock.png"),
	&"out_of_bounds": preload("res://assets/equipamentos/drops/out_of_bounds.png"),
}


static func obter(id: StringName) -> Texture2D:
	return TEXTURAS.get(id) as Texture2D


static func criar_icone(lado: float) -> TextureRect:
	var icone := TextureRect.new()
	icone.custom_minimum_size = Vector2(lado, lado)
	icone.size = Vector2(lado, lado)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icone
