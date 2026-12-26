# Economy

## Credits

- One resource: **credits**. Each player starts with 10,000 on standard settings (an option in skirmish).
- **Income target:** about 1,500 credits per minute per player after 3 minutes, rising to about 3,000 at full expansion.

## Supply sites (P1-15)

- Supply sites are finite (for example 30,000 credits each) and placed by the map maker: 1 per base plus 2–4 contested.
- A gatherer loads 300 credits in 3 s, drives to a drop-off building, and unloads in 2 s.
- **Rule of thumb:** build the drop-off close to a supply site. The distance is the economy.
- When sites run dry, income comes from contested sites, capturable oil fields and faction mechanics (the Philippines' remittance offices).

| Faction | Gatherer | Twist |
|---|---|---|
| America | Logistics truck | Self-driving upgrade: +25% speed, no crew to kill |
| Philippines | Supply Jeepney | The normal truck numbers (P3-26c). Until then the UAE's contracted truck was a little faster than the others (since the 2026-11-30 balance pass; before that it carried more, loaded faster and cost less) |
| China (until P3-26d) | Logistics truck | Armored: survives harassment better, but slower |
| EU | Logistics truck | Repairs vehicles it drives past |

## Power (P1-16)

Buildings have `power` (positive = produces, negative = uses).

| Situation | Effect |
|---|---|
| Consumption above production | Production is 50% slower; radar and powered defenses (lasers, air defense, jammers) switch off |
| Destroying power plants | A valid strategy |

Every faction uses power. The Philippines' geothermal plants (the UAE's solar-gas plants until P3-26c) are cheaper but weaker; China's (North Korea's) are tougher but use more space.

## Neutral capturable buildings (P3-08)

Infantry capture them in 5 s if no enemy infantry contests them.

| Building | Effect |
|---|---|
| Oil field | +200 credits every 10 s |
| Field hospital | Heals nearby infantry |
| Data center | Reveals a 60 m radius |
| Rail depot | Vehicles build 15% faster |
| Solar farm | +power |
| Cell tower | Extends the kill-chain spotting range nearby |

## Remittance offices (Philippines only, P3-26c2)

- Money sent home by Filipinos working abroad: each Remittance Office (`ph_remittance_office`, 1,200 credits, needs the logistics hub) pays 40 credits every 10 s whether you save or spend (`income_per_10s`, paid by `IncomeSystem` like a captured oil field).
- At most 2 offices. The rank-5 power Unlock: Larger Remittances (`ph_unlock_remittances`) makes each pay 50% more (`income_bonus` in the building's data): 60 every 10 s.
- An office pays back its price in 5 minutes. Two add 480 credits a minute (720 with the unlock).
- They replace the UAE's sovereign fund and procurement office (below), which no faction has now.

## Sovereign fund (retired; the UAE's, P3-12)

No faction has it since P3-26c2 (`sovereign_fund.faction` is empty in rules.json). The code stays, tested by `test_fund.gd` with the numbers below set by the test.

- Every minute, unspent credits earn 2% interest, up to 400 credits a minute (a rank-5 unlock doubles the cap).
- It rewards a healthy economy without making turtling strong: the cap is reached at 20,000 banked credits.

## Procurement (retired; the UAE's, P3-12)

No faction has it since P3-26c2. The code stays, tested by `test_procurement.gd` with the old office, cargo flight and power loaded from `game/tests/fixtures/`.

- The procurement office lists a few top-tier units that can be ordered off-map at +45% cost.
- A transport aircraft delivers them to a landing pad after 40 s. It can be shot down, and the order is lost.
- In the game since P3-02e: the Defense Procurement Office (`ph_procurement_office`, its own landing pad) orders tanks, IFVs, rocket artillery and attack helicopters (`procurement_percent` 50, `delivery_s` 45; 30 and 30 before the 2026-11-30 balance pass). Orders queue at the office without using a factory; when one is due, a `ph_cargo_flight` (an aircraft strike with 900 hp) flies in from the UAE's map edge and drops the unit at the office (or where it was headed, if the office is gone). Cancelling refunds the full price. The UAE AI builds one late and buys there with its spare credits.
