extends TestCase

const MACHINE: StringName = &"electron_generator"
const Result := Shop.BuyResult


func test_selling() -> void:
	var simulation: Simulation = new_simulation()
	check(simulation.sell_all().is_zero(), "nothing to sell")
	simulation.inventory.add(&"proton", 7)
	simulation.inventory.add(&"neutron", 3)
	simulation.inventory.add(&"electron", 1)
	check_number(simulation.sell(&"proton", 2), "2e0", "sell only 2")
	check_equal(simulation.inventory.count(&"proton"), 5, "5 protons are left")
	check_number(simulation.sell(&"proton", 99), "5e0", "never more than carried")
	for amount: int in [0, -4]:
		check(simulation.sell(&"neutron", amount).is_zero(), "selling %d" % amount)
	check(simulation.sell(&"electron", 1).is_zero(), "electrons have no buyer")
	check(simulation.sell(&"gold", 1).is_zero(), "unknown item")
	check_number(simulation.sell_all(), "3e0", "sell the rest")
	check_number(simulation.wallet.coins, "1e1", "coins received")
	check_equal(simulation.inventory.item_ids(), [&"electron"] as Array[StringName],
			"electron stays")


func test_not_enough_coins() -> void:
	var simulation: Simulation = new_simulation()
	check_equal(simulation.buy(MACHINE), Result.NOT_ENOUGH_COINS, "with 0 coins")
	simulation.wallet.earn(BigNumber.from_float(9.99))
	check_equal(simulation.buy(MACHINE), Result.NOT_ENOUGH_COINS, "with 9.99 coins")
	check_number(simulation.wallet.coins, "9.99e0", "no coins were taken")
	check_equal(simulation.machines().size(), 3, "no machine was added")
	check_equal(simulation.shop.owned_count(MACHINE), 0, "none owned")
	check_equal(simulation.buy(&"death_ray"), Result.UNKNOWN_MACHINE, "unknown machine")


func test_buying_with_exact_coins_from_sales() -> void:
	var simulation: Simulation = new_simulation()
	for i: int in 10:
		simulation.inventory.add(&"proton")
		simulation.sell_all()
	check_equal(simulation.buy(MACHINE), Result.OK, "10 single sales pay for it")
	check(simulation.wallet.coins.is_zero(), "no coins left")
	check_number(simulation.wallet.total_earned, "1e1", "total earned is kept")


func test_cost_doubles_until_sold_out() -> void:
	var simulation: Simulation = new_simulation()
	var offer: ShopOfferDef = CONFIG.find_offer(MACHINE)
	simulation.wallet.earn(BigNumber.from_float(1000.0))
	var slots: Array[StringName] = []
	for expected: String in ["1e1", "2e1", "4e1"]:
		check_number(simulation.shop.next_cost(offer), expected, "next cost")
		check_equal(simulation.buy(MACHINE), Result.OK, "buy at %s" % expected)
		slots.append(simulation.machines().back().slot_id)
	check_number(simulation.wallet.coins, "9.3e2", "paid 10 + 20 + 40")
	check_equal(slots, offer.slot_ids, "each copy has its own slot")
	check_equal(simulation.buy(MACHINE), Result.SOLD_OUT, "no slots left")
	check_number(simulation.wallet.coins, "9.3e2", "sold out costs nothing")


func test_cost_stays_correct_for_many_copies() -> void:
	var config: GameConfig = editable_config()
	var offer: ShopOfferDef = config.find_offer(MACHINE)
	for i: int in 2000:
		offer.slot_ids.append(StringName("extra_%d" % i))
	var shop: Shop = Shop.new(config, Wallet.new(BigNumber.zero()))
	for i: int in 2000:
		shop.claim_next_slot(offer)
	var cost: BigNumber = shop.next_cost(offer)
	check_equal(cost.exponent, 603, "10 * 2^2000 is beyond any float: %s" % cost)


func test_electron_generator_output() -> void:
	var config: GameConfig = editable_config()
	config.starting_coins = 10.0
	var simulation: Simulation = new_simulation(config)
	simulation.buy(MACHINE)
	var producer: ProducerSim = simulation.find_machine(&"electron_generator_1") as ProducerSim
	run_steps(simulation, 39)
	check_equal(producer.storage.total(), 0, "nothing before 2 seconds")
	run_steps(simulation, 1)
	check_equal(producer.storage.count(&"electron"), 1, "one after 2 seconds")
	run_seconds(simulation, 200.0)
	check_equal(producer.storage.total(), 50, "storage limit")
