class_name IncomeSystem
extends RefCounted
## Income from buildings (P3-08a): every INTERVAL ticks each owned, built
## building with `income` (BuildingDef.income, data "income_per_10s") pays
## its owner that many credits: oil fields once captured, and the
## Philippines' remittance offices (P3-26c2), which pay income_bonus_percent
## more once their owner chose income_bonus_unlock. Entities in id order, so
## every machine adds the same amounts in the same order.

const INTERVAL: int = 10 * SimWorld.TICK_RATE


static func step(world: SimWorld) -> void:
	if world.content == null or world.tick == 0 or world.tick % INTERVAL != 0:
		return
	for id: int in world.entity_ids:
		var e: SimEntity = world.entities[id]
		if e.dead or e.player_id == 0 or e.building == null or not e.building.built:
			continue
		var def: BuildingDef = world.content.get_building(e.def_id)
		if def == null or def.income <= 0 or e.building.is_disabled(world.tick):
			continue
		var owner: SimPlayer = world.get_player(e.player_id)
		var income: int = def.income
		if def.income_bonus_unlock != "" and owner.powers.has(def.income_bonus_unlock):
			income += (income * def.income_bonus_percent) / 100
		var paid: int = (income * owner.income_percent) / 100   # Brutal bonus (P4-09)
		owner.credits += paid
		world.events.append({"type": "income", "id": e.id, "player": e.player_id, "amount": paid})
