// Draws the furnace of lesson 11, for the player in playback.js
const WIDTH = 560, PIT = 254, FURNACE_END = 538            // where things are, from left to right
const LOW_LINE = 196, HIGH_LINE = 148                      // the line that shows the furnace over time
const clock_text = time => `hour ${Math.floor(time)}`
const height = () => 206
const degrees = x => Math.round(x).toLocaleString("en-US") + "°"

// From blue to orange. `part` is how much of its way an ingot has behind it.
function heat_color(part) {
	const cold = [47, 111, 181], hot = [217, 115, 13]
	return `rgb(${cold.map((c, k) => Math.round(c + (hot[k] - c) * Math.min(Math.max(part, 0), 1))).join(",")})`
}

function scene(plan, group) {
	const counts = heading(group, plan.name)
	label(group, PIT - 18, 38, "Waiting", { ...FAINT, "text-anchor": "end" })
	const furnace = label(group, PIT - 8, 38, "")
	add(group, "rect", { x: PIT - 8, y: 44, width: FURNACE_END - PIT + 8, height: 76, rx: 8, fill: ORANGE, "fill-opacity": 0.08, stroke: "currentColor", "stroke-opacity": 0.6 })
	const pit = k => ({ x: PIT + 70 * (k % 4), y: 50 + 36 * Math.floor(k / 4) })
	const pits = Array.from({ length: plan.pits }, (_, k) => {
		const { x, y } = pit(k)
		return { box: box(group, x, y, 64), text: label(group, x + 23, y + 17, "") }
	})

	// The furnace over time, with the same scale for all plans
	const all = data.plans.flatMap(plan => plan.furnace), low = Math.floor(Math.min(...all) / 100) * 100, high = Math.ceil(Math.max(...all) / 100) * 100
	const x_of = time => 46 + (FURNACE_END - 46) * time / data.end
	const y_of = temp => LOW_LINE - (LOW_LINE - HIGH_LINE) * (temp - low) / (high - low)
	label(group, 46, HIGH_LINE - 8, "Temperature of the furnace", { ...FAINT, "font-size": 11 })
	for (const temp of [low, high]) {
		add(group, "line", { x1: 46, x2: FURNACE_END, y1: y_of(temp), y2: y_of(temp), stroke: "currentColor", "stroke-opacity": 0.2 })
		label(group, 40, y_of(temp) + 4, degrees(temp), { "font-size": 11, "text-anchor": "end" })
	}
	const points = plan.furnace.map((temp, k) => `${x_of(k * data.people.step).toFixed(1)},${y_of(temp).toFixed(1)}`)
	const curve = { fill: "none", stroke: ORANGE, "stroke-width": 2, "stroke-linejoin": "round" }
	add(group, "polyline", { ...curve, points: points.join(" "), "stroke-opacity": 0.3 })
	const past = add(group, "polyline", curve), now = add(group, "circle", { r: 4, fill: ORANGE })

	const ingots = data.people.ingots.map(([arrival, cold, hot], i) => {
		const [start, done, first, ...seen] = plan.ingots[i]
		// When it had which temperature: as it went in, each time that somebody looked, and as it came out
		const known = [[start, cold], ...seen.map((temp, k) => [(first + k) * data.people.step, temp]), [done, hot]]
		return { i, arrival, cold, hot, start, done, known, color: heat_color(0) }
	})
	const place = share_out(ingots.map(p => [p.i, p.start, p.done]), plan.pits)

	// The value at a time, on a straight line between the known ones
	function between(known, time) {
		const k = Math.max(known.findIndex(([t]) => t > time), 1)
		const [[t0, a], [t1, b]] = [known[k - 1], known[k]]
		return t1 > t0 ? a + (b - a) * (time - t0) / (t1 - t0) : b
	}

	function at(time) {
		const places = new Map(), queue = [], inside = pits.map(() => null)
		let rolled = 0
		for (const p of ingots) {
			if (time < p.arrival) break                     // they are in the order of their arrival
			if (time >= p.done) rolled++
			else if (time >= p.start) inside[place[p.i]] = p
			else queue.push(p)
		}
		line_up(queue, PIT - 20, 82, 225, places)
		pits.forEach(({ text }, k) => {
			const p = inside[k]
			text.textContent = p ? degrees(between(p.known, time)) : "empty"
			text.setAttribute("opacity", p ? 1 : 0.6)
			if (p) places.set(p.i, { x: pit(k).x + 12, y: pit(k).y + 13, color: heat_color((between(p.known, time) - p.cold) / (p.hot - p.cold)) })
		})
		const k = Math.min(Math.floor(time / data.people.step), plan.furnace.length - 1)
		const part = Math.min(time / data.people.step - k, 1), next = plan.furnace[Math.min(k + 1, plan.furnace.length - 1)]
		const temp = plan.furnace[k] + (next - plan.furnace[k]) * part
		const x = x_of(Math.min(time, (plan.furnace.length - 1) * data.people.step)).toFixed(1), y = y_of(temp).toFixed(1)
		furnace.textContent = `Furnace: ${degrees(temp)}`
		past.setAttribute("points", [...points.slice(0, k + 1), `${x},${y}`].join(" "))
		now.setAttribute("cx", x)
		now.setAttribute("cy", y)
		counts.textContent = `waiting: ${queue.length}, rolled: ${rolled}`
		return places
	}
	return { at, enter: { x: -6, y: 82 }, leave: FURNACE_END + 8 }
}
