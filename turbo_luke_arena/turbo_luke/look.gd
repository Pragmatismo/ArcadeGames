extends RefCounted
## The look of the game in one place: materials, the level's colours and the sky.
## Every material made here follows the level's palette, so a level only has to name its colours.

const SHADERS := {
	"sky": preload("art/sky.gdshader"),
	"ground": preload("art/ground.gdshader"),
	"wall": preload("art/wall.gdshader"),
	"paint": preload("art/paint.gdshader"),
	"hero": preload("art/hero.gdshader"),
	"many": preload("art/paint_many.gdshader"),
	"crystal": preload("art/crystal.gdshader"),
	"glass": preload("art/glass.gdshader"),
	"city": preload("art/city.gdshader"),
	"board": preload("art/board.gdshader"),
	"sprite": preload("art/sprite.gdshader"),
	"chunk": preload("art/chunk.gdshader"),
	"jet": preload("art/jet.gdshader"),
	"flame": preload("art/flame.gdshader"),
	"blob": preload("art/blob.gdshader"),
	"halo": preload("art/halo.gdshader"),
	"scarf": preload("art/scarf.gdshader"),
}
const SKY := preload("art/sky.png")
const RIDGE := preload("art/ridge.png")
const GRAIN := preload("art/grain.png")
const PUFFS := preload("art/puffs.png")
const DECALS := preload("art/decals.png")
const ADS := preload("art/ads.png")

var all: Array[WeakRef] = []
var now := {}
var level := {}
var env: Environment
var shared := {}

static func v3(c) -> Vector3:
	c = Color(c)
	return Vector3(c.r, c.g, c.b)

## A material that keeps up with the level's colours. Anything named in keep is left as given.
func mat(kind: String, settings := {}, keep := []) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADERS[kind]
	all.append(weakref(m))
	if keep:
		m.set_meta("keep", keep)
	_dress(m)
	for k in settings:
		m.set_shader_parameter(k, settings[k])
	return m

## The same, but only one of each kind is ever made.
func one(kind: String) -> ShaderMaterial:
	if not shared.has(kind):
		shared[kind] = mat(kind)
	return shared[kind]

func _dress(m: ShaderMaterial) -> void:
	var keep: Array = m.get_meta("keep", [])
	for k in now:
		if not k in keep:
			m.set_shader_parameter(k, now[k])

func wear(lv: Dictionary) -> void:
	level = lv
	now = {
		"sky_low": v3(level.sky[0]), "sky_mid": v3(level.sky[1]), "sky_top": v3(level.sky[2]),
		"sun_hi": v3(level.sun[0]), "sun_lo": v3(level.sun[1]),
		"haze_c": v3(level.haze), "shade_c": v3(level.shade), "grid_c": v3(level.grid),
		"zig_c": v3(level.zig), "cloud_lit": v3(level.cloud[0]), "cloud_dark": v3(level.cloud[1]),
		"plain_c": v3(level.ground[0]),
		"grain": GRAIN, "clouds": SKY, "ridge": RIDGE, "puffs": PUFFS, "decals": DECALS, "ads": ADS,
	}
	var left: Array[WeakRef] = []
	for r in all:
		var m = r.get_ref()
		if m:
			_dress(m)
			left.append(r)
	all = left

func sky() -> WorldEnvironment:
	var s := Sky.new()
	s.sky_material = mat("sky")
	s.radiance_size = Sky.RADIANCE_SIZE_32 # nothing is lit by it, so keep it tiny
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	return we
