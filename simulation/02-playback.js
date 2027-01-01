// Draws the two balls of lesson 2, for the player in playback.js
const WIDTH = 420, GROUND = 300, TOP = 44, LEFT = 40
const EXACT = 150, STEPS = 310                             // where the balls are, from left to right
const clock_text = time => `${time.toFixed(1)} s`
const height = () => 334
const at_y = meters => GROUND - (GROUND - TOP) * meters / data.people.top

function scene(plan, group) {
	for (let meters = 0; meters <= data.people.top; meters += 5) {
		const dropped = meters === 20
		add(group, "line", { x1: LEFT, x2: WIDTH, y1: at_y(meters), y2: at_y(meters), stroke: "currentColor", "stroke-opacity": meters === 0 ? 0.8 : dropped ? 0.6 : 0.15, "stroke-dasharray": dropped ? "6 4" : "none" })
		label(group, LEFT - 8, at_y(meters) + 4, meters === 0 ? "0 m" : meters, { "text-anchor": "end" })
	}
	label(group, LEFT + 4, at_y(20) - 5, "dropped from here", { ...FAINT, "font-size": 11 })
	// The places where each ball was at the last steps, fainter the longer ago it is
	const ball = (x, name, color) => {
		label(group, x, 14, name, { "font-size": 14, "font-weight": 700, "text-anchor": "middle" })
		const before = Array.from({ length: plan.step >= 0.1 ? Math.round(1 / plan.step) : 0 }, () => add(group, "circle", { cx: x, r: 9, fill: "none", stroke: color }))
		return { before, now: add(group, "circle", { cx: x, r: 9, fill: color }), text: label(group, x, GROUND + 24, "", { "font-size": 13, "text-anchor": "middle" }) }
	}
	const exact = ball(EXACT, "exact", ORANGE), steps = ball(STEPS, plan.name, BLUE)
	const exact_at = time => data.people.exact[Math.min(Math.round(time * 100), data.people.exact.length - 1)]

	function at(time) {
		// The clock of the simulation stands still between two steps, and so does its ball
		const k = Math.min(Math.floor(time / plan.step + 1e-6), plan.heights.length - 1)
		const draw_ball = (ball, meters, earlier) => {
			ball.now.setAttribute("cy", at_y(meters))
			ball.text.textContent = `${meters.toFixed(1)} m`
			ball.before.forEach((circle, i) => {
				const meters = k - i - 1 >= 0 ? earlier(k - i - 1) : null
				circle.setAttribute("visibility", meters === null ? "hidden" : "visible")
				if (meters !== null) circle.setAttribute("cy", at_y(meters))
				circle.setAttribute("opacity", (0.6 * (1 - i / ball.before.length)).toFixed(2))
			})
		}
		draw_ball(exact, exact_at(time), k => exact_at(k * plan.step))
		draw_ball(steps, plan.heights[k], k => plan.heights[k])
		const impossible = plan.heights[k] > 20
		if (impossible) steps.text.textContent += ", higher than at first"
		steps.text.setAttribute("font-weight", impossible ? 700 : 400)
		return new Map()
	}
	return { at }
}
