extends RefCounted

const CATEGORIES := {
	"callout": "MAP_LAYER_CALLOUT", "site": "MAP_LAYER_SITE", "spot": "MAP_LAYER_SPOT", "pixel": "MAP_LAYER_PIXEL",
	"smoke": "MAP_LAYER_SMOKE", "one_way": "MAP_LAYER_ONE_WAY", "lineup": "MAP_LAYER_LINEUP", "wallbang": "MAP_LAYER_WALLBANG",
}
const AGENTS := {"cobalt": "MAP_AGENT_CONTROLLER", "flint": "MAP_AGENT_DUELIST", "radar": "MAP_AGENT_INITIATOR", "bastion": "MAP_AGENT_SENTINEL"}
const SITUATIONS := {"attack": "MAP_SITUATION_ATTACK", "defense": "MAP_SITUATION_DEFENSE", "post_plant": "MAP_SITUATION_POST_PLANT"}
const COLORS := {
	"callout": Color("#e6eef3"), "site": Color("#efca78"), "spot": Color("#90d5fd"), "pixel": Color("#ffadc3"),
	"smoke": Color("#c0acff"), "one_way": Color("#eb9fe9"), "lineup": Color("#91dfba"), "wallbang": Color("#efab81"),
}


static func parse(value: Variant, bounds: Rect2) -> Dictionary:
	if not value is Dictionary:
		return {}
	var id: Variant = value.get("id")
	var category: Variant = value.get("category")
	var agent: Variant = value.get("agent", "")
	var situation: Variant = value.get("situation", "")
	var label: Variant = value.get("label_key")
	var point: Variant = value.get("point")
	var guide: Variant = value.get("guide_key", "")
	if not id is String or not id.is_valid_ascii_identifier() or not CATEGORIES.has(category):
		return {}
	if not agent is String or (not agent.is_empty() and not AGENTS.has(agent)):
		return {}
	if not situation is String or (not situation.is_empty() and not SITUATIONS.has(situation)):
		return {}
	if not label is String or label.is_empty() or not point is Array or point.size() != 2 or not guide is String:
		return {}
	for axis: Variant in point:
		if not (axis is int or axis is float) or not is_finite(axis):
			return {}
	var position := Vector2(point[0], point[1])
	if not bounds.has_point(position):
		return {}
	return {"id": id, "category": category, "agent": agent, "situation": situation, "label_key": label, "guide_key": guide, "position": position}


static func filter(markers: Array[Dictionary], category: String, agent: String, situation: String) -> Array[Dictionary]:
	return markers.filter(func(marker: Dictionary) -> bool:
		return (category.is_empty() or marker.category == category) and (
			agent.is_empty() or marker.agent.is_empty() or marker.agent == agent
		) and (situation.is_empty() or marker.situation.is_empty() or marker.situation == situation))
