class_name ResearchTreeDef
extends Resource
## Everything that can be researched.

@export var tabs: Array[ResearchTabDef] = []
@export var nodes: Array[ResearchNodeDef] = []
## Research needs one of each first. Otherwise a new player could spend the
## coins for the first machines and never earn any again.
@export var required_machines: Array[MachineDef] = []


## Null if the ID is unknown.
func find_node(id: StringName) -> ResearchNodeDef:
	for node: ResearchNodeDef in nodes:
		if node.id == id:
			return node
	return null


func nodes_in(tab_id: StringName) -> Array[ResearchNodeDef]:
	return nodes.filter(func(node: ResearchNodeDef) -> bool: return node.tab_id == tab_id)
