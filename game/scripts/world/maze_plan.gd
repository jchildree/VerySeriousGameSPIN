extends RefCounted
## Level progression: a list of cube sizes, smallest first. Same seed -> same
## scramble per level (seed + level index), so a restart reproduces the run.

static func generate(_seed_value: int, first_size: int, last_size: int) -> Array:
	var out: Array = []
	for s in range(first_size, last_size + 1):
		out.append(s)
	return out
