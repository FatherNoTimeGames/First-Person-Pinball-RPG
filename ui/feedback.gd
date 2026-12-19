extends Node
## Short generated tones give a second cue when a line has reached full load.
const RATE = 22050
@export_range(-50, 0) var level_db: float = -14.0
var sounds := {}


func _ready() -> void:
	_cache("catch", 740, 72, 0.42)
	_cache("aligned", 920, 1850, 0.28)
	_cache("rt", 560, 945, 0.09)
	_cache("right_full", 935, 1240, 0.16)
	_cache("drop", 390, 165, 0.10)
	_cache("launch", 350, 55, 0.36)
	_cache("hop", 200, 425, 0.085)
	_cache("land", 130, 56, 0.085)
	_cache("bank", 165, 47, 0.21)


func _cache(key: String, start: float, end: float, duration: float) -> void:
	var sound := AudioStreamWAV.new()
	sound.mix_rate = RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var samples := int(duration * RATE)
	data.resize(samples * 2)
	for i in samples:
		var t := float(i) / RATE
		var f := t / duration
		var phase := TAU * t * lerpf(start, end, 0.5 * f)
		var volume := minf(1.0, t * 200.0) * pow(1.0 - f, 2.0)
		data.encode_s16(i * 2, int((sin(phase) + 0.21 * sin(2 * phase)) * volume * 24576))
	sound.data = data
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = level_db
	add_child(player)
	sounds[key] = player


func latch() -> void:
	sounds["rt"].play()


func drop() -> void:
	sounds.drop.play()


func full() -> void:
	sounds["right_full"].play()


func launch() -> void:
	sounds.launch.play()


func rebound() -> void:
	sounds.bank.play()


func hop() -> void:
	sounds.hop.play()


func land() -> void:
	sounds.land.play()


func slowdown(gold: bool) -> void:
	sounds["aligned" if gold else "catch"].play()
