class_name NumberFormat
extends RefCounted
## Skracanie dużych liczb do wyświetlania (1.2K, 3.4M ...).

const _SUFFIXES: PackedStringArray = ["", "K", "M", "B", "T"]


static func short(value: float) -> String:
	var abs_value := absf(value)
	if abs_value < 10.0:
		# Liczby całkowite bez miejsc po przecinku (3, a nie 3.0).
		if is_equal_approx(value, roundf(value)):
			return str(roundi(value))
		return "%.1f" % value
	if abs_value < 1000.0:
		return str(roundi(value))
	var index := 0
	var scaled := value
	while absf(scaled) >= 1000.0 and index < _SUFFIXES.size() - 1:
		scaled /= 1000.0
		index += 1
	if absf(scaled) >= 1000.0:
		# GDScript nie ma formatu %e, więc zapis naukowy składamy ręcznie.
		var exponent := floori(log(abs_value) / log(10.0))
		return "%.2fe%d" % [value / pow(10.0, exponent), exponent]
	return "%.2f%s" % [scaled, _SUFFIXES[index]]
