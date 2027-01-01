### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Time in steps: a falling and bouncing ball"
#> description = "Lesson 2 of Simulation with EventLoom: a clock that moves in small equal steps, and what the size of a step does"

using Markdown
using InteractiveUtils

# This Pluto notebook uses @bind for interactivity. When running this notebook outside of Pluto, the following 'mock version' of @bind gives bound variables a default value (instead of an error).
macro bind(def, element)
    #! format: off
    return quote
        local iv = try Base.loaded_modules[Base.PkgId(Base.UUID("6e696c72-6542-2067-7265-42206c756150"), "AbstractPlutoDingetjes")].Bonds.initial_value catch; b -> missing; end
        local el = $(esc(element))
        global $(esc(def)) = Core.applicable(Base.get, el) ? Base.get(el) : iv(el)
        el
    end
    #! format: on
end

# ╔═╡ de22a7c9-1f3a-4819-9ca8-09a199491988
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "02-checks.jl"))
	include(joinpath(@__DIR__, "02-playback.jl"))
	using .Tools, .Checks, .Playback
end;

# ╔═╡ 3cdc3ef9-1b1f-4ae3-9862-c36549d13823
md"""
# Time in steps: a falling and bouncing ball

*Simulation with EventLoom, lesson 2 of 12. About an hour.*

You drop a ball from a height of 20 meters. **When does it land, and how high does it bounce?**

In lesson 1 nothing happened *at a time*. This lesson adds a clock, and with it you have a real simulation. It is the simplest kind: the clock moves in small equal steps, and at each step you work out what has changed.

By the end you will be able to:

- simulate something that changes over time, one step at a time;
- see how the size of a step changes the answer;
- say when steps are a waste of effort.

**Before you start:** do lesson 1, or know how a notebook works and how to read a small Julia function. You don't need to remember any physics.
"""

# ╔═╡ 2fe361da-3e00-4c17-952b-71df507cbc00
TableOfContents(title = "Lesson 2")

# ╔═╡ 49d62a88-4b9c-48b4-bc37-cdd7129eeae4
md"""
## 1. By hand

To simulate a ball, you need to know two things about it at any moment. Together they are its **state**:

- its **height**, in meters above the ground;
- its **velocity**, in meters per second. Up is positive, so a falling ball has a negative velocity.

Gravity makes the velocity go down by 10 every second. (It is nearer to 9.8, but 10 keeps the arithmetic easy.) We leave out the air.

Take steps of half a second. In each step:

> new height = height + velocity × 0.5
>
> new velocity = velocity − 10 × 0.5

Both use the state at the **start** of the step. This is called **Euler's method**.

| Time | Height | Velocity |
|--:|--:|--:|
| 0 | 20 | 0 |
| 0.5 | 20 + 0 × 0.5 = 20 | 0 − 5 = −5 |
| 1 | 20 − 5 × 0.5 = 17.5 | −5 − 5 = −10 |
| 1.5 | ? | −15 |
| 2 | ? | −20 |

### Exercise 1: finish the table

What are the heights at 1.5 and at 2 seconds?
"""

# ╔═╡ 4c616629-7f34-4062-9028-1998a1f4569c
my_heights = [20, 20, 17.5, missing, missing]

# ╔═╡ 3a4dae70-a37b-433b-a0bb-0d03d100f42f
check_table(my_heights)

# ╔═╡ f7ab9fa4-87c3-4e91-ad4b-3c3e001ae2dd
solution(md"""
- At 1.5 seconds: 17.5 − 10 × 0.5 = **12.5**.
- At 2 seconds: 12.5 − 15 × 0.5 = **5**.

```julia
my_heights = [20, 20, 17.5, 12.5, 5]
```
""")

# ╔═╡ a98682af-722a-4429-9ab1-3cec13866dc4
md"""
### How good is it?

For a ball that only falls, there is an exact formula: after `t` seconds the height is 20 − 5t². So at 2 seconds it is 20 − 5 × 4 = **0**. The ball lands at exactly 2 seconds, and your table says that it is still 5 meters up.

You didn't make a mistake. In the first step, the ball doesn't move at all, as its velocity is 0 at the start. A real ball starts to fall at once. In every step we act as if the velocity stays the same until the end of it, and so our ball is always a little late.

## 2. One step in Julia

A step takes a state and gives the next one. So the function returns **two** values. In Julia you write them with a comma, and take them apart in the same way:
"""

