// Draws the airport of lesson 12, for the player in playback.js
const WIDTH = 700
const ROW = 34, TOP = 48                     // the height of a lane, and where the first one starts
const LANE = 430, LANE_END = 554, SEARCH = 598             // where things are, from left to right
// The airport opens at 5 o'clock
const clock_text = time => `${5 + Math.floor(time / 60)}:${String(Math.floor(time) % 60).padStart(2, "0")}`
const middle = k => TOP + ROW * k + 13
const height = plan => TOP + ROW * Math.max(plan.lanes, plan.searchers + 1) + 16

function scene(plan, group) {
	const counts = heading(group, plan.name)
	label(group, 160, 38, "Passport", FAINT)
	label(group, LANE, 38, "Lanes", FAINT)
	label(group, SEARCH, 38, plan.searchers > 1 ? "Search officers" : "Search officer", FAINT)
	for (let k = 0; k < plan.officers; k++) box(group, 160, TOP + ROW * k, 44)
	const lanes = [], officers = []
	for (let k = 0; k < plan.lanes; k++) lanes.push({ box: box(group, LANE, TOP + ROW * k, LANE_END - LANE), text: label(group, LANE + 25, middle(k) + 4, "") })
	for (let k = 0; k < plan.searchers; k++) {
		const line = add(group, "line", { stroke: ORANGE, "stroke-width": 2 })
		box(group, SEARCH, TOP + ROW * k, 102)
		officers.push({ line, text: label(group, SEARCH + 25, middle(k) + 4, "") })
	}
	if (plan.table) {
		const y = middle(plan.searchers)
		add(group, "line", { x1: SEARCH, x2: 700, y1: y + 9, y2: y + 9, stroke: "currentColor", "stroke-opacity": 0.6, "stroke-width": 2 })
		label(group, SEARCH, y + 24, "Table", FAINT)
	}

	const people = data.people.map(([arrival, passport, xray, search], i) => {
		const [passport_start, lane, lane_start, search_start] = plan.times[i]
		const checked = passport_start + passport, scanned = lane_start + xray
		return { i, arrival, passport_start, checked, lane: lane - 1, lane_start, scanned, search, search_start,
		         done: search > 0 ? search_start + search : scanned }
	})
	const desk = share_out(people.map(p => [p.i, p.passport_start, p.checked]), plan.officers)
	const searcher = share_out(people.filter(p => p.search > 0).map(p => [p.i, p.search_start, p.done]), plan.searchers)
	const late = new Set(plan.late.map(i => i - 1))

	function at(time) {
		const places = new Map(), passport = [], table = [], queues = lanes.map(() => [])
		const at_lane = lanes.map(() => null), at_officer = officers.map(() => null)
		let through = 0, too_late = 0
		for (const p of people) {
			if (time < p.arrival) break                     // they are in the order of their arrival
			if (time >= p.done) { through++; if (late.has(p.i)) too_late++; continue }
			p.color = p.search > 0 && time >= p.scanned ? ORANGE : BLUE
			if (time < p.passport_start) passport.push(p)
			else if (time < p.checked) places.set(p.i, { x: 182, y: middle(desk[p.i]), color: BLUE })
			else if (time < p.lane_start) queues[p.lane].push(p)
			else {
				const searched = p.search > 0 && time >= p.search_start
				if (searched) at_officer[searcher[p.i]] = p
				if (time < p.scanned) at_lane[p.lane] = [p, "X-ray"]
				else if (!plan.table) at_lane[p.lane] = [p, searched ? "bag is searched" : "waits for search"]
				else if (!searched) table.push(p)
			}
		}
		line_up(passport.sort((a, b) => a.passport_start - b.passport_start), 146, middle(0), 140, places)
		queues.forEach((queue, k) => line_up(queue.sort((a, b) => a.lane_start - b.lane_start), LANE - 12, middle(k), 190, places))
		if (plan.table) line_up(table.sort((a, b) => b.search_start - a.search_start), 692, middle(plan.searchers), 86, places)
		lanes.forEach(({ box, text }, k) => {
			const [p, doing] = at_lane[k] ?? [null, "free"]
			if (p) places.set(p.i, { x: LANE + 13, y: middle(k), color: p.color })
			text.textContent = doing
			mark(box, text, p !== null && doing !== "X-ray", doing === "waits for search")
		})
		officers.forEach(({ line, text }, k) => {
			const p = at_officer[k]
			text.textContent = !p ? "free" : plan.table ? "searches" : `at lane ${p.lane + 1}`
			line.setAttribute("visibility", p && !plan.table ? "visible" : "hidden")
			if (p && !plan.table) for (const [key, value] of Object.entries({ x1: LANE_END, y1: middle(p.lane), x2: SEARCH, y2: middle(k) })) line.setAttribute(key, value)
			if (p && plan.table) places.set(p.i, { x: SEARCH + 13, y: middle(k), color: ORANGE })
		})
		counts.textContent = `through: ${through}, late: ${too_late}`
		return places
	}
	return { at, enter: { x: -6, y: middle(0) }, leave: LANE_END + 8 }
}
