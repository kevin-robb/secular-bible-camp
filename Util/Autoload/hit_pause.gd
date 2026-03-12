extends Node

var active_timers: Array[SlowdownTimer] = []
var current_slow_sources : Dictionary[Node, float] = {}

func add_slow_down(amount: float, source: Node) -> void:
	current_slow_sources[source] = amount
	calc_slowdown()


func remove_slow_down(source: Node) -> void:
	current_slow_sources.erase(source)
	calc_slowdown()


func slow_down_timer(amount: float, time: float = -1) -> void:
	var timer: SlowdownTimer = SlowdownTimer.new(time, amount)
	timer.timeout.connect(on_slowdown_timeout)
	active_timers.append(timer)
	calc_slowdown()


func _process(delta: float) -> void:
	for timer: SlowdownTimer in active_timers:
		timer.tick(delta)
	calc_slowdown()


func calc_slowdown() -> void:
	var total: float = 1.0
	for timer: SlowdownTimer in active_timers:
		total *= timer.amount
	
	for source: Node in current_slow_sources.keys():
		if source && is_instance_valid(source):
			total *= current_slow_sources[source]
		else:
			current_slow_sources.erase(source)
	
	Engine.time_scale = total


func on_slowdown_timeout(timer: SlowdownTimer) -> void:
	Engine.time_scale += timer.amount
	active_timers.erase(timer)


class SlowdownTimer:
	signal timeout(timer: SlowdownTimer)
	
	var time : float
	var current_time : float
	var amount : float
	
	
	func _init(t: float, a: float) -> void:
		self.time = t
		self.amount = a
	
	
	func tick(delta: float) -> void:
		current_time += (delta / Engine.time_scale)
		
		if current_time >= time:
			timeout.emit(self)