# ╔═╡ e5fe3328-773b-487b-935f-eb7079a29894
let
	a, b = 3, 4      # a is 3, and b is 4
	a, b = b, a      # both change at once, so this swaps them
	a, b
end

# ╔═╡ 7dae1df1-2035-4694-8d63-2f4dc8046938
md"""
### Exercise 2: write the step

`dt` is the size of the step in seconds. The velocity is right already, but the ball stays where it is. Correct the height.
"""

# ╔═╡ 7b8cac44-3d3a-4b22-aea0-198e04908c72
function my_step(height, velocity, dt)
	new_height = height
	new_velocity = velocity - 10 * dt
	return new_height, new_velocity
end

# ╔═╡ d10c53aa-6e45-4dd8-9e37-71b4c93d9d39
check_step(my_step)

# ╔═╡ 18fcbc11-fbe3-45d2-9c15-4bf41f97eed9
solution(md"""
```julia
function my_step(height, velocity, dt)
	new_height = height + velocity * dt
	new_velocity = velocity - 10 * dt
	return new_height, new_velocity
end
```
""")

# ╔═╡ 9f1eb6bc-c5c5-4f5d-9015-1b78c2df3d74
md"""
## 3. Let the clock run

From here on, the lesson uses its own copy of that function, `next_step`. To simulate a fall, take one step after another, and write down where the ball is:
"""

# ╔═╡ 898faa36-72df-4f60-83fa-b9a990eec5c7
md"""
*New Julia:*

- `push!(list, x)` adds `x` to the end of a list. The `!` is only a part of the name. It warns you that the function changes what you give it.
- `round(Int, x)` rounds to a whole number, which here is the number of steps.

This is your table again, as Julia worked it out:
"""

# ╔═╡ c60e9ba3-4f1d-4426-a55f-78a981d0b993
md"""
The first list has the times, and the second the heights. That is all there is to a simulation with fixed steps: **a state, a rule for one step, and a loop.** Games and weather forecasts are built around the same loop.

Now make the steps smaller. The dashed line is the exact formula:
"""

# ╔═╡ 91df4ed8-8c38-4f38-9e42-93b68a6e1916
md"Step: $(@bind dt Slider([0.01, 0.05, 0.1, 0.25, 0.5]; default = 0.5, show_value = true)) seconds"

# ╔═╡ 25bd9ab1-884d-45d4-bb41-decae0c5f1a6
md"""
Watch the error when you go from 0.5 to 0.25. Half the step gives half the error, for twice the work.

In lesson 1, ten times closer took a **hundred** times the work. Here it takes only ten times. The two errors have different causes: that one came from chance, and this one comes from the steps. Running this simulation again doesn't help, as it gives the same wrong answer every time.

### Exercise 3: close enough

What is the **largest** step that puts the ball within 0.01 meters of the right height at 2 seconds? The slider doesn't go that far, so look for a pattern.
"""

# ╔═╡ 6275ab81-6646-45c6-ba38-e7ee7f7289a3
good_step = missing

# ╔═╡ 57d975c0-0803-471d-9466-e4b157c9a394
check_accuracy(good_step)

# ╔═╡ 62a56060-f079-45ee-8f5a-9d890e5e361c
solution(md"""
A step of 0.5 is off by 5 meters, 0.1 by 1 meter, and 0.01 by 0.1 meters. So the error is 10 times the step:

```julia
good_step = 0.001
```
""")

# ╔═╡ 8ea8aaac-4c1d-4a8c-ab4e-e62af3be05fd
md"""
## 4. Bounce

When the ball hits the ground, it turns around. It also loses some of its speed: this ball keeps 75% of it.

**Predict first:** it is dropped from 20 meters. How high does it come back up?

### Exercise 4: write the bounce

The ball almost never lands exactly at the end of a step. So we look *after* each step whether it is below the ground. If it is, put it back on the ground, at 0, and send it up with 75% of its speed. If it isn't, leave it alone.
"""

# ╔═╡ e08497ba-6ccc-4553-8257-3409fce4c486
function my_bounce(height, velocity)
	if height < 0
		return height, velocity      # change this line
	else
		return height, velocity
	end
end

# ╔═╡ 3a3a7505-64d6-4912-91f2-d41451ffbfef
check_bounce(my_bounce)

