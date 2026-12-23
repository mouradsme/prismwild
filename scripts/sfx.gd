extends Node
## Small pooled sound player.

var _s := {}
var _pool := []
var _k := 0
var _music: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["step", "jump", "land", "dash", "glide", "grab", "splash", "swing", "cast", "hit", "hurt", "fire", "water", "zap", "boom", "steam", "slam", "hop", "defeat", "switch", "level", "pickup", "chest", "waypoint", "ui"]:
		var p := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(p): _s[n] = load(p)
	for i in 12:
		var a := AudioStreamPlayer.new(); add_child(a); _pool.append(a)
	_music = AudioStreamPlayer.new(); add_child(_music)
	if ResourceLoader.exists("res://assets/audio/music.ogg"):
		var m: AudioStreamOggVorbis = load("res://assets/audio/music.ogg")
		m.loop = true
		_music.stream = m
		_music.play()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not _s.has(n) or Game.sound <= .01: return
	var a: AudioStreamPlayer = _pool[_k]
	_k = (_k + 1) % _pool.size()
	a.stream = _s[n]; a.volume_db = db + linear_to_db(Game.sound); a.pitch_scale = pitch
	a.play()

func _process(_dt: float) -> void:
	_music.volume_db = linear_to_db(maxf(.0001, Game.music)) - 9
