extends RefCounted
## Runtime material-atlas slicing; original generated art is kept unchanged.
static var cache: Dictionary = {}

static func atlas_part(kind: String, index: int) -> Texture2D:
	var key := kind + str(index)
	if cache.has(key): return cache[key]
	var path := "res://art/ferry-v2/" + ("materials-atlas.png" if kind == "materials" else "foliage-atlas.png")
	if not ResourceLoader.exists(path): return null
	var source: Image = load(path).get_image()
	if source.is_compressed(): source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	var size := Vector2i(source.get_width()/2,source.get_height()/2)
	var inset := 3 if kind == "materials" else 0
	var image := source.get_region(Rect2i(Vector2i(index%2,index/2)*size+Vector2i.ONE*inset,size-Vector2i.ONE*inset*2))
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	cache[key] = texture
	return texture

static func surface(index: int, tint: Color = Color.WHITE, scale_value := 0.5) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = preload("res://hd2d_surface.gdshader")
	var texture := atlas_part("materials",index)
	if texture != null: result.set_shader_parameter("albedo_texture",texture)
	result.set_shader_parameter("tint",tint)
	result.set_shader_parameter("texture_scale",scale_value)
	return result

static func leaves(index: int) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = preload("res://hd2d_leaf_card.gdshader")
	var texture := atlas_part("foliage",index)
	if texture != null: result.set_shader_parameter("leaf_texture",texture)
	return result