# ╔═╡ 4c25649d-bd38-494e-bd3f-49e51705be5e
solution(md"""
The minus sign turns the ball around:

```julia
function my_bounce(height, velocity)
	if height < 0
		return 0.0, -0.75 * velocity
	else
		return height, velocity
	end
end
```
""")

# ╔═╡ a8676386-f024-498c-ae84-033e6b6b09cf
md"""
The loop is the same as before, with one more line. The lesson's own copy of your function is called `bounce`:
"""

# ╔═╡ a17abc4c-b529-4bba-a3ed-8e4e45a23e94
md"Step: $(@bind bounce_dt Slider([0.01, 0.05, 0.1, 0.25, 0.5, 1.0]; default = 0.01, show_value = true)) seconds"

# ╔═╡ 0e02af91-8e43-475f-916b-a071469ed32e
solution(md"""
It should reach **11.25 meters**, a little more than half. The ball comes back up with 75% of its speed, but the height goes with the **square** of the speed: 0.75 × 0.75 = 0.5625, and 0.5625 × 20 = 11.25.
"""; summary = "How high does it bounce?")

# ╔═╡ 478a16ff-398c-45d0-bd27-c9ab03f2d080
md"""
### Exercise 5: a step that is too large

Move the slider to the right. The bounces come later and go higher, and soon the ball does something that no ball can do: it bounces back **higher than where it was dropped**.

What is the smallest step on the slider for which that happens?
"""

# ╔═╡ 40877db5-1fba-4922-a4f3-aab868665e49
too_large = missing

# ╔═╡ a761fda3-ee94-4816-a284-c7fa258b46c9
check_too_large(too_large)

# ╔═╡ 227badf3-e5e9-42d1-93d3-95a912974396
solution(md"""
With 0.25 seconds the first bounce reaches 16.4 meters, and with 0.5 seconds it reaches 22.5:

```julia
too_large = 0.5
```
""")

# ╔═╡ b31030dd-72c8-4478-86be-b509ffad15dd
md"""
A step that is too large doesn't only make the answer less exact. It can make it **impossible**, here a ball that gets energy from nowhere. And nothing warned you: the code ran without an error, and drew a nice curve.

So check a simulation like this in two ways:

- **Halve the step.** If the answer changes much, the step was too large.
- **Look for something that can't happen**, such as a ball that goes higher each time.

Here are both balls, side by side. This is a playback: both have already bounced, and the page only shows where they were. So it also works in the web copy, without Julia. The rings show where a ball was at the last few steps. Press **Play**, and then try smaller steps:
"""

# ╔═╡ b92cf927-fe6f-4d20-979c-34dc1e7cea32
md"""
The blue ball jumps, as the simulation knows its height only at the end of each step. In every step of the fall, it stays a little behind the exact ball. So it lands too late, and by then it has become too fast.

## 5. When steps are a waste

The ball changes all the time, so there is something to do in every step. Now think of a bank. Seven customers come in, and the last one leaves after 16 minutes. With steps of one second, that makes 16 × 60 = 960 steps.

But how often does something **happen**? Each customer arrives once and leaves once, which makes 14 events. In nearly all of the 960 steps, you would look around the bank and find that nothing has changed.

Larger steps don't help. If you look once a minute, a customer who comes at half past has to wait for the clock.

There is a better way: **let the clock jump** from one event straight to the next. Then you have 14 things to do instead of 960, and every time is exact. That is called **discrete-event simulation**. It is what EventLoom does, and it is what the next lesson is about.

| | The clock moves | Good for |
|:--|:--|:--|
| **Fixed steps** | by the same small amount | what changes all the time: balls, weather, games |
| **Events** | to the next moment when something happens | what changes now and then: queues, machines, projects |

Some models need both. Lesson 11 has a furnace, where ingots arrive now and then, and heat up all the time.

## 6. Three common mistakes

**Mixing old and new values.** With Euler's method, a step uses only the *old* state. If you change the height or the velocity too early, you get another method without noticing. That is why `my_step` gives the new values other names.

**Adding up the time.** Computers can't store 0.1 exactly, just as you can't write ⅓ exactly in decimals. The small errors add up. How many steps of 0.1 fit into one second?
"""

# ╔═╡ 5d98207a-89c4-42d4-a04d-2e52fcd1c132
let
	time = 0.0
	steps = 0
	while time < 1
		time += 0.1
		steps += 1
	end
	steps, time
