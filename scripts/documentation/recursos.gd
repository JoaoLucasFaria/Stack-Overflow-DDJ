extends RefCounted

# Consulta a configuração original da cena sem criar uma entidade de gameplay.
static func propriedade(cena: PackedScene, chave: String, caminho: String = ".") -> Variant:
	var estado := cena.get_state()
	var script: Script
	for i in estado.get_node_count():
		if str(estado.get_node_path(i)).trim_prefix("./") != caminho:
			continue
		for p in estado.get_node_property_count(i):
			var nome := estado.get_node_property_name(i, p)
			if nome == chave:
				return estado.get_node_property_value(i, p)
			if nome == "script":
				script = estado.get_node_property_value(i, p)
	while script != null:
		var valor: Variant = script.get_property_default_value(chave)
		if valor != null:
			return valor
		script = script.get_base_script()
	return null

static func quadro(folha: Texture2D, colunas: int, linhas: int, indice: int) -> AtlasTexture:
	var textura := AtlasTexture.new()
	var tamanho := folha.get_size() / Vector2(colunas, linhas)
	textura.atlas = folha
	textura.region = Rect2(Vector2(indice % colunas, floori(float(indice) / colunas)) * tamanho, tamanho)
	textura.filter_clip = true
	return textura
