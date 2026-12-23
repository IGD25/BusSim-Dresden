extends Node
## Grafik: Umgebung, Himmel, Sonne, Tageszeit, Wetter, Grafikstufen und Straßenlicht bei Nacht.

const LAYER_SUN := 4
const LAYER_MAPLIGHT := 8
const STREET_LIGHTS := 24     # echte Lichtquellen nahe der Kamera (die übrigen Laternen leuchten nur)
const STREET_LIGHTS_MAX := 48 # bei „Maximal“
const Q_MAX := 4

const QUALITY_NAMES := ["Niedrig", "Mittel", "Hoch", "Ultra", "Maximal"]
const TIME_NAMES := ["Tag", "Abend", "Nacht", "Tageszyklus"]

var env: Environment
var env_flat: Environment
var world_env: WorldEnvironment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var map_light: DirectionalLight3D
var cam_attr: CameraAttributesPractical
var quality := 2
var time_mode := 0
var night := 0.0
var wetness := 0.0
var cycle_t := 0.3            # Tageszyklus: 0..1 = ein Tag (0,25 Morgen, 0,5 Mittag)
var cycle_len := 1200.0       # Sekunden pro Tag im Zyklus
var city
var lights: Array = []
var light_tick := 0.0
var cloud_t := 0.0
var cloud_off := Vector2.ZERO
var cycle_tick := 0.0
var rain: GPUParticles3D


func setup(parent: Node3D) -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00035
	env.fog_aerial_perspective = 0.7
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_bloom = 0.015
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.03
	env.adjustment_contrast = 1.05
	world_env.environment = env
	parent.add_child(world_env)
	env_flat = Environment.new()
	env_flat.background_mode = Environment.BG_COLOR
	env_flat.background_color = Color(0.25, 0.3, 0.25)
	env_flat.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_flat.ambient_light_color = Color(1, 1, 1)
	env_flat.ambient_light_energy = 0.55
	env_flat.tonemap_mode = Environment.TONE_MAPPER_LINEAR

	sun = DirectionalLight3D.new()
	sun.layers = LAYER_SUN
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	sun.light_angular_distance = 0.6
	parent.add_child(sun)
	# Zusätzliches Licht nur für die Karten (ohne Schatten, damit die Karten billig bleiben)
	map_light = DirectionalLight3D.new()
	map_light.layers = LAYER_MAPLIGHT
	map_light.rotation_degrees = Vector3(-70.0, 30.0, 0.0)
	map_light.light_energy = 0.7
	parent.add_child(map_light)

	cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = false
	cam_attr.dof_blur_far_distance = 900.0
	cam_attr.dof_blur_far_transition = 600.0
	cam_attr.dof_blur_amount = 0.04
	world_env.camera_attributes = cam_attr

	# Regen: Tropfen fallen in einem Kasten um die Kamera
	rain = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(35.0, 1.0, 35.0)
	pm.direction = Vector3(0.05, -1.0, 0.02)
	pm.spread = 3.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.particle_flag_align_y = true
	rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.7)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(0.75, 0.8, 0.9, 0.35)
	rm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	rm.billboard_keep_scale = true
	q.material = rm
	rain.draw_pass_1 = q
	rain.lifetime = 1.3
	rain.amount = 4000
	rain.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 60, 80))
	rain.emitting = false
	rain.visible = false
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.local_coords = false
	parent.add_child(rain)

	for i in range(STREET_LIGHTS_MAX):
		var l := OmniLight3D.new()
		l.omni_range = 22.0
		l.omni_attenuation = 1.4
		l.light_color = Color(1.0, 0.79, 0.58)
		l.light_energy = 0.0
		l.shadow_enabled = false
		l.visible = false
		parent.add_child(l)
		lights.append(l)


