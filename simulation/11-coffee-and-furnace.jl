### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Quantities that change all the time"
#> description = "Lesson 11 of Simulation with EventLoom: continuous models of a cooling cup of coffee and of ingots that heat up in a furnace"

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

# ╔═╡ 443642ed-3442-4e8a-a5df-e8646dbe5be9
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	using Random: Xoshiro
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "11-checks.jl"))
	include(joinpath(@__DIR__, "11-playback.jl"))
	using .Tools, .Checks, .Playback
end;

# ╔═╡ bbb11a0d-263b-4b12-9068-97f2ea7dd03c
md"""
# Quantities that change all the time

*Simulation with EventLoom, lesson 11 of 12. About an hour.*

You have a hot coffee, and some cold milk. You want to drink in ten minutes, as hot as possible. **Do you pour in the milk now, or just before you drink?** And a steelworks heats ingots in a furnace with seven pits, where a queue is growing. **Does it need another pit?** Both questions are about temperatures, and those don't change at events. They change all the time.

By the end you will be able to:

- describe a quantity by how fast it changes, and let the engine work out the rest;
- let a process wait until such a quantity reaches a value;
- check the result with a formula, where there is one;
- mix this with events, queues and arrivals.

**Before you start:** do lesson 10. From lesson 2, you need the idea of taking small steps in time. You don't need to know any calculus.
"""

# ╔═╡ 1a7b8be8-2b38-41f2-a9ee-15829e7a43b5
TableOfContents(title = "Lesson 11")

# ╔═╡ 4870e5ba-3143-4ddf-9ba4-91af221a17f4
md"""
## 1. How fast does coffee cool?

A cup of coffee has 90 degrees, and the room has 20. At first, the coffee cools quickly. Later, when it is only lukewarm, it hardly changes any more. The rule behind this is simple: **the greater the difference to the room, the faster it cools.** For our cup:

> In each minute, the temperature falls at a rate of 0.1 × (temperature − 20) degrees.

At 90 degrees, that is 7 degrees a minute. At 30 degrees, it is only 1.

### Exercise 1: think before you simulate

It takes about 7 minutes until the coffee is down from 90 to 55 degrees. About how many minutes does it take, from the beginning, until it is down to **37.5**?

Look at the difference to the room, and not at the temperature.
"""

# ╔═╡ ec0a8747-fd0e-4590-8a36-02ab61582bc9
my_minutes = missing

# ╔═╡ 44df3996-69b6-4de4-aa60-935857a44b58
check_minutes(my_minutes)

# ╔═╡ d6912a2b-1f9b-4d30-8cbd-08ebc0fe4a41
solution(md"""
The difference to the room is 70 at first, and 35 after 7 minutes. That is half. The same rule holds from there on, so after another 7 minutes it is half of that, 17.5. And 20 + 17.5 is 37.5.

```julia
my_minutes = 14
```
""")

# ╔═╡ 49244e00-40fa-476e-b473-b0c66e399f7a
md"""
## 2. Let the engine do it

In lesson 2, you moved a ball with small steps: work out how fast it is, take a step, and repeat. Coffee works the same way. But small steps are many steps, and large ones are wrong.

EventLoom does this for you. You only say how fast the temperature changes. Three things are new:

- `temp = Variable(90; continuous = true)` makes a quantity that can change all the time. `temp[]` is its value now.
- `@work_continuously until condition begin … end` lets time pass, until the condition is true.
- `temp.dt = …` inside it says **how fast** `temp` changes, per unit of time. A negative number means that it falls.

### Exercise 2: a cup of coffee

This coffee starts at the temperature `start`, and waits until it is down to `limit`. But it doesn't cool yet. Replace the 0 by the rule of section 1.
"""

# ╔═╡ 1bad425a-75bb-4670-81aa-48318f9e26bd
@process my_coffee(start, limit, ready) begin
	temp = Variable(start; continuous = true)
	@work_continuously until temp[] <= limit begin
		temp.dt = 0
	end
	ready[1] = current_time()
end

# ╔═╡ 982ee96c-cfe3-4ab9-8de9-4ce62f10a9b7
check_coffee(my_coffee)

# ╔═╡ 70bf83b5-e7b4-46d1-8c2b-ef5c42a23b41
solution(md"""
```julia
@process my_coffee(start, limit, ready) begin
	temp = Variable(start; continuous = true)
	@work_continuously until temp[] <= limit begin
		temp.dt = -0.1 * (temp[] - 20)
	end
	ready[1] = current_time()
end
```
""")

# ╔═╡ 5bedef24-67c2-4376-9e26-576e124409db
md"""
You can drink the coffee when it is down to 40 degrees. This is how it gets there:
"""

