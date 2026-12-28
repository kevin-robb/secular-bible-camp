class_name FitScrollContainer
extends ScrollContainer
## Vertical ScrollContainer that's as tall as its content, and only scrolls once the panel it's in
## would no longer fit on screen (e.g. with a large font size).

## Space to leave between the panel and the top/bottom of the screen
const SCREEN_MARGIN: float = 16.0

## Outermost container that must fit on screen
@export var panel: Container

var _fit_queued: bool = false


func _ready() -> void:
	assert(panel, "Must set panel reference")
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true # keep the focused control visible during controller navigation
	get_viewport().size_changed.connect(_queue_fit)
	panel.minimum_size_changed.connect(_queue_fit)
	(get_child(0) as Control).minimum_size_changed.connect(_queue_fit)
	_queue_fit()


func _queue_fit() -> void:
	if not _fit_queued:
		_fit_queued = true
		_fit.call_deferred()


func _fit() -> void:
	_fit_queued = false
	var content_height: float = (get_child(0) as Control).get_combined_minimum_size().y
	var other_height: float = panel.get_combined_minimum_size().y - get_combined_minimum_size().y
	var available: float = get_viewport_rect().size.y - 2 * SCREEN_MARGIN - other_height
	custom_minimum_size.y = maxf(0.0, minf(content_height, available))
	panel.reset_size() # shrink back to fit, if the content got smaller
