extends TestCase


func test_small_amounts_add_up_exactly() -> void:
	var coins: BigNumber = BigNumber.zero()
	for i: int in 1000:
		coins = coins.plus(BigNumber.from_float(1.0))
	check_number(coins, "1e3", "1 added 1000 times")
	var tenths: BigNumber = BigNumber.zero()
	for i: int in 10:
		tenths = tenths.plus(BigNumber.from_float(0.1))
	check_number(tenths, "1e0", "0.1 added 10 times")


func test_normalizes_around_powers_of_ten() -> void:
	for power: int in range(-20, 21):
		var number: BigNumber = BigNumber.from_float(pow(10.0, power))
		check_number(number, "1e%d" % power, "10^%d" % power)
	check_number(BigNumber.from_float(999.99999999999999), "1e3", "rounds up to 1000")
	check_number(BigNumber.new(1234.5, 10), "1.2345e13", "large mantissa")
	check_number(BigNumber.new(0.00012, 10), "1.2e6", "small mantissa")


func test_very_large_values() -> void:
	var huge: BigNumber = BigNumber.new(5.0, 1_000_000)
	check_number(huge.times(huge), "2.5e2000001", "huge * huge")
	check_number(huge.plus(huge), "1e1000001", "huge + huge")
	check_number(huge.divided_by(BigNumber.new(2.0, 999_999)), "2.5e1", "huge / huge")
	check(huge.minus(huge).is_zero(), "huge - huge is 0")
	check(huge.plus(BigNumber.from_float(1.0)).is_equal(huge), "adding 1 changes nothing")
	check(huge.compare_to(BigNumber.from_float(1.0e308)) > 0, "beats the largest floats")
	check_equal(huge.to_float(), INF, "to_float overflows to infinity")
	check_number(BigNumber.from_float(1.7e308), "1.7e308", "near the float limit")


func test_very_small_values() -> void:
	var tiny: BigNumber = BigNumber.new(4.0, -1_000_000)
	check_number(tiny.times(tiny), "1.6e-1999999", "tiny * tiny")
	check_number(tiny.plus(tiny), "8e-1000000", "tiny + tiny")
	check(not tiny.is_zero(), "tiny is not 0")
	check(tiny.compare_to(BigNumber.zero()) > 0, "tiny is above 0")
	check(tiny.negated().compare_to(BigNumber.zero()) < 0, "negative tiny is below 0")
	check_equal(tiny.to_float(), 0.0, "to_float underflows to 0")
	check_number(BigNumber.from_float(3.0e-300), "3e-300", "small float")
	# Built with pow() because GDScript reads literals this small as 0.
	check_number(BigNumber.from_float(pow(2.0, -1022)), "2.225073858507e-308",
			"smallest full-precision float")
	check_number(BigNumber.from_float(pow(2.0, -1074)), "4.940656458412e-324",
			"smallest float of all")


func test_large_and_small_together() -> void:
	var huge: BigNumber = BigNumber.new(1.0, 500)
	var tiny: BigNumber = BigNumber.new(1.0, -500)
	check_number(huge.times(tiny), "1e0", "huge * tiny")
	check(huge.plus(tiny).is_equal(huge), "huge + tiny")
	check(tiny.plus(huge).is_equal(huge), "tiny + huge")
	check(huge.is_at_least(tiny) and not tiny.is_at_least(huge), "ordering")


func test_comparison_with_negatives() -> void:
	var ordered: Array[String] = ["-1e5", "-2e1", "-1e1", "-1e-5", "0e0", "1e-5", "1e1", "2e1", "1e5"]
	for i: int in ordered.size():
		for j: int in ordered.size():
			var left: BigNumber = BigNumber.from_save_string(ordered[i])
			var right: BigNumber = BigNumber.from_save_string(ordered[j])
			check_equal(signi(left.compare_to(right)), signi(i - j),
					"%s vs %s" % [ordered[i], ordered[j]])


func test_powers() -> void:
	var two: BigNumber = BigNumber.from_float(2.0)
	check_number(two.to_power(0), "1e0", "2^0")
	check_number(two.to_power(10), "1.024e3", "2^10")
	check_number(two.to_power(40), "1.099511627776e12", "2^40")
	var big: BigNumber = two.to_power(10_000)
	check_equal(big.exponent, 3010, "2^10000 exponent")
	check(absf(big.mantissa - 1.99506311688) < 1.0e-6, "2^10000 mantissa: %s" % big)


func test_save_text_round_trip() -> void:
	for text: String in ["0e0", "1.234567890123e45", "-7.5e-900", "9.999999999999e1000000"]:
		var number: BigNumber = BigNumber.from_save_string(text)
		var restored: BigNumber = BigNumber.from_save_string(number.to_save_string())
		check(restored.is_equal(number), "%s became %s" % [text, restored])
	for text: String in ["", "12", "e5", "abce2", "1e", "1e2e3", "infe1", "nane1"]:
		check(BigNumber.from_save_string(text) == null, "'%s' is rejected" % text)


func test_readable_format() -> void:
	var expected: Dictionary[String, String] = {
		"0e0": "0", "1e0": "1", "9.5e0": "9.5", "1.15e0": "1.15", "2.5e-1": "0.25",
		"1e1": "10", "9.99999e2": "999.99", "1e3": "1K", "1.28e3": "1.28K",
		"1.25e4": "12.5K", "9.99999e5": "999K", "2.5e6": "2.5M", "1e9": "1B",
		"7.77e14": "777T", "1e15": "1.00e15", "1.239e45": "1.23e45",
		"5e1000000": "5.00e1000000", "3e-3": "3.00e-3", "4e-1000000": "4.00e-1000000",
		"-1.5e3": "-1.5K",
	}
	for text: String in expected:
		check_equal(NumberFormatter.format(BigNumber.from_save_string(text)),
				expected[text], "format of %s" % text)