# ╔═╡ 653b7854-fd31-4b11-a50a-803fc7eb6659
md"""
### How good is that?

For this coffee, there is a formula, so we can check. The difference to the room is multiplied by the same factor in every minute. After `t` minutes, it is

> (start − 20) × exp(−0.1 × t)

If you solve that for the time at which the coffee is down to `limit`, you get

> t = log((start − 20) ÷ (limit − 20)) ÷ 0.1

(`log` is the natural logarithm, as in lesson 7. It undoes `exp`.)

### Exercise 3: the formula

Write it in Julia.
"""

# ╔═╡ c00d8b39-25be-4e4b-baf5-161d961e8b16
function my_formula(start, limit)
	return missing
end

# ╔═╡ 13554145-f81b-4eed-a689-b00e8ce6cf3b
check_formula(my_formula)

# ╔═╡ fed61ea0-1ca6-48ef-818b-c18e4b44f190
solution(md"""
```julia
function my_formula(start, limit)
	return log((start - 20) / (limit - 20)) / 0.1
end
```
""")

# ╔═╡ 0ecdcfb5-37f7-4548-a580-38853940009e
md"""
Now compare it with the steps of lesson 2, and with the engine. The last column says how often each of them asked how fast the coffee cools:
"""

# ╔═╡ 6068ed20-0e20-4d39-97de-64e9088a9266
md"""
The engine is closer than twelve thousand small steps, with far less work. It does two things better:

- It asks for the rate **several times within a step**, so that it knows how the rate changes on the way.
- It chooses the length of each step itself. When it finds that a step was too rough, it takes a shorter one. When all goes well, it takes longer ones.

And it finds the moment at which `until` becomes true, and doesn't step past it.

**If there is a formula, why simulate?** Because the formula is only for a cup that nobody touches.

## 3. Milk

Your cup has 200 ml of coffee. You add 50 ml of milk from the fridge, with 5 degrees. The mixture has the temperature in between, but closer to the coffee, as there is more of it: 200 of 250 parts are coffee, and 50 are milk.

A sudden change like this is an **event**. It may simply set the variable, and the coffee goes on cooling from there.

### Exercise 4: pour

Let `temp` have the temperature of the mixture. `temp[] = x` sets it.
"""

# ╔═╡ 8971c948-de50-4cfc-86cc-983add623aa7
@event my_milk(temp) begin
	temp[] = temp[]
end

# ╔═╡ 84862f13-28e3-4a6b-92a9-926806e3c624
check_milk(my_milk)

# ╔═╡ 18bc6ada-ec9e-4e5d-ace3-2917eff9ad85
solution(md"""
```julia
@event my_milk(temp) begin
	temp[] = 0.8 * temp[] + 0.2 * 5
end
```
""")

# ╔═╡ 8ea094e5-7fb9-4ce5-bd50-448e2ef7104b
md"""
**Predict first:** you drink at minute 10. When do you pour, to have it as hot as possible?
"""

# ╔═╡ 45de26a8-3f3b-486d-b48f-66852da259eb
md"Milk at minute $(@bind milk_minute Slider(0:10; default = 10, show_value = true))"

# ╔═╡ 273454dd-6b3a-4fcc-9127-a1282705b30c
md"""
**Pour at once.** Hot coffee loses heat faster than lukewarm coffee. Milk makes it lukewarm early, so it loses less to the room. After ten minutes, that makes about 2 degrees.

But maybe you ask another question: when can you **drink**, at 40 degrees? Then you want it to lose heat, and you leave it black for as long as you can. Pour at minute 9, and it is ready about 45 seconds earlier than if you pour at once. As in lesson 9, the best choice depends on what you want.

(More liquid also cools more slowly. The model leaves that out. It would make early milk even better for a hot coffee.)

## 4. A furnace

Now a model with everything in it. **Ingots** are blocks of steel. They come to a furnace, wait for one of seven pits, and heat up there until they are hot enough to be rolled:

- They arrive at random, one an hour on average.
- They are cold, with 100 to 200 degrees, and have to get to between 800 and 1,000.
- The furnace has 1,500 degrees. In an hour, an ingot heats up by about 0.12 × (1500 − temperature). The factor is a little different for each one, its `speed`.
"""

# ╔═╡ dea7b7e0-0b49-4340-8168-667057a695f7
function batch(run; n = 100, gap = 1.0)
	rng = Xoshiro(seed(run, 1))
	gaps = [-gap * log(1 - rand(rng)) for i in 1:n-1]
	between(kind, low, high) = [low + (high - low) * rand(Xoshiro(seed(run, kind, i))) for i in 1:n]
	return (; arrivals = cumsum([0; gaps]), cold = between(2, 100, 200),
	          hot = between(3, 800, 1000), speed = between(4, 0.10, 0.14))
