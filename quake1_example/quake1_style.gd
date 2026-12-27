## An extension that has Quake1-like features
extends QmapbspWorldImporterScene
class_name QmapbspWorldImporterQuake1Style

var surface_shader : QmapbspQuake1StyleShader
var specials : Dictionary # <name : ShaderMaterial>

# the BSP may list frames out of order. All members of a group share one material
class AnimationFrames :
	var material := ShaderMaterial.new()
	var colors : Dictionary[int, Image]
	var masks : Dictionary[int, Image]

var _animations : Dictionary[String, AnimationFrames]

func _begin() -> void :
	surface_shader = QmapbspQuake1StyleShader.new()
	_animations.clear()

func _texture_your_bsp_texture(
	index : int, texture_name : String,
	texture : Image, texture_meta : Image
) -> Array :
	if texture_name.begins_with('sky') :
		var sky_fg : Image = Image.create(
			texture.get_width() / 2,
			texture.get_height(), false, texture.get_format()
		)
		
		sky_fg.blit_rect(texture, Rect2i(Vector2(), sky_fg.get_size()), Vector2i())
		
		sky_fg.convert(Image.FORMAT_RGBA8)
		var alpha0 := Color(0.0, 0.0, 0.0, 0.0)
		var calpha := Color(0.0, 0.0, 0.0, 1.0)
		for x in sky_fg.get_width() :
			for y in sky_fg.get_width() :
				if sky_fg.get_pixel(x, y).is_equal_approx(calpha) :
					sky_fg.set_pixel(x, y, alpha0)
		
		var sky_bg : Image = Image.create(
			texture.get_width() / 2,
			texture.get_height(), false, texture.get_format()
		)
		
		sky_bg.blit_rect(texture, Rect2i(Vector2(texture.get_width() / 2, 0), sky_fg.get_size()), Vector2i())
		
		sky_bg.generate_mipmaps()
		sky_fg.generate_mipmaps()
		sky_fg.fix_alpha_edges()
		
		var tex_fg := ImageTexture.create_from_image(sky_fg)
		var tex_bg := ImageTexture.create_from_image(sky_bg)
		
		var sky : ShaderMaterial = specials.get(texture_name)
		if !sky :
			sky = load("res://quake1_example/material/sky.tres")
			sky.set_shader_parameter(&'skytex_fg', tex_fg)
			sky.set_shader_parameter(&'skytex_bg', tex_bg)
			
			specials[texture_name] = sky
			sky.set_meta(&'sky', true)
		return [sky, tex_fg.get_size()]
	elif texture_name.begins_with('*') :
		var itexture := ImageTexture.create_from_image(texture)
		var fluid : ShaderMaterial = specials.get(texture_name)
		if !fluid :
			fluid = ShaderMaterial.new()
			fluid.shader = preload("res://quake1_example/material/fluid.gdshader")
			fluid.set_shader_parameter(&'tex', itexture)
			fluid.set_meta(&'fluid', true)
			specials[texture_name] = fluid
		return [fluid, itexture.get_size()]
	if texture_name.begins_with("+") and texture_name.length() > 2 :
		var frame := "0123456789abcdefghij".find(texture_name[1].to_lower())
		if frame >= 0 :
			var group := texture_name.substr(2)
			if !_animations.has(group) :
				_animations[group] = AnimationFrames.new()
				_animations[group].material.shader = surface_shader
			var animation := _animations[group]
			animation.colors[frame] = texture
			animation.masks[frame] = texture_meta
			return [animation.material, texture.get_size()]

	var material := ShaderMaterial.new()
	material.shader = surface_shader
	_set_frames(material, [texture], [texture_meta], 1)
	return [material, texture.get_size()]

func _finally() -> void :
	# the last BSP entry can be sky, fluid or missing, idk
	# bypassing the surface path
	for animation in _animations.values() :
		var colors : Array[Image]
		var masks : Array[Image]
		var primary_count := 0
		animation.colors.sort()
		for frame in animation.colors :
			colors.append(animation.colors[frame])
			masks.append(animation.masks[frame])
			if frame < 10 :
				primary_count += 1
		# Treat alternate-only groups as a regular sequence.
		if primary_count == 0 :
			primary_count = colors.size()
		_set_frames(animation.material, colors, masks, primary_count)
	_animations.clear()
	super()

func _set_frames(
	material : ShaderMaterial, colors : Array[Image], masks : Array[Image], primary_count : int
) -> void :
	material.set_shader_parameter(&'tex', _make_layers(colors))
	material.set_shader_parameter(&'texf', _make_layers(masks))
	material.set_shader_parameter(&'frame_count', primary_count)
	material.set_shader_parameter(&'frame_count2', colors.size() - primary_count)

func _make_layers(images : Array[Image]) -> Texture2DArray :
	# BSP colors are RGB8 and masks are L8
	# each array needs a common layer size !
	var size := images[0].get_size()
	for image in images :
		if image.get_size() != size :
			image.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	var layers := Texture2DArray.new()
	if layers.create_from_images(images) != OK :
		push_error("Could not create Quake surface texture array")
		return null
	return layers

func _texture_your_lightmap_texture(lmtex : ImageTexture) -> void :
	RenderingServer.global_shader_parameter_set(
		&'lightmap_tex',
		lmtex
	)
	
func _texture_read_lightmap_texture() -> bool : return true

const UUU := 0.0 # reserved
func _model_put_custom_data(
	# out
	customs : Array,
	
	# in
	texture_index : int,
	lightmap_position : float,
	lightmap_texel : float,
	lights : Color,
	lightstyle : int
) :
	customs[0] = Color(UUU, lightstyle, lightmap_position, lightmap_texel)
	customs[1] = Color(lights)

func _entity_your_mesh(
	ent_id : int,
	model_id : int,
	brush_id : int,
	mesh : ArrayMesh, origin : Vector3,
	region
) -> void :
	super(ent_id, model_id, brush_id, mesh, origin, region)
	
	# z-fighting fix
	if ent_id == 0 : return
	var invf := 1.0 / _get_unit_scale_f() * 0.01
	last_added_meshin.translate(Vector3(invf, invf, invf))

# in the original quake, only 3 hulls used
func _traverse_nodes(model_id : int, hull_id : int) -> bool :
	return hull_id < 3
