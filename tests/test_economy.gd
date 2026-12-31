extends TestCase

const Result := BuildRules.Result


func test_selling() -> void:
	var simulation: Simulation = new_simulation()
	check(simulation.sell_all().is_zero(), "nothing to sell")
	simulation.inventory.add(&"proton", 7)
	simulation.inventory.add(&"neutron", 3)
	simulation.inventory.add(&"electron", 1)
	check_number(simulation.sell(&"proton", 2), "2e1", "sell only 2")
	check_equal(simulation.inventory.count(&"proton"), 5, "5 protons are left")
	check_number(simulation.sell(&"proton", 99), "5e1", "never more than carried")
	for amount: int in [0, -4]:
		check(simulation.sell(&"neutron", amount).is_zero(), "selling %d" % amount)
	check(simulation.sell(&"electron", 1).is_zero(), "electrons have no buyer")
	check(simulation.sell(&"gold", 1).is_zero(), "unknown item")
	check_number(simulation.sell_all(), "3e1", "sell the rest")
	check_number(simulation.wallet.coins, "1e2", "coins received")
	check_equal(simulation.inventory.item_ids(), [&"electron"] as Array[StringName],
			"electron stays")


func test_affordability() -> void:
	var simulation: Simulation = empty_simulation()
	var offer: ShopOfferDef = CONFIG.find_offer(ASSEMBLER)
	check_number(simulation.wallet.coins, "5e2", "a new game has 500 coins")
	check(simulation.shop.can_afford(offer), "enough for an assembler")
	check(simulation.shop.missing_coins(offer).is_zero(), "nothing is missing")
	simulation.wallet.try_spend(BigNumber.from_float(200.5))
	check(not simulation.shop.can_afford(offer), "299.5 is not enough")
	check_number(simulation.shop.missing_coins(offer), "5e-1", "half a coin is missing")
	check_equal(simulation.build(ASSEMBLER, Vector2i(6, 1), 0, ALIEN), Result.NOT_ENOUGH_COINS,
			"cannot build")
	check_number(simulation.wallet.coins, "2.995e2", "no coins were taken")
	check_equal(simulation.machines().size(), 1, "no machine was added")
	check_equal(simulation.shop.owned_count(ASSEMBLER), 0, "none owned")
	check_equal(simulation.build(&"death_ray", Vector2i.ZERO, 0, ALIEN), Result.UNKNOWN_MACHINE,
			"unknown machine")


func test_500_coins_pay_for_one_of_each_in_any_order() -> void:
	for order: Array in [[GENERATOR, ASSEMBLER], [ASSEMBLER, GENERATOR]]:
		var simulation: Simulation = empty_simulation()
		check_equal(simulation.build(order[0], Vector2i(1, 1), 0, ALIEN), Result.OK, "first")
		check_equal(simulation.check_build(order[0], Vector2i(6, 1), 0, ALIEN),
				Result.NOT_ENOUGH_COINS, "a second %s is too expensive" % order[0])
		check_equal(simulation.build(order[1], Vector2i(6, 1), 0, ALIEN), Result.OK, "second")
		check(simulation.wallet.coins.is_zero(), "exactly enough")


func test_each_price_doubles_by_itself() -> void:
	var simulation: Simulation = Simulation.new(CONFIG, SEED)
	simulation.wallet.earn(BigNumber.from_float(10_000.0))
	var x: int = 0
	for expected: String in ["2e2", "4e2", "8e2", "1.6e3"]:
		check_number(simulation.shop.next_cost(CONFIG.find_offer(GENERATOR)), expected, "next cost")
		check_equal(simulation.build(GENERATOR, Vector2i(x, 1), 0, ALIEN), Result.OK,
				"build for %s" % expected)
		x += 2
	check_number(simulation.shop.next_cost(CONFIG.find_offer(ASSEMBLER)), "3e2",
			"the assembler still costs the same")
	check_number(simulation.wallet.coins, "7e3", "paid 200 + 400 + 800 + 1600")
	check_number(simulation.wallet.total_earned, "1e4", "spending does not change it")


func test_cost_stays_correct_for_many_copies() -> void:
	var shop: Shop = Shop.new(Wallet.new(BigNumber.zero()))
	for i: int in 2000:
		shop.add_copy(GENERATOR)
	var cost: BigNumber = shop.next_cost(CONFIG.find_offer(GENERATOR))
	check_equal(cost.exponent, 604, "200 * 2^2000 is beyond any float: %s" % cost)


## Not for sale yet, but it already works.
func test_electron_generator_output() -> void:
	var config: GameConfig = editable_config()
	var offer: ShopOfferDef = ShopOfferDef.new()
	offer.machine = load("res://data/machines/electron_generator.tres") as MachineDef
	config.layout.offers.append(offer)
	var simulation: Simulation = empty_simulation(config)
	simulation.build(offer.machine.id, Vector2i(1, 1), 0, ALIEN)
	var producer: ProducerSim = simulation.find_machine(&"electron_generator_1") as ProducerSim
	run_steps(simulation, 39)
	check_equal(producer.storage.total(), 0, "nothing before 2 seconds")
	run_steps(simulation, 1)
	check_equal(producer.storage.count(&"electron"), 1, "one after 2 seconds")
	run_seconds(simulation, 200.0)
	check_equal(producer.storage.total(), 50, "storage limit")