end

# ╔═╡ 7f869f60-3797-48fa-991e-fe777b4a0fb4
md"""
### Exercise 5: heat an ingot

An ingot takes a pit like a customer takes a teller. But nobody knows beforehand how long it will stay. It stays **until** it is hot enough.

Put a `@work_continuously` in the place of the comment. The ingot heats up by `batch.speed[i] * (1500 - temp[])`, until it has at least `batch.hot[i]` degrees.
"""

# ╔═╡ 96addd02-c177-438a-913d-e005ca495048
@process my_ingot(i, batch, pits, log) begin
	arrived = current_time()
	temp = Variable(batch.cold[i]; continuous = true)
	@with_resource pits begin
		log.waits[i] = current_time() - arrived
		# Your turn
		log.heats[i] = current_time() - arrived - log.waits[i]
	end
end

# ╔═╡ 7c2f2ed0-0e3e-45b9-ab72-6f3ea95562d0
check_ingot(my_ingot)

# ╔═╡ fa8f5dc7-b66f-496d-b86f-7043cbcf81ca
solution(md"""
Replace the comment with this:

```julia
		@work_continuously until temp[] >= batch.hot[i] begin
			temp.dt = batch.speed[i] * (1500 - temp[])
		end
```
""")

# ╔═╡ 90f06339-73f1-4414-a234-531d087738cd
md"""
Does the furnace need another pit? This is the mean over 100 runs, with 100 ingots each. The **stay** is the wait and the heating together:
"""

# ╔═╡ 2c5b533c-ea0d-4e4a-a36d-0d2b67297a90
md"""
It looks like a good idea. The wait is more than halved, and the time to heat is the same. That is no surprise. An ingot in this model doesn't notice the others.

## 5. Where does the heat come from?

But is that true? A cold block of steel doesn't only get warmer. It also makes the furnace **colder**, as anybody knows who has put frozen food into a hot pan. So the 1,500 degrees aren't a constant. They are one more quantity that changes all the time:

- The **burner** heats the furnace. Without ingots, it would get closer and closer to 2,000 degrees.
- Each ingot takes heat out. When an ingot gets warmer by 100 degrees, the furnace loses 5.

A process that works continuously can read the quantities of others. So the burner reads the ingots, the ingots read the furnace, and the engine works them all out together:
"""

# ╔═╡ 0619db27-7dee-4ad5-ae22-3aa4d86d4911
mutable struct Furnace
	temp                 # its temperature, which the burner makes
	inside               # the ingots in the pits, as pairs (temperature, speed)
end

# ╔═╡ 9bacd250-04eb-4328-8c5c-5db2bf126310
@process burner(furnace, limit) begin
	furnace.temp = Variable(1500; continuous = true, history = false)
	@work_continuously begin
		taken = sum(speed * (furnace.temp[] - temp[]) for (temp, speed) in furnace.inside; init = 0.0)
		furnace.temp.dt = 0.05 * (limit - furnace.temp[]) - 0.05 * taken
	end
end

# ╔═╡ d32f0192-355c-412b-a1c9-4d57a4f25594
@process real_ingot(i, batch, pits, furnace, log) begin
	arrived = current_time()
	temp = Variable(batch.cold[i]; continuous = true, history = false)
	@with_resource pits begin
		log.waits[i] = current_time() - arrived
		push!(furnace.inside, (temp, batch.speed[i]))
		@work_continuously until temp[] >= batch.hot[i] begin
			temp.dt = batch.speed[i] * (furnace.temp[] - temp[])
		end
		filter!(pair -> pair[1] !== temp, furnace.inside)
		log.heats[i] = current_time() - arrived - log.waits[i]
	end
	all(isfinite, log.heats) && stop_simulation()          # the last one
end

# ╔═╡ 8e6f1973-e340-4e67-a4da-ba4149e3f814
md"""
- `mutable struct` makes a type of your own, with named parts that can be changed.
- The burner has no `until`. It works for ever, so somebody has to stop the simulation. The last ingot does.

**Predict first:** the ingots are the same as before. What does this do to their stay? And which helps more, a pit more, or a burner that is a little stronger?
"""

# ╔═╡ e82831be-7a0f-4ad8-bab3-a1e568d79899
md"Pits: $(@bind pits_built Slider(7:12; default = 7, show_value = true)) Burner, in degrees: $(@bind burner_limit Slider(2000:100:2400; default = 2000, show_value = true))"

