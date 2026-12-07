class_name DelayTuner
extends RefCounted
## Adaptive input delay (P3-14/15): how many ticks ahead this machine's
## player schedules their commands, from the round-trip times the host or
## relay measures (NetPing). A batch from here goes up to the host or relay
## and on to the others, so it takes about half our round trip plus half the
## slowest other player's; the delay must cover that and a margin, or the
## others wait for it.
##
## The delay goes up at once (waiting is worse than a slower reply to the
## mouse) and down one tick at a time, only after DOWN_AFTER updates in a row
## that all wanted less, so a jittery connection doesn't flap.

const MIN_DELAY: int = 2       ## ticks (133 ms): even on a LAN, room for frame jitter
const MAX_DELAY: int = 12      ## ticks (800 ms): beyond this a match isn't playable anyway
const MARGIN_MS: int = 30      ## on top of the one-way time, for jitter
const DOWN_AFTER: int = 5      ## updates (one a second) before stepping down

var delay: int = NetSession.INPUT_DELAY
var _lower_for: int = 0


## The delay a connection needs: our round trip to the host or relay and the
## slowest other player's (ms).
static func needed(own_rtt_ms: int, worst_other_rtt_ms: int) -> int:
	var one_way_ms: int = (own_rtt_ms + worst_other_rtt_ms) / 2 + MARGIN_MS
	var ticks: int = (one_way_ms * SimWorld.TICK_RATE + 999) / 1000   # round up
	return clampi(ticks + 1, MIN_DELAY, MAX_DELAY)


## One new measurement. Returns the delay to use from now on.
func update(own_rtt_ms: int, worst_other_rtt_ms: int) -> int:
	var want: int = needed(own_rtt_ms, worst_other_rtt_ms)
	if want > delay:
		delay = want
		_lower_for = 0
	elif want < delay:
		_lower_for += 1
		if _lower_for >= DOWN_AFTER:
			delay -= 1
			_lower_for = 0
	else:
		_lower_for = 0
	return delay
