class_name ClassicSessionConfig
extends RefCounted

enum Difficulty { EASY, NORMAL, HARD }
enum Exercise { BASIC, GRIDSHOT, MICROSHOT, TRACKING }

const MIN_DURATION_SECONDS: int = 1
const MAX_DURATION_SECONDS: int = 3600
const POINTS_PER_HIT: int = 100
const POINTS_PER_MISS: int = 25
const TARGET_LIFETIMES: Dictionary[int, float] = {
	Difficulty.EASY: 4.5,
	Difficulty.NORMAL: 3.0,
	Difficulty.HARD: 1.5,
}

var duration_seconds: int
var difficulty: Difficulty
var exercise: Exercise
var seed_value: int


static func create(duration: Variant, level: Variant, mode: Variant = Exercise.BASIC, seed: int = 0) -> ClassicSessionConfig:
	if not duration is int or duration < MIN_DURATION_SECONDS or duration > MAX_DURATION_SECONDS:
		return null
	if not level is int or not TARGET_LIFETIMES.has(level):
		return null
	if not mode is int or mode not in [Exercise.BASIC, Exercise.GRIDSHOT, Exercise.MICROSHOT, Exercise.TRACKING]:
		return null
	var config := ClassicSessionConfig.new()
	config.duration_seconds = duration
	config.difficulty = level as Difficulty
	config.exercise = mode as Exercise
	config.seed_value = seed
	return config


func target_lifetime_seconds() -> float:
	return TARGET_LIFETIMES[difficulty]


static func score(hits: int, misses: int) -> int:
	return maxi(0, hits * POINTS_PER_HIT - misses * POINTS_PER_MISS)