# ╔═╡ 87611548-a819-4f6e-b890-eb7cf07a4301
md"""
**The first model was wrong by more than 5 hours.** Whenever many ingots are inside, the furnace gets colder. Then each one takes longer, so even more are inside. A busy furnace makes itself slower.

You can watch it do that. This is a playback, so the model has already run, and it also works in the web copy, without Julia. Both furnaces get the same 100 ingots. It starts when today's furnace is at its coldest. Move the time back, press **Play**, and **watch the line below the pits**:
"""

# ╔═╡ 544b5476-db3d-44a0-b409-72e83174a84b
md"""
(I chose batch 43 because its means are close to those of all 100 runs.)

**Another pit** still helps, but look at the time to heat: it goes **up**. More ingots share the same heat.

**A burner that is 10% stronger,** with 2,200 degrees, saves more than 5 hours. For that, you would have to build three pits. What is short is heat, and not room. The first model could never have told you that, as it had all the heat in the world.

No statistics would have warned you either. The intervals of the first model are narrow, and they are right, about a furnace that doesn't exist. Ask of every constant in your model: **does it really stay the same, whatever the others do?**

## 6. Three common mistakes

**Waiting for something that never comes.** Coffee in a room of 20 degrees gets closer and closer to 20, but it doesn't get there. With `until temp[] <= 20`, the run goes on and on. (In Pluto on Windows, you then have to stop the whole notebook.) While you try things out, give the run an end, as with `start_simulation(until = 100)`.

**Asking for exactly equal.** `until temp[] == 40` looks right. But the condition is tested only at the end of each step, and the temperature steps from a bit above 40 to a bit below. With `<=` or `>=`, the engine sees that it has passed, goes back, and finds the moment:
"""

# ╔═╡ 22d8dfb4-8289-42f9-afc1-ec03de5d9f60
md"""
**Doing things while the engine is working out a step.** What is inside `@work_continuously` isn't run once per minute, or once per step. The engine runs it as often as it likes, also for steps that it then throws away. So only work out rates there. Don't count, print or schedule anything.

## Summary

- For a quantity that changes all the time, say how fast it changes, with `v.dt = …`. The engine chooses the steps.
- `@work_continuously until condition` waits for a moment that nobody knows beforehand.
- Events may change such a quantity suddenly, and processes with such quantities can use resources like all others.
- Where there is a formula, check against it. Then go on to what has no formula.
- Quantities can depend on each other. A constant is a claim that they don't.

## If you want more

1. Your coffee stands in the furnace room, which has 35 degrees. When is it down to 40?
2. How busy are the pits? `pits.allocated.stats.mean` is the mean number in use. Compare it for 7 and 12 pits, and explain why it goes up although the ingots are the same.
3. The furnace isn't as busy as it was: an ingot comes only every 1.5 hours. How wrong is the simple model now? When is it good enough?
4. Let only ingots into the furnace while it has at least 1,350 degrees. Do they get through faster, or does it only move the queue?

Working continuously, with `@work_continuously`, goes back to the simulation language SIMSCRIPT II.5. Its extension for that is described in Abdel-Moaty M. Fayek, *Introduction to Combined Discrete-Continuous Simulation Using SIMSCRIPT II.5* (CACI, 2002).

**Next:** the last lesson is a project. You get an airport with a security check, a few questions from the people who run it, and everything that you have learned. Nobody tells you which model to build.
"""

# ╔═╡ e794a735-f427-434a-94df-61dbcd0f05fa
"The mean of a list."
average(list) = sum(list) / length(list)

# ╔═╡ d9bd3beb-55bd-4df9-8739-4e23a67dc57d
"The margin of the mean, for a 95% confidence interval."
function margin(results)
	middle = average(results)
	deviation = sqrt(sum(x -> (x - middle)^2, results) / (length(results) - 1))
	return 1.96 * deviation / sqrt(length(results))
end

# ╔═╡ 5b1d5a96-0e53-49de-95e6-6813f2330dfb
"A number for a table, with a proper minus sign."
rounded(x, digits = 1) = replace(string(round(x; digits) + 0.0), "-" => "−")      # + 0.0 makes -0.0 into 0.0

# ╔═╡ d86c53cd-3227-4af2-872a-5f5593ad60ea
"How fast coffee cools in the room, in degrees a minute."
cooling(temp) = -0.1 * (temp - 20)

# ╔═╡ 828bfc81-2b64-44b8-a67c-be614158b0e0
@event pour_milk(temp) begin
	temp[] = 0.8 * temp[] + 0.2 * 5
end

# ╔═╡ 066f92bc-e86f-4c1b-87a8-c5200620eed1
@event look(temp, seen, k) begin
	seen[k] = temp[]
end

