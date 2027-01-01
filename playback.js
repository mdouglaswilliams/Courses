// The player that all playbacks share: the controls, the clock and the dots. playback.jl puts `data`
// and the picture of a lesson in front of this. The picture has its WIDTH, and three functions:
// `clock_text(time)`, `height(plan)`, and `scene(plan, group)`, which draws one plan and returns
//
//     at:    a function that shows a time, and returns where the dots are then, as a Map from a number
//            to { x, y, color }
//            (a picture may also draw everything itself, and return an empty Map)
//     enter: where a new dot starts, and leave: from which x on a dot that has gone fades out
//
// Nothing is simulated here. Where everybody is at a time follows from the times in the recording.
const root = currentScript.closest(".playback")
const find = name => root.querySelector("." + name)
const svg = find("picture"), play = find("play"), clock = find("clock"), slider = find("time")
const speed = find("speed"), choice = find("choice")
const BLUE = "#2f6fb5", ORANGE = "#d9730d", FAINT = { opacity: 0.75 }
const calm = matchMedia("(prefers-reduced-motion: reduce)")

function add(parent, name, attributes, text) {
	const element = document.createElementNS("http://www.w3.org/2000/svg", name)
	for (const key in attributes) element.setAttribute(key, attributes[key])
	if (text !== undefined) element.textContent = text
	parent.appendChild(element)
	return element
}

const label = (parent, x, y, text, more = {}) => add(parent, "text", { x, y, "font-size": 12, ...more }, text)
const box = (parent, x, y, width) => add(parent, "rect", { x, y, width, height: 26, rx: 5, fill: "none", stroke: "currentColor", "stroke-opacity": 0.45 })

// The name of a plan at the left, and its numbers at the right. Returns the text for the numbers.
function heading(parent, name) {
	label(parent, 0, 14, name, { "font-size": 14, "font-weight": 700 })
	return label(parent, WIDTH, 14, "", { "font-size": 13, "text-anchor": "end" })
}

// Makes a box stand out, or not
function mark(box, text, on, dashed) {
	text.setAttribute("font-weight", on ? 700 : 400)
	box.setAttribute("stroke", on ? ORANGE : "currentColor")
	box.setAttribute("stroke-opacity", on ? 1 : 0.45)
	box.setAttribute("stroke-width", on ? 2 : 1)
	box.setAttribute("stroke-dasharray", dashed ? "5 4" : "none")
}

// Which of several people with the same work each job goes to: the one who is free first
function share_out(jobs, units) {
	const free = Array(units).fill(-Infinity), who = {}
	for (const [i, start, end] of jobs.sort((a, b) => a[1] - b[1])) {
		const k = free.indexOf(Math.min(...free))
		who[i] = k
		free[k] = end
	}
	return who
}

// Puts a queue in a row that ends at x. A long one moves closer together.
function line_up(queue, x, y, room, places, widest = 10) {
	const step = Math.min(widest, room / Math.max(queue.length - 1, 1))
	queue.forEach((p, k) => places.set(p.i, { x: x - step * k, y, color: p.color }))
}

// A scene with its dots. Returns a function that shows it at a time. `part` is how much of their way the
// dots go in this frame: 1 is all of it. That function returns whether any dot is still on its way.
function moving_scene(plan, y0) {
	const group = add(svg, "g", { transform: `translate(0 ${y0})` })
	const { at, enter, leave } = scene(plan, group)
	const dots = add(group, "g", {}), shown = new Map()     // the dots on the page, by number
	return (time, part) => {
		const places = at(time)
		let moving = false
		for (const [i, place] of places) {
			if (!shown.has(i)) shown.set(i, { ...enter, seen: 1, circle: add(dots, "circle", { r: 4.5 }) })
			shown.get(i).goal = place
		}
		for (const [i, dot] of shown) {
			const gone = !places.has(i)
			if (gone && !dot.leaving) {
				// Out at the other end of the box, so that the dot doesn't cover the text. Further right, it only fades.
				dot.leaving = true
				if (dot.x < leave) dot.x = leave
				dot.goal = { x: dot.x === leave ? leave + 24 : dot.x, y: dot.y }
			}
			const goal = dot.goal
			if (gone && part === 1) { dot.circle.remove(); shown.delete(i); continue }
			dot.x += (goal.x - dot.x) * part
			dot.y += (goal.y - dot.y) * part
			dot.seen += ((gone ? 0 : 1) - dot.seen) * part
			if (gone && dot.seen < 0.05) { dot.circle.remove(); shown.delete(i); continue }
			if (gone || Math.abs(goal.x - dot.x) + Math.abs(goal.y - dot.y) > 0.3) moving = true
			dot.circle.setAttribute("cx", dot.x.toFixed(1))
			dot.circle.setAttribute("cy", dot.y.toFixed(1))
			dot.circle.setAttribute("opacity", dot.seen.toFixed(2))
			if (!gone) dot.circle.setAttribute("fill", goal.color)
		}
		return moving
	}
}

let time = data.start, playing = false, frame = null, before = null, scenes = []

function show(part) {
	const text = clock_text(time)
	clock.textContent = text
	slider.value = time
	slider.setAttribute("aria-valuetext", text)
	return scenes.map(one => one(time, part)).some(moving => moving)
}

function step(now) {
	const passed = Math.min((now - (before ?? now)) / 1000, 0.1)   // in seconds, and not too many after a pause
	before = now
	if (playing) time = Math.min(time + passed * Number(speed.value), data.end)
	const moving = show(calm.matches ? 1 : 1 - Math.exp(-passed / 0.12))
	if (playing && time >= data.end) press(false)
	frame = playing || moving ? requestAnimationFrame(step) : null
	if (frame === null) before = null
}

function press(on) {
	playing = on
	play.textContent = on ? "⏸ Pause" : "▶ Play"
	if (on && time >= data.end) { time = 0; show(1) }
	if (on && frame === null) frame = requestAnimationFrame(step)
}

function draw() {
	svg.replaceChildren()
	// As high as the highest plan needs, so that the page doesn't jump when the reader chooses another
	const chosen = data.plans[Number(choice.value)]
	const others = data.alone ? data.plans : data.plans.slice(1), second = data.alone ? 0 : height(data.plans[0]) + 10
	svg.setAttribute("viewBox", `-8 0 ${WIDTH + 16} ${second + Math.max(...others.map(height))}`)
	scenes = data.alone ? [moving_scene(chosen, 0)] : [moving_scene(data.plans[0], 0), moving_scene(chosen, second)]
	show(1)
}

slider.max = data.end
// Large enough to read on a phone, and not too large on a wide screen
svg.style.minWidth = `${0.86 * WIDTH}px`
svg.style.maxWidth = `${1.3 * WIDTH}px`
play.onclick = () => press(!playing)
slider.oninput = () => { time = Number(slider.value); show(1) }
choice.onchange = draw
draw()
// On a narrow screen, the picture scrolls sideways. Start at the right, where it happens.
requestAnimationFrame(() => { find("wide").scrollLeft = 1000 })
// Pluto says so when the cell is run again or deleted
invalidation.then(() => { playing = false; if (frame !== null) cancelAnimationFrame(frame) })
