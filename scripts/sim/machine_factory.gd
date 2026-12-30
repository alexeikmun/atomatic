class_name MachineFactory
## Creates the simulated machine that matches a definition.


static func create(
		definition: MachineDef, ticks_per_second: int, rng: RandomNumberGenerator
) -> SimMachine:
	if definition is GeneratorDef:
		return GeneratorSim.new(definition as GeneratorDef, ticks_per_second, rng)
	if definition is AssemblerDef:
		return AssemblerSim.new(definition as AssemblerDef, ticks_per_second)
	if definition is ProducerDef:
		return ProducerSim.new(definition as ProducerDef, ticks_per_second)
	return SimMachine.new(definition, ticks_per_second)