# ╔═╡ 5097beca-b64e-4413-8c50-5289047e62a4
@process cup(seen, times, milk, ready) begin
	temp = Variable(90; continuous = true, history = false)
	isnothing(milk) || @schedule in milk pour_milk(temp)
	for (k, time) in enumerate(times)
		@schedule in time look(temp, seen, k)
	end
	@work_continuously until temp[] <= 40 begin
		temp.dt = cooling(temp[])
	end
	ready[1] = current_time()
	@work_continuously begin
		temp.dt = cooling(temp[])
	end
end

# ╔═╡ 619406a9-3848-4bcf-a4e1-d649113435b3
"The temperatures of a cup at some times, and when it was down to 40 degrees. `milk` is the minute of the milk, or `nothing`."
function cool(times; milk = nothing)
	seen, ready = zeros(length(times)), [NaN]
	@simulation begin
		@schedule at 0 cup(seen, times, milk, ready)
		start_simulation(until = max(20, last(times) + 1))
	end
	return seen, ready[1]
end

# ╔═╡ a5d22a08-5e2b-4f67-b271-36aa1ea5956f
"Draw a cup without milk."
function show_black_coffee()
	times = 0:0.25:20
	return line_chart(["coffee" => (times, first(cool(times))), "room" => ([0, 20], [20, 20])]; x = "Minutes", y = "Degrees")
end

# ╔═╡ f185b84e-724c-433c-b08e-2ed48c456e8e
show_black_coffee()

# ╔═╡ 1ac98992-7869-413f-a09c-61ba5790c6a5
"Draw a cup with milk at a minute, and one without."
function show_milk(minute)
	times = 0:0.1:12
	seen, ready = cool(times; milk = minute)
	black, _ = cool(times)
	at_ten = first(cool([10.01]; milk = minute))[1]      # just after the milk, if it comes at 10
	chart = line_chart(["milk at minute $minute" => (times, seen), "no milk" => (times, black)]; x = "Minutes", y = "Degrees")
	words = Markdown.parse("At minute 10, the coffee with milk has **$(rounded(at_ten)) degrees**. It is down to 40 degrees after **$(rounded(ready, 2)) minutes**.")
	return ExperimentalLayout.vbox([chart, words])
end

# ╔═╡ 39368f98-fa7f-4ec7-9823-21ac3638a674
show_milk(milk_minute)

# ╔═╡ 0434d662-237d-455d-af46-a2e9253485fb
@process counted_coffee(ready, asked) begin
	temp = Variable(90; continuous = true, history = false)
	@work_continuously until temp[] <= 40 begin
		asked[1] += 1                     # only to show how often: a model shouldn't do this
		temp.dt = cooling(temp[])
	end
	ready[1] = current_time()
end

# ╔═╡ d6c6616a-39c1-4cab-9de9-9715eef5b78f
"Compare the steps of lesson 2 and the engine with the formula."
function compare_steps()
	exact = log(70 / 20) / 0.1
	function steps(dt)
		temp, n = 90.0, 0
		while temp > 40
			temp += dt * cooling(temp)
			n += 1
		end
		return n * dt, n
	end
	commas(n) = replace(string(n), r"(?<=\d)(?=(\d{3})+$)" => ",")
	error(t) = abs(t - exact) < 1e-5 ? "less than 0.00001" : string(round(abs(t - exact); sigdigits = 1))
	row(name, (t, n)) = "| $name | $(rounded(t, 4)) | $(error(t)) | $(commas(n)) |\n"
	ready, asked = [NaN], [0]
	@simulation begin
		@schedule at 0 counted_coffee(ready, asked)
		start_simulation()
	end
	return Markdown.parse("| | Minutes until 40 degrees | Off by | Asked |\n|:--|--:|--:|--:|\n| Formula | $(rounded(exact, 4)) | | |\n" *
		row("Steps of 1 minute", steps(1.0)) * row("Steps of 0.1", steps(0.1)) * row("Steps of 0.001", steps(0.001)) *
		row("EventLoom", (ready[1], asked[1])))
end

# ╔═╡ 950e926d-7dc2-4417-88a7-2ae4173726d3
compare_steps()

# ╔═╡ 6fcc3fee-78ba-4c27-a2c3-f778686675f9
@process ingot(i, batch, pits, log) begin
	arrived = current_time()
	temp = Variable(batch.cold[i]; continuous = true, history = false)
	@with_resource pits begin
		log.waits[i] = current_time() - arrived
		@work_continuously until temp[] >= batch.hot[i] begin
			temp.dt = batch.speed[i] * (1500 - temp[])
		end
		log.heats[i] = current_time() - arrived - log.waits[i]
	end
end

