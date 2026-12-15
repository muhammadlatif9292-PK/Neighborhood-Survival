class_name SafeAreaLayout
extends Node

signal layout_changed

const FALLBACK_CANVAS_SIZE := Vector2(1612.0, 720.0)
const FALLBACK_DPI_DEFAULT := 320.0
const CUTOUT_MARGIN_DP_DEFAULT := 8.0

var _dpi: float = FALLBACK_DPI_DEFAULT
var _scale: float = 2.0
var _safe_rect: Rect2 = Rect2(Vector2(16.0, 16.0), Vector2(1580.0, 688.0))
var _cutout_rects: Array[Rect2] = []


func _init() -> void:
	recompute()


func _ready() -> void:
	var win := get_window()
	if win != null and not win.size_changed.is_connected(Callable(self, "recompute")):
		win.size_changed.connect(Callable(self, "recompute"))
	var tuning := _get_tuning()
	if tuning != null and tuning.has_signal("reloaded"):
		if not tuning.is_connected("reloaded", Callable(self, "_on_tuning_reloaded")):
			tuning.connect("reloaded", Callable(self, "_on_tuning_reloaded"))
	recompute()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		recompute()


func recompute() -> void:
	var fallback_dpi := _get_ui_float("fallback_dpi", FALLBACK_DPI_DEFAULT)
	if fallback_dpi <= 0.0:
		fallback_dpi = FALLBACK_DPI_DEFAULT
	var reported_dpi := float(DisplayServer.screen_get_dpi())
	_dpi = maxf(reported_dpi, fallback_dpi)
	_scale = maxf(2.0, _dpi / 160.0)

	var canvas_size := _get_canvas_size()
	var full_rect := Rect2(Vector2.ZERO, canvas_size)

	var base_safe := full_rect
	var raw_safe: Rect2i = DisplayServer.get_display_safe_area()
	if raw_safe.size.x > 0 and raw_safe.size.y > 0:
		var candidate := Rect2(Vector2(raw_safe.position), Vector2(raw_safe.size))
		var clipped := full_rect.intersection(candidate)
		if clipped.size.x > 0.0 and clipped.size.y > 0.0:
			base_safe = clipped

	var margin_dp := _get_ui_float("cutout_margin_dp", CUTOUT_MARGIN_DP_DEFAULT)
	var margin_px := dp_to_px(maxf(0.0, margin_dp))
	var inset := base_safe.grow(-margin_px)
	if inset.size.x < 0.0:
		inset.size.x = 0.0
	if inset.size.y < 0.0:
		inset.size.y = 0.0
	_safe_rect = full_rect.intersection(inset)

	_cutout_rects.clear()
	var raw_cutouts := DisplayServer.get_display_cutouts()
	for c in raw_cutouts:
		var clipped_cutout := full_rect.intersection(c)
		if clipped_cutout.size.x > 0.0 and clipped_cutout.size.y > 0.0:
			_cutout_rects.append(clipped_cutout)

	layout_changed.emit()


func get_safe_rect() -> Rect2:
	return _safe_rect


func get_cutout_rects() -> Array[Rect2]:
	return _cutout_rects.duplicate()


func get_dpi() -> float:
	return _dpi


func get_scale() -> float:
	return _scale


func dp_to_px(dp: float) -> float:
	return dp * _scale


func _get_canvas_size() -> Vector2:
	if is_inside_tree():
		var vp := get_viewport()
		if vp != null:
			var sz := vp.get_visible_rect().size
			if sz.x > 0.0 and sz.y > 0.0:
				return sz
	var win_sz := DisplayServer.window_get_size()
	if win_sz.x > 0 and win_sz.y > 0:
		return Vector2(win_sz)
	return FALLBACK_CANVAS_SIZE


func _on_tuning_reloaded(_ok: bool) -> void:
	recompute()


func _get_tuning() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/Tuning")


func _get_ui_float(field: String, fallback: float) -> float:
	var tuning := _get_tuning()
	if tuning != null and tuning.has_method("get_float"):
		return float(tuning.call("get_float", "ui." + field, fallback))
	return fallback
