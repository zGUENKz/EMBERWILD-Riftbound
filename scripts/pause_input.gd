extends Node

signal pause_requested
signal application_paused

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
    if Input.is_action_just_pressed("pause"):
        pause_requested.emit()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        pause_requested.emit()
    elif what == NOTIFICATION_APPLICATION_PAUSED:
        application_paused.emit()