# ╔═╡ 7ae61733-11c7-45da-b632-8af3a2ec3df9
"An empty log for `n` ingots."
new_log(n) = (; waits = fill(NaN, n), heats = fill(NaN, n))

# ╔═╡ 41293c6f-14d1-466f-b15a-1371e312fb1b
"The log of a furnace with a constant temperature."
function simple_furnace(batch, n_pits)
	log, pits = new_log(length(batch.cold)), Resource(n_pits, "pits"; history = false)
	@simulation begin
		for (i, time) in enumerate(batch.arrivals)
			@schedule at time ingot(i, batch, pits, log)
		end
		start_simulation()
	end
	return log
end

# ╔═╡ 809c36a5-a53a-4fdc-902f-b0a2d3f939c0
"The log of a furnace that the ingots cool down. `watch` can make a process that looks at the furnace."
function real_furnace(batch, n_pits, limit; watch = nothing)
	log, pits = new_log(length(batch.cold)), Resource(n_pits, "pits"; history = false)
	furnace = Furnace(nothing, [])
	@simulation begin
		@schedule at 0 burner(furnace, limit)
		isnothing(watch) || @schedule at 0 watch(furnace)
		for (i, time) in enumerate(batch.arrivals)
			@schedule at time real_ingot(i, batch, pits, furnace, log)
		end
		start_simulation(until = 10_000)
	end
	return log
end

# ╔═╡ bc802a95-1ae5-4ca7-87b1-db75fba4d861
const LOOK_EVERY = 0.5;          # hours

# ╔═╡ c826d325-b97a-448d-b982-05d5931ef5ce
# Looks at the furnace again and again, and writes down its temperature and those of the ingots
@process watcher(furnace, batch, temps, first, seen) begin
	while true
		for (temp, speed) in furnace.inside
			i = findfirst(==(speed), batch.speed)               # no two ingots have the same speed
			isempty(seen[i]) && (first[i] = length(temps))
			push!(seen[i], temp[])
		end
		push!(temps, furnace.temp[])
		work(LOOK_EVERY)
	end
end

# ╔═╡ fdfb14c5-1586-4987-ae25-3a42d085fabf
"Run a batch in a furnace that the ingots cool down, and write down what happens."
function record(batch, n_pits, limit)
	n = length(batch.cold)
	temps, first, seen = Float64[], zeros(Int, n), [Float64[] for i in 1:n]
	log = real_furnace(batch, n_pits, limit; watch = furnace -> watcher(furnace, batch, temps, first, seen))
	starts = batch.arrivals .+ log.waits
	return (; pits = n_pits, step = LOOK_EVERY, starts, done = starts .+ log.heats, furnace = temps, first, seen)
end

# ╔═╡ e880bed6-0625-4a0e-835f-217706fc51da
"The same for the simple model. Its furnace never changes, so there is a formula for the ingots, like the one for coffee."
function record_simple(batch, n_pits)
	log = simple_furnace(batch, n_pits)
	starts = batch.arrivals .+ log.waits
	done = starts .+ log.heats
	first = ceil.(Int, starts ./ LOOK_EVERY)
	seen = map(eachindex(starts)) do i
		[1500 - (1500 - batch.cold[i]) * exp(-batch.speed[i] * (k * LOOK_EVERY - starts[i])) for k in first[i]:floor(Int, done[i] / LOOK_EVERY)]
	end
	return (; pits = n_pits, step = LOOK_EVERY, starts, done, furnace = fill(1500.0, floor(Int, maximum(done) / LOOK_EVERY) + 1), first, seen)
end

# ╔═╡ ed65c984-a2ee-4428-9381-f2412b385a91
playback(batch(43), ["Today: 7 pits, burner 2000" => record(batch(43), 7, 2000), "Simple model, 7 pits" => record_simple(batch(43), 7), "8 pits, burner 2000" => record(batch(43), 8, 2000), "7 pits, burner 2200" => record(batch(43), 7, 2200)])

# ╔═╡ 28d3a508-8f7a-44db-af4e-bc1371dd0648
"The mean wait, time to heat and stay in each of many runs, for a function that makes the log of a batch."
function results(log_of; runs = 100)
	logs = [log_of(batch(run)) for run in 1:runs]
	wait, heat = [average(log.waits) for log in logs], [average(log.heats) for log in logs]
	return (; wait, heat, stay = wait .+ heat)
end

# ╔═╡ a718d173-b1b7-405f-8bd9-ff82f77e7d19
simple = results(batch -> simple_furnace(batch, 7));

# ╔═╡ 2a91a91c-fd0d-445d-bfef-696263596218
today = results(batch -> real_furnace(batch, 7, 2000));

