class_name IconesUtilitarios
extends RefCounted

const TEXTURAS: Dictionary = {
	InventarioUtilitarios.CURA: preload("res://assets/itens/restore_point.png"),
	InventarioUtilitarios.REVIVE: preload("res://assets/itens/system_restore.png"),
	InventarioUtilitarios.REROLL: preload("res://assets/itens/patch_reroll.png"),
	InventarioUtilitarios.TELEPORTE: preload("res://assets/itens/fast_travel.png"),
	InventarioUtilitarios.REFACTOR: preload("res://assets/itens/patch_refactor.png"),
}


static func obter(id: StringName) -> Texture2D:
	return TEXTURAS.get(id) as Texture2D
