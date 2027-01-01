// Draws the bank of lesson 9, for the player in playback.js
const WIDTH = 420, TELLER = 250, TELLER_END = 396
const clock_text = time => `minute ${Math.floor(time)}`
const middle = k => 61 + 34 * k
const height = () => 124

function scene(plan, group) {
	const counts = heading(group, plan.name)
	label(group, TELLER - 12, 38, plan.queues === 1 ? "Queue" : "Queues", { ...FAINT, "text-anchor": "end" })
	label(group, TELLER, 38, "Tellers", FAINT)
	const tellers = [0, 1].map(k => ({ box: box(group, TELLER, middle(k) - 13, TELLER_END - TELLER), text: label(group, TELLER + 25, middle(k) + 4, "") }))

	const people = data.people.map(([arrival, minutes], i) => {
		const [joined, teller, start] = plan.times[i]
		return { i, arrival, joined: joined - 1, teller: teller - 1, start, done: start + minutes }
	})
	// With one queue, the recording doesn't say which teller it was
	if (plan.queues === 1) {
		const who = share_out(people.map(p => [p.i, p.start, p.done]), 2)
		for (const p of people) p.teller = who[p.i]
	}
	// The moment at which somebody who came later is served first
	let earliest = Infinity
	for (const p of people.toReversed()) {
		p.overtaken = earliest < p.start ? earliest : Infinity
		earliest = Math.min(earliest, p.start)
	}

	function at(time) {
		const places = new Map(), queues = Array.from({ length: plan.queues }, () => []), serving = [null, null]
		let served = 0, overtaken = 0
		for (const p of people) {
			if (time < p.arrival) break                     // they are in the order of their arrival
			if (time >= p.overtaken) overtaken++
			p.color = time >= p.overtaken ? ORANGE : BLUE
			if (time >= p.done) served++
			else if (time >= p.start) serving[p.teller] = p
			else queues[p.joined].push(p)
		}
		const waiting = queues.some(queue => queue.length > 0)
		queues.forEach((queue, k) => line_up(queue, TELLER - 12, middle(plan.queues === 1 ? 0.5 : k), 230, places, 14))
		tellers.forEach(({ box, text }, k) => {
			const p = serving[k], wasted = !p && waiting
			if (p) places.set(p.i, { x: TELLER + 13, y: middle(k), color: p.color })
			text.textContent = p ? "serves" : wasted ? "free, others wait" : "free"
			mark(box, text, wasted, wasted)
		})
		counts.textContent = `served: ${served}, overtaken: ${overtaken}`
		return places
	}
	return { at, enter: { x: -6, y: middle(0.5) }, leave: TELLER_END + 8 }
}