func apply_quality(q: int, vp: Viewport) -> void:
	quality = clampi(q, 0, Q_MAX)
	var mx := quality >= 4
	var shadow_sizes := [1024, 2048, 4096, 4096, 8192]
	RenderingServer.directional_shadow_atlas_set_size(shadow_sizes[quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH,
		RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][quality])
	sun.shadow_enabled = quality >= 1
	sun.directional_shadow_max_distance = [100.0, 160.0, 320.0, 520.0, 900.0][quality]
	sun.directional_shadow_blend_splits = quality >= 2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality == 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	env.ssao_enabled = quality >= 2
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	RenderingServer.environment_set_ssao_quality(
		[RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
		RenderingServer.ENV_SSAO_QUALITY_HIGH, RenderingServer.ENV_SSAO_QUALITY_ULTRA][quality], true, 0.5, 2, 50.0, 300.0)
	env.ssil_enabled = quality >= 3
	RenderingServer.environment_set_ssil_quality(
		RenderingServer.ENV_SSIL_QUALITY_HIGH if mx else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
	env.ssr_enabled = quality >= 3
	env.ssr_max_steps = 128 if mx else 48
	# Maximal: echte Lichtverteilung (SDFGI), Licht prallt von Hauswänden und Straße ab
	env.sdfgi_enabled = mx
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = true
	env.sdfgi_cascades = 6
	env.sdfgi_min_cell_size = 0.4
	env.sdfgi_energy = 1.0
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_64 if mx else RenderingServer.ENV_SDFGI_RAY_COUNT_16)
	RenderingServer.environment_set_volumetric_fog_volume_size(128 if mx else 64, 128 if mx else 64)
	(env.sky as Sky).radiance_size = Sky.RADIANCE_SIZE_256 if mx else Sky.RADIANCE_SIZE_128
	env.ssr_fade_out = 1.6
	env.volumetric_fog_enabled = quality >= 3
	_update_haze()
	env.volumetric_fog_length = 260.0
	env.volumetric_fog_anisotropy = 0.6
	env.glow_enabled = quality >= 1
	cam_attr.dof_blur_far_enabled = quality >= 3
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_8X][quality]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.mesh_lod_threshold = [4.0, 2.0, 1.0, 0.5, 0.0][quality]
	vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_4X,
		Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][quality]
	vp.use_debanding = quality >= 3
	for i in range(lights.size()):
		var l: OmniLight3D = lights[i]
		l.visible = quality >= 1 and night > 0.2 and i < _light_count()
	if rain:
		rain.amount = [600, 1500, 4000, 6000, 10000][quality]


func _light_count() -> int:
	return STREET_LIGHTS_MAX if quality >= 4 else STREET_LIGHTS


# Im Trockenen bleiben auch auf Ultra die Häuser in der Ferne klar.
func _update_haze() -> void:
	env.volumetric_fog_density = lerpf(0.0007, 0.0024, wetness)
	env.fog_density = lerpf(0.00028, 0.00105, wetness)


func set_time_mode(m: int) -> void:
	time_mode = clampi(m, 0, 3)
	match time_mode:
		0:
			_apply_time(0.45)
		1:
			_apply_time(0.727)
		2:
			_apply_time(0.98)
		3:
			_apply_time(cycle_t)


func set_wetness(w: float) -> void:
	wetness = clampf(w, 0.0, 1.0)
	if rain:
		rain.amount = [600, 1500, 4000, 6000, 10000][quality]
		rain.emitting = wetness > 0.5
		rain.visible = wetness > 0.5
	if city:
		city.set_ambience(night, wetness)


