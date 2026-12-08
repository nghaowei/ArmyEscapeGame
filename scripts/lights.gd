## Generates light textures in code so the prototype needs no image files.
## Swap these for hand-drawn PNGs later if you want a different look.
extends RefCounted

static var _cache := {}


## A flashlight cone pointing along +X, centred in a size x size texture.
## Light2D rotates the texture, so rotating the light aims the beam.
static func cone(size: int, half_angle_deg: float) -> ImageTexture:
	var key := "cone_%d_%d" % [size, int(half_angle_deg)]
	if _cache.has(key):
		return _cache[key]

	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size, size) / 2.0
	var radius := size / 2.0
	var half := deg_to_rad(half_angle_deg)
	var edge_soft := deg_to_rad(5.0)

	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5) - centre
			var d := p.length() / radius
			var v := 0.0
			if d < 1.0:
				var ang := absf(p.angle())
				# Soft edges on the sides of the beam.
				var side := clampf((half - ang) / edge_soft, 0.0, 1.0)
				# Bright near the guard, fading out with distance.
				var falloff := 1.0 - smoothstep(0.0, 1.0, d)
				v = side * falloff
				# Small spill right around the torch so the guard is visible.
				v = maxf(v, (1.0 - smoothstep(0.0, 0.12, d)) * 0.6)
			img.set_pixel(x, y, Color(v, v, v, v))

	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## A round, soft glow (for the player and the exit lamp).
static func radial(size: int) -> ImageTexture:
	var key := "radial_%d" % size
	if _cache.has(key):
		return _cache[key]

	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size, size) / 2.0
	var radius := size / 2.0
	for y in size:
		for x in size:
			var d := (Vector2(x + 0.5, y + 0.5) - centre).length() / radius
			var v := 1.0 - smoothstep(0.0, 1.0, d)
			img.set_pixel(x, y, Color(v, v, v, v))

	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