# ╔═╡ 1e111711-c619-4928-bf18-00c41a75f841
"A row of a table of furnaces."
furnace_row(name, r) = "| $name | $(rounded(average(r.wait))) | $(rounded(average(r.heat))) | $(rounded(average(r.stay))) |\n"

# ╔═╡ 64577765-3e31-4f98-9483-00e5aa4a0d33
const FURNACE_HEAD = "| | Wait, in hours | Time to heat | Stay |\n|:--|--:|--:|--:|\n";

# ╔═╡ cb06ea81-52de-436d-89b2-2771901fa593
"The difference between two stays, with its interval."
function stay_difference(name, new, old)
	d = new.stay .- old.stay
	"Stay, *$name*: **$(rounded(average(d)))** hours, interval $(rounded(average(d) - margin(d))) to $(rounded(average(d) + margin(d)))."
end

# ╔═╡ cd342c48-076a-4f64-a8aa-0d18195260f7
"Compare 7 and 8 pits in the furnace with a constant temperature."
function show_simple_furnace()
	eight = results(batch -> simple_furnace(batch, 8))
	Markdown.parse(FURNACE_HEAD * furnace_row("7 pits", simple) * furnace_row("8 pits", eight) * "\n" * stay_difference("8 pits − 7 pits", eight, simple))
end

# ╔═╡ 513bba3d-5ee0-44a3-9eab-ce00adce9747
show_simple_furnace()

# ╔═╡ b2f02c9e-97f4-4e44-bc3b-a7b5896f4fe8
"Compare a furnace that the ingots cool down with today's."
function show_real_furnace(n_pits, limit)
	yours = results(batch -> real_furnace(batch, n_pits, limit))
	Markdown.parse(FURNACE_HEAD * furnace_row("Simple model, 7 pits", simple) * furnace_row("Today: 7 pits, burner 2000", today) *
		furnace_row("Yours: $n_pits pits, burner $limit", yours) * "\n" * stay_difference("yours − today", yours, today))
end

# ╔═╡ 39d3a7e4-6588-41c2-8d5b-824a107eb260
show_real_furnace(pits_built, burner_limit)

# ╔═╡ 7bf83a61-2d1a-4cd1-a5d3-2244f781c173
@process picky_coffee(done, ready) begin
	temp = Variable(90; continuous = true, history = false)
	@work_continuously until done(temp[]) begin
		temp.dt = cooling(temp[])
	end
	ready[1] = current_time()
end

# ╔═╡ de0c548b-f493-4d94-a050-15ce458adc0c
"Compare two conditions for the same coffee."
function show_equal()
	function run_coffee(done)
		ready = [NaN]
		@simulation begin
			@schedule at 0 picky_coffee(done, ready)
			start_simulation(until = 100)
		end
		isnan(ready[1]) ? "not ready after 100 minutes" : "ready after $(rounded(ready[1], 2)) minutes"
	end
	Markdown.parse("| Condition | Result |\n|:--|:--|\n| `temp[] <= 40` | $(run_coffee(<=(40))) |\n| `temp[] == 40` | $(run_coffee(==(40))) |")
end

# ╔═╡ 9dd0343a-c408-46db-81fa-53602bbdd45b
show_equal()