## t: Tageszeit 0..1 (0 = Mitternacht, 0,25 = Sonnenaufgang, 0,5 = Mittag, 0,75 = Sonnenuntergang)
func _apply_time(t: float) -> void:
	var elev: float = sin((t - 0.25) * TAU) * 52.0           # Grad über dem Horizont
	var az: float = 90.0 + t * 360.0
	var day: float = clampf((elev + 4.0) / 14.0, 0.0, 1.0)    # 0 Nacht, 1 Tag
	var golden := (1.0 - smoothstep(0.0, 16.0, absf(elev - 6.0))) * day
	night = 1.0 - day
	if elev > -4.0:
		sun.rotation_degrees = Vector3(-maxf(elev, 3.0), az, 0.0)
		sun.light_color = Color(1.0, 0.96, 0.9).lerp(Color(1.0, 0.6, 0.32), golden)
		sun.light_energy = lerpf(0.25, 1.85, day) * (1.0 - wetness * 0.72)
	else:
		# Mond
		sun.rotation_degrees = Vector3(-38.0, az + 180.0, 0.0)
		sun.light_color = Color(0.55, 0.66, 1.0)
		sun.light_energy = 0.32 * (1.0 - 0.55 * wetness)
	var zen_day := Color(0.15, 0.38, 0.70)
	var hor_day := Color(0.76, 0.85, 0.92)
	var zen_gold := Color(0.17, 0.23, 0.49)
	var hor_gold := Color(1.0, 0.61, 0.34)
	var zen_night := Color(0.015, 0.025, 0.06)
	var hor_night := Color(0.145, 0.17, 0.25)
	var zen: Color = zen_night.lerp(zen_day.lerp(zen_gold, golden), day)
	var hor: Color = hor_night.lerp(hor_day.lerp(hor_gold, golden), day)
	if wetness > 0.0:
		var grey := Color(0.5, 0.53, 0.57) * lerpf(0.15, 1.0, day)
		zen = zen.lerp(grey, wetness * 0.8)
		hor = hor.lerp(grey * 1.1, wetness * 0.8)
	sky_mat.set_shader_parameter("zenith", zen)
	sky_mat.set_shader_parameter("horizon", hor)
	sky_mat.set_shader_parameter("ground_col", hor * 0.45)
	sky_mat.set_shader_parameter("sun_col", sun.light_color)
	sky_mat.set_shader_parameter("night", night)
	sky_mat.set_shader_parameter("cloud_cover", lerpf(0.51, 0.93, wetness))
	sky_mat.set_shader_parameter("overcast", wetness)
	sky_mat.set_shader_parameter("dusk", golden)
	sky_mat.set_shader_parameter("cloud_lit", Color(1.0, 0.97, 0.93).lerp(Color(1.0, 0.7, 0.5), golden) * lerpf(0.08, 1.0, day))
	sky_mat.set_shader_parameter("cloud_shade", Color(0.55, 0.6, 0.68).lerp(Color(0.45, 0.35, 0.42), golden) * lerpf(0.05, 1.0, day))
	# Streulicht der Stadt hält Bus und Bordsteine auch abseits der Laternen erkennbar.
	env.ambient_light_color = Color(0.35, 0.40, 0.52)
	env.ambient_light_sky_contribution = 1.0 - 0.60 * night
	env.ambient_light_energy = lerpf(0.95, 1.0, day) + 0.18 * wetness
	env.fog_light_color = hor
	_update_haze()
	env.volumetric_fog_albedo = hor
	env_flat.ambient_light_energy = lerpf(0.35, 0.6, day)
	map_light.light_energy = lerpf(0.15, 0.7, day)
	if city:
		city.set_ambience(night, wetness)
	for i in range(lights.size()):
		(lights[i] as OmniLight3D).visible = quality >= 1 and night > 0.2 and i < _light_count()


func update(dt: float, cam_pos: Vector3) -> void:
	if time_mode == 3:
		cycle_t = fposmod(cycle_t + dt / cycle_len, 1.0)
		cycle_tick -= dt
		if cycle_tick <= 0.0:
			cycle_tick = 1.0
			_apply_time(cycle_t)
	cloud_t += dt
	if cloud_t > 2.0:
		cloud_t = 0.0
		cloud_off += Vector2(0.004, 0.0015)
		sky_mat.set_shader_parameter("cloud_offset", cloud_off)
	if rain and rain.visible:
		rain.global_position = cam_pos + Vector3(0.0, 16.0, 0.0)
	if city and city.streets:
		city.streets.refresh(cam_pos)
	_update_street_lights(dt, cam_pos)


func _update_street_lights(dt: float, cam_pos: Vector3) -> void:
	if city == null or night < 0.2 or quality < 1:
		return
	light_tick -= dt
	if light_tick > 0.0:
		return
	light_tick = 0.5
	var heads: PackedVector3Array = city.lamp_heads
	var best: Array = []
	var r2: float = 180.0 * 180.0
	for p in heads:
		var d: float = (p - cam_pos).length_squared()
		if d < r2:
			best.append([d, p])
	best.sort_custom(func(a, b): return a[0] < b[0])
	for i in range(lights.size()):
		var l: OmniLight3D = lights[i]
		if i < best.size() and i < _light_count():
			l.global_position = best[i][1] + Vector3(0.0, -0.4, 0.0)
			l.light_energy = 2.8 * night
			l.visible = true
		else:
			l.visible = false
