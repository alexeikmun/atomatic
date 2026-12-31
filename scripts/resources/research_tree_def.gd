class_name ResearchTreeDef
extends Resource
## Everything that can be researched.

@export var tabs: Array[ResearchTabDef] = []
@export var nodes: Array[ResearchNodeDef] = []


## Null if the ID is unknown.
func find_node(id: StringName) -> ResearchNodeDef:
	for node: ResearchNodeDef in nodes:
		if node.id == id:
			return node
	return null


func nodes_in(tab_id: StringName) -> Array[ResearchNodeDef]:
	return nodes.filter(func(node: ResearchNodeDef) -> bool: return node.tab_id == tab_id)
