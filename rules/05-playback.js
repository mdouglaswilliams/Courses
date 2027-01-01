// Draws the towers of lesson 5, for the player in playback.js. The time is the number of steps that are done.
const WIDTH = 520, GROUND = 196, RING = 20
const PEGS = { left: 90, middle: 260, right: 430 }
const clock_text = time => `step ${Math.floor(time + 1e-6)}`
const height = () => GROUND + 30

function scene(plan, group) {
	const top = GROUND - RING * plan.rings - 24
	const title = label(group, 0, 16, "", { "font-size": 14, "font-weight": 700 })
	const goal = label(group, 0, 36, "", { "font-size": 14 })
	add(group, "line", { x1: 10, x2: WIDTH - 10, y1: GROUND, y2: GROUND, stroke: "currentColor", "stroke-width": 2, "stroke-opacity": 0.6 })
	for (const peg in PEGS) {
		add(group, "line", { x1: PEGS[peg], x2: PEGS[peg], y1: top, y2: GROUND, stroke: "currentColor", "stroke-width": 4, "stroke-opacity": 0.35 })
		label(group, PEGS[peg], GROUND + 20, peg, { "font-size": 13, "text-anchor": "middle" })
	}
	const rings = Array.from({ length: plan.rings }, (_, i) => {
		const width = 44 + (100 / Math.max(plan.rings - 1, 1)) * i
		return {
			width, box: add(group, "rect", { width, height: RING - 3, rx: 6, stroke: "currentColor", "stroke-opacity": 0.3 }),
			text: add(group, "text", { "font-size": 12, "font-weight": 700, "text-anchor": "middle", fill: "#fff" }, i + 1)
		}
	})
	// Where the rings are before each step: for each ring, its peg
	const states = [rings.map(() => "left")]
	for (const step of plan.steps) {
		const next = [...states[states.length - 1]]
		if (step.moved) next[step.about[0] - 1] = step.about[2]
		states.push(next)
	}
	// A ring lies on those of the same peg that are larger
	const level = (state, i) => state.filter((peg, j) => j > i && peg === state[i]).length
	const spot = (state, i) => ({ x: PEGS[state[i]], y: GROUND - RING * (level(state, i) + 1) + 1 })
	const say = ([ring, from, to]) => `ring ${ring} from ${from} to ${to}`

	function at(time) {
		const k = Math.min(Math.floor(time + 1e-6), plan.steps.length), step = plan.steps[k], part = time - k
		const about = step && (step.sets || step.about)
		title.textContent = step ? step.rule : "solved"
		goal.textContent = !step ? `${plan.steps.filter(s => s.moved).length} moves, ${plan.steps.length} steps`
			: step.moved ? `move ${say(step.about)}` : step.about ? `instead of ${say(step.about)}: first ${say(step.sets)}` : `new goal: ${say(step.sets)}`
		rings.forEach((ring, i) => {
			let { x, y } = spot(states[k], i)
			if (step && step.moved && step.about[0] === i + 1) {
				// Up, across and down
				const end = spot(states[k + 1], i), high = top - 14
				const up = Math.min(part / 0.3, 1), across = Math.min(Math.max((part - 0.3) / 0.4, 0), 1), down = Math.max((part - 0.7) / 0.3, 0)
				x += (end.x - x) * across
				y = part < 0.7 ? y + (high - y) * up : high + (end.y - high) * down
			}
			ring.box.setAttribute("x", x - ring.width / 2)
			ring.box.setAttribute("y", y)
			ring.box.setAttribute("fill", about && about[0] === i + 1 ? ORANGE : BLUE)
			ring.text.setAttribute("x", x)
			ring.text.setAttribute("y", y + 13)
		})
		return new Map()
	}
	return { at }
}
