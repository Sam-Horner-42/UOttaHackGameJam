class_name GreenScreenVideo
extends VideoStreamPlayer
## Plays a green screen video once with the green removed, then deletes itself.
##
## Make one with [method GreenScreenVideo.create], set its position and size,
## and add it to the scene. Clicks pass straight through it.

const CHROMA_SHADER := preload("res://Shaders/chroma_key.gdshader")

## Volume as a fraction of full volume (0.25 = 25%).
@export_range(0.0, 1.0) var volume_fraction: float = 0.25

## Makes a ready-to-add player for [param video].
static func create(video: VideoStream) -> GreenScreenVideo:
	var player := GreenScreenVideo.new()
	# Expand must be on before the size is set, or the player snaps back
	# to the video's own size.
	player.expand = true
	player.stream = video
	return player

func _ready() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = CHROMA_SHADER
	material = mat
	expand = true  # stretch the video to this node's size
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # never block clicks
	volume = volume_fraction
	finished.connect(queue_free)
	play()