end

# ╔═╡ 11ed47c5-5de6-4421-b4ab-a11b1976b299
md"""
It takes 11, because after ten steps the time is 0.9999999999999999, which is still less than 1. So `fall` counts whole steps, and works out the time as `i * dt`. For the same reason, don't ask whether two decimal numbers are equal with `==`. Use `≈` instead, which allows for tiny differences. (In Julia, type `\approx` and then press Tab.)

**Trusting a smooth curve.** You have seen how wrong one can be.

## Summary

- A simulation has a **state**, and a clock. With fixed steps, a rule gives the next state from the one before.
- With Euler's method, half the step gives about half the error, for twice the work.
- A step that is too large can give results that are impossible, without any warning.
- Halve the step to find out whether it is small enough.
- When something happens only now and then, let the clock jump to the next event instead.

## If you want more

1. Use the *new* velocity for the height, and the old height. Copy `next_step` into a new cell with another name, change it, and compare its error at 2 seconds. Is it better, or is it wrong in the other direction? What about the average of both velocities?
2. Add air: let the velocity change by `(-10 - 0.05 * velocity * abs(velocity)) * dt`. How fast does the ball fall in the end, if you drop it from high enough?
3. In theory, this ball bounces infinitely often, and still comes to rest after exactly 14 seconds. Can you see why? What does the simulation do after 14 seconds?

**Next:** in lesson 3 you follow the customers of a bank by hand, from event to event, and then build the bank in EventLoom.
"""

# ╔═╡ 47834cbb-4ad5-4ef7-81ec-5af2ee730a3d
"The height and velocity of the ball after `dt` seconds, with Euler's method."
next_step(height, velocity, dt) = height + velocity * dt, velocity - 10 * dt

# ╔═╡ f361a8ba-4d9e-43da-95c9-887c07a39d54
function fall(dt, seconds)
	height, velocity = 20.0, 0.0
	times, heights = [0.0], [height]
	for i in 1:round(Int, seconds / dt)
		height, velocity = next_step(height, velocity, dt)
		push!(times, i * dt)
		push!(heights, height)
	end
	return times, heights
end

# ╔═╡ 89dbef59-ed61-45d7-844c-967a870853f3
fall(0.5, 2)

# ╔═╡ acd14f74-8231-4363-aaf4-d53d4dee9135
"Turn a ball around that is below the ground."
bounce(height, velocity) = height < 0 ? (0.0, -0.75 * velocity) : (height, velocity)

# ╔═╡ 048f0aa6-cbde-40f3-b7a6-c21a4a0a0f7b
function fall_and_bounce(dt, seconds)
	height, velocity = 20.0, 0.0
	times, heights = [0.0], [height]
	for i in 1:round(Int, seconds / dt)
		height, velocity = next_step(height, velocity, dt)
		height, velocity = bounce(height, velocity)
		push!(times, i * dt)
		push!(heights, height)
	end
	return times, heights
end

# ╔═╡ bed3256a-0ed8-46ee-b89a-aa35a0bc9a98
"The exact height after `t` seconds, with bounces."
function exact_height(t)
	t <= 2 && return 20 - 5t^2
	t -= 2
	velocity = 15.0      # 75% of 20, up from the ground
	while t > velocity / 5
		t -= velocity / 5      # the time from one bounce to the next
		velocity *= 0.75
	end
	return velocity * t - 5t^2
end

# ╔═╡ 069299d6-5311-4b1e-98bc-01ca95568047
playback(exact_height, [dt => fall_and_bounce(dt, 10) for dt in (0.5, 0.25, 0.1, 0.01)])

# ╔═╡ 53eb06bc-bdfb-4e1f-a67c-0da021555a6b
"Draw a fall of 2 seconds beside the exact one."
function show_fall(dt)
	times, heights = fall(dt, 2)
	exact = 0:0.02:2
	off = round(last(heights); digits = 2)
	ExperimentalLayout.vbox([
		Markdown.parse("After 2 seconds and **$(length(times) - 1) steps**, the ball is **$off meters** too high."),
		line_chart(["in steps of $dt s" => (times, heights), "exact" => (exact, exact_height.(exact))];
		           x = "Seconds", y = "Height in meters")])
end

# ╔═╡ c0d63f22-fc92-4951-bc7d-cf7569eebc50
show_fall(dt)