# ╔═╡ Cell order:
# ╟─bbb11a0d-263b-4b12-9068-97f2ea7dd03c
# ╟─1a7b8be8-2b38-41f2-a9ee-15829e7a43b5
# ╟─4870e5ba-3143-4ddf-9ba4-91af221a17f4
# ╠═ec0a8747-fd0e-4590-8a36-02ab61582bc9
# ╟─44df3996-69b6-4de4-aa60-935857a44b58
# ╟─d6912a2b-1f9b-4d30-8cbd-08ebc0fe4a41
# ╟─49244e00-40fa-476e-b473-b0c66e399f7a
# ╠═1bad425a-75bb-4670-81aa-48318f9e26bd
# ╟─982ee96c-cfe3-4ab9-8de9-4ce62f10a9b7
# ╟─70bf83b5-e7b4-46d1-8c2b-ef5c42a23b41
# ╟─5bedef24-67c2-4376-9e26-576e124409db
# ╟─f185b84e-724c-433c-b08e-2ed48c456e8e
# ╟─653b7854-fd31-4b11-a50a-803fc7eb6659
# ╠═c00d8b39-25be-4e4b-baf5-161d961e8b16
# ╟─13554145-f81b-4eed-a689-b00e8ce6cf3b
# ╟─fed61ea0-1ca6-48ef-818b-c18e4b44f190
# ╟─0ecdcfb5-37f7-4548-a580-38853940009e
# ╟─950e926d-7dc2-4417-88a7-2ae4173726d3
# ╟─6068ed20-0e20-4d39-97de-64e9088a9266
# ╠═8971c948-de50-4cfc-86cc-983add623aa7
# ╟─84862f13-28e3-4a6b-92a9-926806e3c624
# ╟─18bc6ada-ec9e-4e5d-ace3-2917eff9ad85
# ╟─8ea094e5-7fb9-4ce5-bd50-448e2ef7104b
# ╟─45de26a8-3f3b-486d-b48f-66852da259eb
# ╟─39368f98-fa7f-4ec7-9823-21ac3638a674
# ╟─273454dd-6b3a-4fcc-9127-a1282705b30c
# ╠═dea7b7e0-0b49-4340-8168-667057a695f7
# ╟─7f869f60-3797-48fa-991e-fe777b4a0fb4
# ╠═96addd02-c177-438a-913d-e005ca495048
# ╟─7c2f2ed0-0e3e-45b9-ab72-6f3ea95562d0
# ╟─fa8f5dc7-b66f-496d-b86f-7043cbcf81ca
# ╟─90f06339-73f1-4414-a234-531d087738cd
# ╟─513bba3d-5ee0-44a3-9eab-ce00adce9747
# ╟─2c5b533c-ea0d-4e4a-a36d-0d2b67297a90
# ╠═0619db27-7dee-4ad5-ae22-3aa4d86d4911
# ╠═9bacd250-04eb-4328-8c5c-5db2bf126310
# ╠═d32f0192-355c-412b-a1c9-4d57a4f25594
# ╟─8e6f1973-e340-4e67-a4da-ba4149e3f814
# ╟─e82831be-7a0f-4ad8-bab3-a1e568d79899
# ╟─39d3a7e4-6588-41c2-8d5b-824a107eb260
# ╟─87611548-a819-4f6e-b890-eb7cf07a4301
# ╟─ed65c984-a2ee-4428-9381-f2412b385a91
# ╟─544b5476-db3d-44a0-b409-72e83174a84b
# ╟─9dd0343a-c408-46db-81fa-53602bbdd45b
# ╟─22d8dfb4-8289-42f9-afc1-ec03de5d9f60
# ╟─443642ed-3442-4e8a-a5df-e8646dbe5be9
# ╟─e794a735-f427-434a-94df-61dbcd0f05fa
# ╟─d9bd3beb-55bd-4df9-8739-4e23a67dc57d
# ╟─5b1d5a96-0e53-49de-95e6-6813f2330dfb
# ╟─d86c53cd-3227-4af2-872a-5f5593ad60ea
# ╟─828bfc81-2b64-44b8-a67c-be614158b0e0
# ╟─066f92bc-e86f-4c1b-87a8-c5200620eed1
# ╟─5097beca-b64e-4413-8c50-5289047e62a4
# ╟─619406a9-3848-4bcf-a4e1-d649113435b3
# ╟─a5d22a08-5e2b-4f67-b271-36aa1ea5956f
# ╟─1ac98992-7869-413f-a09c-61ba5790c6a5
# ╟─0434d662-237d-455d-af46-a2e9253485fb
# ╟─d6c6616a-39c1-4cab-9de9-9715eef5b78f
# ╟─6fcc3fee-78ba-4c27-a2c3-f778686675f9
# ╟─7ae61733-11c7-45da-b632-8af3a2ec3df9
# ╟─41293c6f-14d1-466f-b15a-1371e312fb1b
# ╟─809c36a5-a53a-4fdc-902f-b0a2d3f939c0
# ╟─bc802a95-1ae5-4ca7-87b1-db75fba4d861
# ╟─c826d325-b97a-448d-b982-05d5931ef5ce
# ╟─fdfb14c5-1586-4987-ae25-3a42d085fabf
# ╟─e880bed6-0625-4a0e-835f-217706fc51da
# ╟─28d3a508-8f7a-44db-af4e-bc1371dd0648
# ╟─a718d173-b1b7-405f-8bd9-ff82f77e7d19
# ╟─2a91a91c-fd0d-445d-bfef-696263596218
# ╟─1e111711-c619-4928-bf18-00c41a75f841
# ╟─64577765-3e31-4f98-9483-00e5aa4a0d33
# ╟─cb06ea81-52de-436d-89b2-2771901fa593
# ╟─cd342c48-076a-4f64-a8aa-0d18195260f7
# ╟─b2f02c9e-97f4-4e44-bc3b-a7b5896f4fe8
# ╟─7bf83a61-2d1a-4cd1-a5d3-2244f781c173
# ╟─de0c548b-f493-4d94-a050-15ce458adc0c
