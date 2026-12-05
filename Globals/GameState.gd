extends Node

const SAVE_PATH := "user://submarine-runner.json"
var best_score: float = 0
var num_plays: int = 0

func _ready() -> void:
    var save_file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if save_file:
        var json := JSON.new()
        var line := save_file.get_line()
        var parse_result = json.parse(line)
        if parse_result != OK:
            print("JSON Parse Error: ", json.get_error_message(), " in ", line, " at line ", json.get_error_line())
        else:
            var data = json.data
            if data["best_score"]:
                best_score = data["best_score"]
            if data["num_plays"]:
                num_plays = data["num_plays"]

func add_score(new_score: float) -> void:
    num_plays += 1
    best_score = max(best_score, new_score)
    var save_file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    save_file.store_line(
        JSON.stringify({
            "best_score": best_score,
            "num_plays": num_plays
        })
    )