# ╔═╡ 63fe604e-03ef-4a5a-82e0-8e971d58e7a7
"Draw 10 seconds of a bouncing ball beside the exact ones."
function show_bounce(dt)
	exact = 0:0.02:10
	line_chart(["in steps of $dt s" => fall_and_bounce(dt, 10), "exact" => (exact, exact_height.(exact))];
	           x = "Seconds", y = "Height in meters")
end

# ╔═╡ 52e2a870-92ef-43d7-a131-a6f3298889d8
show_bounce(bounce_dt)

# ╔═╡ Cell order:
# ╟─3cdc3ef9-1b1f-4ae3-9862-c36549d13823
# ╟─2fe361da-3e00-4c17-952b-71df507cbc00
# ╟─49d62a88-4b9c-48b4-bc37-cdd7129eeae4
# ╠═4c616629-7f34-4062-9028-1998a1f4569c
# ╟─3a4dae70-a37b-433b-a0bb-0d03d100f42f
# ╟─f7ab9fa4-87c3-4e91-ad4b-3c3e001ae2dd
# ╟─a98682af-722a-4429-9ab1-3cec13866dc4
# ╠═e5fe3328-773b-487b-935f-eb7079a29894
# ╟─7dae1df1-2035-4694-8d63-2f4dc8046938
# ╠═7b8cac44-3d3a-4b22-aea0-198e04908c72
# ╟─d10c53aa-6e45-4dd8-9e37-71b4c93d9d39
# ╟─18fcbc11-fbe3-45d2-9c15-4bf41f97eed9
# ╟─9f1eb6bc-c5c5-4f5d-9015-1b78c2df3d74
# ╠═f361a8ba-4d9e-43da-95c9-887c07a39d54
# ╟─898faa36-72df-4f60-83fa-b9a990eec5c7
# ╠═89dbef59-ed61-45d7-844c-967a870853f3
# ╟─c60e9ba3-4f1d-4426-a55f-78a981d0b993
# ╟─91df4ed8-8c38-4f38-9e42-93b68a6e1916
# ╟─c0d63f22-fc92-4951-bc7d-cf7569eebc50
# ╟─25bd9ab1-884d-45d4-bb41-decae0c5f1a6
# ╠═6275ab81-6646-45c6-ba38-e7ee7f7289a3
# ╟─57d975c0-0803-471d-9466-e4b157c9a394
# ╟─62a56060-f079-45ee-8f5a-9d890e5e361c
# ╟─8ea8aaac-4c1d-4a8c-ab4e-e62af3be05fd
# ╠═e08497ba-6ccc-4553-8257-3409fce4c486
# ╟─3a3a7505-64d6-4912-91f2-d41451ffbfef
# ╟─4c25649d-bd38-494e-bd3f-49e51705be5e
# ╟─a8676386-f024-498c-ae84-033e6b6b09cf
# ╠═048f0aa6-cbde-40f3-b7a6-c21a4a0a0f7b
# ╟─a17abc4c-b529-4bba-a3ed-8e4e45a23e94
# ╟─52e2a870-92ef-43d7-a131-a6f3298889d8
# ╟─0e02af91-8e43-475f-916b-a071469ed32e
# ╟─478a16ff-398c-45d0-bd27-c9ab03f2d080
# ╠═40877db5-1fba-4922-a4f3-aab868665e49
# ╟─a761fda3-ee94-4816-a284-c7fa258b46c9
# ╟─227badf3-e5e9-42d1-93d3-95a912974396
# ╟─b31030dd-72c8-4478-86be-b509ffad15dd
# ╟─069299d6-5311-4b1e-98bc-01ca95568047
# ╟─b92cf927-fe6f-4d20-979c-34dc1e7cea32
# ╠═5d98207a-89c4-42d4-a04d-2e52fcd1c132
# ╟─11ed47c5-5de6-4421-b4ab-a11b1976b299
# ╟─de22a7c9-1f3a-4819-9ca8-09a199491988
# ╟─47834cbb-4ad5-4ef7-81ec-5af2ee730a3d
# ╟─acd14f74-8231-4363-aaf4-d53d4dee9135
# ╟─bed3256a-0ed8-46ee-b89a-aa35a0bc9a98
# ╟─53eb06bc-bdfb-4e1f-a67c-0da021555a6b
# ╟─63fe604e-03ef-4a5a-82e0-8e971d58e7a7
