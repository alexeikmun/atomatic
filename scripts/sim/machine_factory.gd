class_name MachineFactory
## Creates the simulated machine that matches a definition.


static func create(
		definition: MachineDef, config: GameConfig, rng: RandomNumberGenerator
) -> SimMachine:
	var ticks_per_second: int = config.ticks_per_second
	if definition is GeneratorDef:
		return GeneratorSim.new(definition as GeneratorDef, ticks_per_second, rng)
	if definition is AssemblerDef:
		return AssemblerSim.new(definition as AssemblerDef, ticks_per_second)
	if definition is ProducerDef:
		return ProducerSim.new(definition as ProducerDef, ticks_per_second)
	if definition is SplitterDef:
		return SplitterSim.new(definition as SplitterDef, ticks_per_second)
	if definition is StorageDef:
		return StorageSim.new(definition as StorageDef, config)
	return SimMachine.new(definition, ticks_per_second)
