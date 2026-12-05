extends Control

@onready var game_state_container = %GameStateContainer
@onready var best_score_label: Label = %BestScoreLabel
@onready var num_plays_label: Label = %NumPlaysLabel


func _ready() -> void:
    update_labels()

func _process(delta: float) -> void:
    if Input.is_action_pressed("start_game"):
        _on_play_button_pressed()

func _on_play_button_pressed() -> void:
    get_tree().change_scene_to_file("res://Main/MainWithUI.tscn")

func update_labels() -> void:
    if GameState.num_plays == 0:
        game_state_container.visible = false
    else:
        game_state_container.visible = true
        best_score_label.text = "Best Score: %.2f" % GameState.best_score
        num_plays_label.text = "# of Plays: %d" % GameState.num_plays
