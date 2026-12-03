extends RefCounted

const Target = preload("res://training/aim/targets/training_target.gd")
const Pool = preload("res://training/aim/targets/target_pool.gd")
const COLUMNS: int = 3
const ROWS: int = 3
const MAX_CELL_COUNT: int = COLUMNS * ROWS
const DEFAULT_ACTIVE_COUNT: int = 3

class Cell:
	var target: Target
	var appeared_usec: int

var _pool: Pool
var _seed: int
var _active_limit: int
var _rng := RandomNumberGenerator.new()
var _occupied: Dictionary[int, Cell] = {}


func _init(pool: Pool, seed_value: int, active_limit: int = DEFAULT_ACTIVE_COUNT) -> void:
	_pool = pool
	_seed = seed_value
	_active_limit = clampi(active_limit, 1, MAX_CELL_COUNT)
	_rng.seed = _seed


func reset() -> void:
	_pool.clear()
	_occupied.clear()
	_rng.seed = _seed


func fill(lifetime_seconds: float, appeared_usec: int) -> void:
	for index: int in MAX_CELL_COUNT:
		var cell: Cell = _occupied.get(index)
		if cell != null and not cell.target.is_active():
			_occupied.erase(index)
	if _occupied.size() >= _active_limit:
		return

	var free: Array[int] = []
	for index: int in MAX_CELL_COUNT:
		if not _occupied.has(index):
			free.append(index)
	while _occupied.size() < _active_limit and not free.is_empty():
		var index: int = free.pop_at(_rng.randi_range(0, free.size() - 1))
		var target := _pool.spawn(cell_position(index), lifetime_seconds)
		if target == null:
			continue
		var cell := Cell.new()
		cell.target = target
		cell.appeared_usec = appeared_usec
		_occupied[index] = cell


func active_cells() -> Array[int]:
	var indices: Array[int] = []
	for index: int in _occupied:
		if _occupied[index].target.is_active():
			indices.append(index)
	indices.sort()
	return indices


func reference_for(pose: Transform3D) -> Cell:
	var best: Cell
	var best_alignment := -INF
	var direction := -pose.basis.z.normalized()
	for index: int in MAX_CELL_COUNT:
		var cell: Cell = _occupied.get(index)
		if cell == null or not cell.target.is_active():
			continue
		var to_center := cell.target.global_position - pose.origin
		if to_center.is_zero_approx():
			continue
		var alignment := direction.dot(to_center.normalized())
		if alignment > best_alignment:
			best_alignment = alignment
			best = cell
	return best


static func cell_position(index: int) -> Vector3:
	var column := index % COLUMNS
	var row := floori(float(index) / COLUMNS)
	return Vector3((column - 1) * 2.0, 0.8 + row * 1.45, -6.0)
