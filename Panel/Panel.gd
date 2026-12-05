extends Control

@export var player: Player

@onready var score_label: Label = %ScoreLabel
@onready var speed_label: Label = %SpeedLabel


func _ready() -> void:
    update_labels()

func _process(_delta: float) -> void:
    update_labels()

func update_labels() -> void:
    score_label.text = "Score: %.2f m" % player.progress
    speed_label.text = "Speed: %.2f m/s" % player.forward_speed
