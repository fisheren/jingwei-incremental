class_name NumberFormatter
extends RefCounted

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi"]


static func format_number(value: float) -> String:
	var abs_val: float = absf(value)
	if abs_val < 1000.0:
		if is_equal_approx(value, roundf(value)):
			return str(int(roundf(value)))
		return "%.1f" % value

	var tier: int = 0
	var scaled: float = value
	while absf(scaled) >= 1000.0 and tier < SUFFIXES.size() - 1:
		scaled /= 1000.0
		tier += 1

	if absf(scaled) >= 100.0:
		return "%.1f%s" % [scaled, SUFFIXES[tier]]
	return "%.2f%s" % [scaled, SUFFIXES[tier]]
