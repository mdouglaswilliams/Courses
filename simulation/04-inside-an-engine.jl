### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Inside an engine"
#> description = "Lesson 4 of Simulation with EventLoom: build a small simulation engine, and run the bank of lesson 3 on it"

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

# ╔═╡ e027f842-6415-4021-888c-70beb7da3246
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	# Only its name, as this lesson defines a `work` of its own
	import EventLoom
	using PlutoUI: Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "04-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 9813d12b-61cb-490c-af52-3e0118d1655e
md"""
# Inside an engine

*Simulation with EventLoom, lesson 4 of 12. About an hour.*

In lesson 3, a customer spent six minutes with a teller by calling `work(6)`. The call came back at once, and yet the clock had moved, and other customers had come and gone in the meantime. **How can a piece of code stop in the middle, let time pass, and then go on?**

You will find out by building an engine that does it. It takes about 40 lines. At the end, the bank of lesson 3 runs on it, with the same numbers.

By the end you will be able to:

- say in which order events happen, even when two have the same time;
- write the main loop of a simulation engine;
- explain what `work` and `@schedule` do.

**Before you start:** do lesson 3. You need its bank, and `@process`, `work` and `@schedule`.
"""

# ╔═╡ 008f2fb2-0b73-4d1f-9708-213589de0ba9
TableOfContents(title = "Lesson 4")

# ╔═╡ 6aac0310-f747-4644-99e8-2195920ea88c
md"""
## 1. A list of what comes next

An engine has two things: a **clock**, and a **list of future events**. An event is a time, and something to do at that time. The engine repeats three steps until the list is empty:

1. Take the first event off the list.
2. Move the clock to its time.
3. Do it.

Doing one event can put others on the list. The list is always in order of time. **When two events have the same time, the one that was put on the list first goes first.**

Here are three visitors to a museum, in EventLoom:

```julia
@process visitor(name, minutes) begin
	println(name, " arrives")
	work(minutes)
	println(name, " leaves")
end

@schedule at 0 visitor("Ann", 6)
@schedule at 1 visitor("Bob", 2)
@schedule at 3 visitor("Cy", 3)
start_simulation()
```

The three `@schedule` lines put three events on the list, before anything happens. After that, each `work` adds one:

| Clock | What happens | The list afterwards |
|:--|:--|:--|
| | *before the start* | 0 Ann arrives, 1 Bob arrives, 3 Cy arrives |
| 0 | Ann arrives | 1 Bob arrives, 3 Cy arrives, 6 Ann leaves |
| 1 | Bob arrives | ? |

### Exercise 1: be the engine

Go on with the table on paper. In which order do the six events happen?
"""

# ╔═╡ bda47893-ea88-4b3a-8781-32211b59f846
my_order = ["Ann arrives", "Bob arrives", missing, missing, missing, missing]

# ╔═╡ 4af87c0a-6cf2-4830-ba33-5adebb190d3f
check_order(my_order)

# ╔═╡ f022e02e-7a0f-440e-92fc-36380b6cfdd9
solution(md"""
| Clock | What happens | The list afterwards |
|:--|:--|:--|
| 1 | Bob arrives | 3 Cy arrives, 3 Bob leaves, 6 Ann leaves |
| 3 | Cy arrives | 3 Bob leaves, 6 Ann leaves, 6 Cy leaves |
| 3 | Bob leaves | 6 Ann leaves, 6 Cy leaves |
| 6 | Ann leaves | 6 Cy leaves |
| 6 | Cy leaves | |

Cy's arrival was on the list from the beginning. Bob's leaving was added at minute 1, so it comes second.

```julia
my_order = ["Ann arrives", "Bob arrives", "Cy arrives", "Bob leaves", "Ann leaves", "Cy leaves"]
```
""")

# ╔═╡ 838b9473-7a67-4cf8-b62d-bc45f99dd164
md"""
So for a moment there are three people in the museum, although Bob leaves at the very minute when Cy comes in. If only two fit, the order would matter. Lesson 5 is about the bugs that come from this.

## 2. The list and the loop

Now in Julia. An event has a time and an **action**, which is a function to call at that time:
"""

# ╔═╡ 26e7dac3-133c-4e45-b361-3c69cf962a64
struct Event
	time::Float64
	action::Function
end

# ╔═╡ f5b2b699-f373-404f-b009-4b6f2536e477
@kwdef mutable struct Engine
	clock::Float64 = 0.0
	events::Vector{Event} = []
	main::Task = current_task()      # part 3 explains this one
end

# ╔═╡ 0e815986-06de-4f69-becc-8de222638036
"Put an action on the list, after everything that is due earlier or at the same time."
function schedule!(engine, time, action)
	place = count(event -> event.time <= time, engine.events) + 1
	insert!(engine.events, place, Event(time, action))
end

# ╔═╡ ab602deb-5831-46a2-9a61-f4077e8e46dd
md"""
*New Julia:*

- `struct` defines a type with named fields, and `event.time` reads one of them. You can't change the fields later, unless it is a `mutable struct`.
- `@kwdef` gives the fields values to start with, so that `Engine()` makes a new engine with its clock at 0.
- `event -> event.time <= time` is a function without a name. It takes an event, and says whether it is due by `time`. A function without arguments looks like `() -> println("hello")`.
- `insert!(list, place, x)` puts `x` into a list, and moves the rest along.

Whatever order you schedule events in, the list is in order of time:
"""

# ╔═╡ 06fb1d59-55ab-431e-9dd5-acc0474a5a2d
let
	engine = Engine()
	schedule!(engine, 5, () -> println("Ann leaves"))
	schedule!(engine, 2, () -> println("Bob arrives"))
	schedule!(engine, 9, () -> println("the museum closes"))
	[event.time for event in engine.events]
end

# ╔═╡ c76a24d9-b860-4967-9ae6-f9049d59d9a7
md"""
Nothing was printed. The functions are on the list, but nobody has called them yet. That is the job of the main loop.

### Exercise 2: write the main loop

Turn the three steps into code. You need `isempty(list)`, and `popfirst!(list)`, which takes the first item off a list and returns it. To call the function in a field, write `event.action()`.
"""

# ╔═╡ 48511941-bde0-4071-b80c-ab4d7ca7de57
function my_run!(engine)
	# As long as there are events on the list:
	#   1. take the first one off
	#   2. move the clock to its time
	#   3. do its action
end

# ╔═╡ 03325294-2440-4ea1-8e27-f86249d417b5
check_run(my_run!)

# ╔═╡ fa3f6ca4-142b-433e-a9d0-1dc02a20a590
solution(md"""
```julia
function my_run!(engine)
	while !isempty(engine.events)
		event = popfirst!(engine.events)
		engine.clock = event.time
		event.action()
	end
end
```

The clock has to move *before* the action, as the action may look at it.
""")

# ╔═╡ b69b396b-63b2-4dc9-8c0c-1abf20020982
md"""
That is the heart of every simulation engine that works with events. The clock doesn't tick. It **jumps** to the next event, whether that is a second away or a year.

From here on, the lesson uses its own copy of your loop, `run!`. An action can schedule more events, and so Ann's arrival can put her leaving on the list:
"""

# ╔═╡ 8147e98e-b40d-40d0-b7b0-51548da1ac37
md"""
That is a complete simulation, and it agrees with exercise 1. But look at what happened to the visitor. In lesson 3, a visit was **one** piece of code, which you could read from top to bottom. Here it is cut in two, `arrive` and `leave`, and each `work` in a longer visit would cut it once more.

To write it in one piece, we need code that can stop in the middle.

## 3. Code that can stop

An ordinary function runs until it is done. Then whoever called it goes on. A **task** is different: it can stop part of the way through, let another one run, and go on later **from where it stopped**, with all of its variables as they were. (Other languages have something similar, called coroutines, generators or fibers.)

- `Task() do ... end` makes a task from the code up to `end`. It doesn't run yet.
- `yieldto(task)` stops the code that calls it, and switches to `task`.
- `current_task()` is the task that is running now.
"""

# ╔═╡ f9d911d1-4be0-42fe-95ee-e7202eef3a1f
let
	main = current_task()
	ann = Task() do
		println("    Ann looks at a picture")
		yieldto(main)
		println("    Ann looks at a statue")
		yieldto(main)
	end
	println("main switches to Ann")
	yieldto(ann)
	println("main is back, and switches to Ann again")
	yieldto(ann)
	println("main is back")
end

# ╔═╡ dc48b7c7-1ff0-4d07-990f-c17b17fd89c9
md"""
The second `yieldto(ann)` didn't start Ann's code again. It went on after the first picture.

Only one task runs at a time, and it runs until it switches by itself. Nothing here happens in parallel.

### Exercise 3: who is next?

Follow this code with your finger. Which letters does it print, and in which order?

```julia
main = current_task()

ann = Task() do
	print("A")
	yieldto(main)
	print("B")
	yieldto(main)
end

bob = Task() do
	print("C")
	yieldto(ann)
	print("D")
	yieldto(main)
end

print("E")
yieldto(ann)
print("F")
yieldto(bob)
print("G")
yieldto(bob)
```
"""

# ╔═╡ 23d8478d-4079-47ca-afd3-f202c1de473d
my_letters = "E??????"

# ╔═╡ f7869948-e69a-451e-be2a-d3a39acc54cd
check_letters(my_letters)

# ╔═╡ 7f1aff93-2f35-4bb1-956d-df4a0f10350a
solution(md"""
1. The main code prints **E**, and switches to Ann.
2. Ann prints **A**, and switches back.
3. The main code prints **F**, and switches to Bob.
4. Bob prints **C**, and switches to Ann.
5. Ann goes on after her first `yieldto`. She prints **B**, and switches to the main code. She doesn't have to go back to Bob, although he was the one who switched to her.
6. The main code prints **G**, and switches to Bob.
7. Bob goes on, and prints **D**.

```julia
my_letters = "EAFCBGD"
```
""")

# ╔═╡ 74b64558-8607-4bd1-af3c-35472471888b
md"""
## 4. What `work` does

Now put the two halves together. The main loop runs in one task, and each visitor has a task of their own. When a visitor calls `work(engine, 6)`, two things happen:

1. An event goes on the list, 6 minutes from now. Its action is to **switch back to this visitor**.
2. The visitor switches to the main loop, which takes the next event.

The visitor's code is now stopped inside `work`. When the clock gets there, the main loop does the action, the visitor goes on, and `work` returns. To the visitor, it looks like a call that took 6 minutes.

### Exercise 4: write `work`

`engine.main` is the task that runs the main loop.
"""

# ╔═╡ e25650be-a947-44e4-959f-b2af44493b4c
function my_work(engine, minutes)
	me = current_task()
	# 1. schedule an action that switches back to me
	# 2. switch to the main loop
end

# ╔═╡ 6027fcb1-6867-45ab-a748-86b148c8eefe
check_work(my_work)

# ╔═╡ ed56f168-b8f7-4a9e-81fd-18d3c4e04e04
solution(md"""
```julia
function my_work(engine, minutes)
	me = current_task()
	schedule!(engine, engine.clock + minutes, () -> yieldto(me))
	yieldto(engine.main)
end
```
""")

# ╔═╡ 6d75eab4-c9d7-4819-858c-38235adaf2d4
md"""
So nobody waits. While Ann "works", her code is a stopped task and one line on a list. That is why a simulated year can take less than a second. A real wait, such as Julia's `sleep(6)`, would hold up the whole program for six seconds, and the simulated clock wouldn't move at all.

One piece is missing: something that makes a task from the life of a visitor. This function returns an action that starts it:
"""

# ╔═╡ b9313821-aabc-456c-b23e-e78b33a17d7e
function process(engine, life)
	task = Task() do
		try
			life()
		catch error
			println("A process failed: ", sprint(showerror, error))
		finally
			yieldto(engine.main)
		end
	end
	return () -> yieldto(task)
end

# ╔═╡ 9bee9080-95fe-4c30-8a5c-195e0601dd62
md"""
The `finally` matters. When a task ends, Julia doesn't know that it should go back to the main loop, and the simulation would hang. So the last thing that every process does, even one that fails, is to switch to the main loop.

Here are the three visitors again, with a visit in one piece. The lesson's own copy of your function is called `work`:
"""

# ╔═╡ c255ea58-962b-4952-a091-26d448de9c56
md"""
Compare it with the EventLoom code in part 1. `@process` makes the task, and `@schedule at` puts it on the list. **Try it:** let the visitors have lunch, with a second `work` and another `println` in `visit`. In part 2, that would have taken another function.

## 5. The bank

A bank needs one more thing: customers who wait for a teller. They don't know for how long, so they can't use `work`. Instead, a customer who finds no teller free joins a queue, and stops **without putting an event on the list**. Somebody else has to wake them.
"""

# ╔═╡ 5f71a86a-8fe4-44c2-83e7-c349f8b587ad
mutable struct Tellers
	free::Int
	waiting::Vector{Task}
end

# ╔═╡ 3e227fa2-3ae8-4026-b176-5954e616637d
function take_teller!(engine, tellers)
	if tellers.free > 0
		tellers.free -= 1
	else
		push!(tellers.waiting, current_task())
		yieldto(engine.main)      # goes on when a customer hands over their teller
	end
end

# ╔═╡ 507ddb0b-c587-442f-b820-7ada36d35bf1
md"""
### Exercise 5: give the teller back

A customer who is done calls this function. As it is, the teller becomes free, but the customers in the queue sleep for ever. Change it:

- If nobody is waiting, one more teller is free. That part is right already.
- If somebody is waiting, take the first one out of the queue, and schedule an action **now** that switches to them. The teller goes straight to that customer, so the number of free tellers stays the same.
"""

# ╔═╡ 20ced562-e06f-4382-84a4-cdc5b290daae
function my_give_back!(engine, tellers)
	tellers.free += 1
end

# ╔═╡ d42feb3d-a183-45ad-84b1-59b367f20d83
check_give_back(my_give_back!)

# ╔═╡ 6f6e54ce-500b-4271-880a-c1f98cc7e968
solution(md"""
```julia
function my_give_back!(engine, tellers)
	if isempty(tellers.waiting)
		tellers.free += 1
	else
		next = popfirst!(tellers.waiting)
		schedule!(engine, engine.clock, () -> yieldto(next))
	end
end
```
""")

# ╔═╡ 9568df0b-6cdd-4097-951f-015b3d710c6c
md"""
Together, `take_teller!` and `give_back!` are what `@with_resource` does in EventLoom. Now the bank is short:
"""

# ╔═╡ e678b7c3-2a9c-427a-8fe7-d3bdadd34039
md"""
These are the seven customers of lesson 3. When does each one start, with this engine and with EventLoom?
"""

# ╔═╡ ca8230ff-6a00-4a4b-93b4-89c4603c3dd9
begin
	arrivals = [0, 1, 3, 4, 6, 7, 9]
	services = [6, 4, 5, 8, 3, 1, 2]
end;

# ╔═╡ 54d77651-2e6f-4305-9f24-075faab9a547
md"""
### Watch it run

Move the slider to go from event to event:
"""

# ╔═╡ 60d191af-ef34-46e9-90a0-0f35f8610a76
md"Events done: $(@bind step Slider(0:19; default = 5, show_value = true))"

# ╔═╡ cb884086-d801-4fb2-bbfb-7d78469cd948
md"""
**Look for two things:**

- Somebody in the queue has **no event** on the list. They only get one when another customer is done.
- Lesson 2 counted 14 events for this bank, an arrival and an end for each customer. Here there are 19. Where do the other five come from?
"""

# ╔═╡ c67e12a0-7fa7-481d-8a70-32057c20cc16
solution(md"Five customers have to wait, and each of them is woken by an event of its own. It has the same time as the event before it, so the clock doesn't move."; summary = "Show the answer")

# ╔═╡ c73d15ca-292a-4510-bcb3-77908f9e2a76
md"""
## 6. From this engine to EventLoom

EventLoom works in the same way. This is what it adds:

| Your engine | EventLoom |
|:--|:--|
| You pass `engine` to every function. | `@simulation` makes an engine, and `work`, `current_time` and the others find it by themselves. |
| Adding an event goes through the whole list. | The list is a **heap**. With a million events on it, finding the place takes about 20 steps instead of a million. |
| A process that fails prints a line, and the rest goes on. | The run stops, and the error names the process and the time. |
| An event in the past moves the clock back. | It is an error. |
| A process can work, and wait for a teller. | It can also be interrupted, have a priority, give up, or wait for a message. |

## 7. Three common mistakes

**Calling the action instead of scheduling it.** `schedule!(engine, 5, println("Ann leaves"))` prints at once. Julia works out the arguments first, and what is left to schedule is `nothing`, which gives an error. You need `() -> println("Ann leaves")`, a function that can be called later.

**Waiting in a loop.** This looks reasonable:

```julia
while tellers.free == 0      # don't do this
end
```

But only one task runs at a time. As long as this loop runs, no other customer can finish and give back a teller, and the clock can't move. The notebook hangs, and you have to end it with Ctrl+C in the terminal. In a simulation, waiting always means **switching to the main loop**.

**Scheduling into the past.** Your engine has no objection:
"""

# ╔═╡ ddb641c3-5632-4ebd-b490-42f98be9929b
md"""
Usually the cause is a forgotten `engine.clock +`. In EventLoom, `@schedule in 2` counts from now, and `@schedule at 2` is a time on the clock.

## Summary

- An engine is a **clock**, a **list of future events** in order of time, and a **main loop** that takes the first one, moves the clock and does it.
- Events with the same time happen in the order in which they were scheduled.
- A process is a **task**: code that can stop in the middle, and go on later.
- `work` schedules an event that switches back to the process, and then switches to the main loop.
- A process that waits for a resource has no event. The one who gives the resource back wakes it.

## If you want more

1. Give `run!` an end: copy it to a new cell with another name, and let `run_until!(engine, time)` stop before the first event that is later than `time`. What should the clock say then?
2. Let `schedule!` refuse an event in the past, with `error("...")`. What happens if a process makes that mistake, and what if an ordinary action does?
3. Change `give_back!` so that the customer with the shortest visit goes first. What do you have to keep in the queue, besides the task?
4. How slow is a list that isn't a heap? Schedule 1,000, 10,000 and 100,000 events at `rand()`, with `@elapsed` in front of the loop. By how much does the time grow when there are ten times as many?

**Next:** in lesson 5 you write a bank with events only, as in part 2, and find the bug that appears when two things happen at the same time.
"""

# ╔═╡ 78087704-0804-45bb-8064-d52132701566
"Run the engine until there are no more events."
function run!(engine)
	engine.main = current_task()      # where the processes switch back to
	while !isempty(engine.events)
		event = popfirst!(engine.events)
		engine.clock = event.time
		event.action()
	end
end

# ╔═╡ 99597374-0500-48f3-8b03-6fcfe1e8c645
let
	engine = Engine()
	function arrive(name, minutes)
		println(engine.clock, ": ", name, " arrives")
		schedule!(engine, engine.clock + minutes, () -> leave(name))
	end
	leave(name) = println(engine.clock, ": ", name, " leaves")

	schedule!(engine, 0, () -> arrive("Ann", 6))
	schedule!(engine, 1, () -> arrive("Bob", 2))
	schedule!(engine, 3, () -> arrive("Cy", 3))
	run!(engine)
end

# ╔═╡ f9839843-7215-46f9-8dd5-e8e87dd0211d
let
	engine = Engine()
	schedule!(engine, 5, () -> begin
		println("The clock says ", engine.clock)
		schedule!(engine, 2, () -> println("The clock says ", engine.clock))
	end)
	run!(engine)
end

# ╔═╡ 1018473a-5e73-4fb4-8ef9-189f49483117
"Let time pass for the process that calls it."
function work(engine, minutes)
	me = current_task()
	schedule!(engine, engine.clock + minutes, () -> yieldto(me))
	yieldto(engine.main)
end

# ╔═╡ b8bbc401-9f79-4921-ae7c-e5f0c0b27d97
let
	engine = Engine()
	function visit(name, minutes)
		println(engine.clock, ": ", name, " arrives")
		work(engine, minutes)
		println(engine.clock, ": ", name, " leaves")
	end
	schedule!(engine, 0, process(engine, () -> visit("Ann", 6)))
	schedule!(engine, 1, process(engine, () -> visit("Bob", 2)))
	schedule!(engine, 3, process(engine, () -> visit("Cy", 3)))
	run!(engine)
end

# ╔═╡ 2dd19e08-012d-4509-987c-2ce2986f6f46
"Hand a teller to the next customer, or leave them free."
function give_back!(engine, tellers)
	if isempty(tellers.waiting)
		tellers.free += 1
	else
		next = popfirst!(tellers.waiting)
		schedule!(engine, engine.clock, () -> yieldto(next))
	end
end

# ╔═╡ c4dfb45f-add8-457c-b065-b372d1c0b2cd
function customer(engine, i, minutes, tellers, starts)
	take_teller!(engine, tellers)
	starts[i] = engine.clock
	work(engine, minutes)
	give_back!(engine, tellers)
end

# ╔═╡ 40f6b232-e7b0-4571-9fb8-cc208813b3ab
function run_bank(arrivals, services; tellers = 2)
	engine = Engine()
	desk = Tellers(tellers, [])
	starts = zeros(length(arrivals))
	for i in eachindex(arrivals)
		life() = customer(engine, i, services[i], desk, starts)
		schedule!(engine, arrivals[i], process(engine, life))
	end
	run!(engine)
	return starts
end

# ╔═╡ f153cd8a-629a-46f5-9872-bc6328a4005a
EventLoom.@process eventloom_customer(i, minutes, tellers, starts) begin
	EventLoom.@with_resource tellers begin
		starts[i] = EventLoom.current_time()
		EventLoom.work(minutes)
	end
end

# ╔═╡ 3c7e3511-083d-49e0-b810-135d46efe432
"The bank of lesson 3, in EventLoom."
function eventloom_bank(arrivals, services; tellers = 2)
	desk = EventLoom.Resource(tellers, "tellers")
	starts = zeros(length(arrivals))
	EventLoom.@simulation begin
		for i in eachindex(arrivals)
			EventLoom.@schedule at arrivals[i] eventloom_customer(i, services[i], desk, starts)
		end
		EventLoom.start_simulation()
	end
	return starts
end

# ╔═╡ e503c3c0-d1b9-48e6-8123-6b01c7317422
"Put the starts of both engines side by side, with the mean wait."
function compare(mine, eventloom, arrivals)
	text(x) = string(isinteger(x) ? Int(x) : round(x; digits = 2))
	mean_wait(starts) = sum(starts .- arrivals) / length(arrivals)
	rows = ["| C$i | $(text(mine[i])) | $(text(eventloom[i])) |\n" for i in eachindex(arrivals)]
	Markdown.parse("| Starts | This engine | EventLoom |\n|:--|--:|--:|\n" * join(rows) *
		"| **Mean wait** | $(text(mean_wait(mine))) | $(text(mean_wait(eventloom))) |\n")
end

# ╔═╡ cd1b97d7-12e6-4b53-ad2b-14fe04bb4d16
compare(run_bank(arrivals, services), eventloom_bank(arrivals, services), arrivals)

# ╔═╡ e8e5f1e1-246d-48e3-a701-274d77139e87
"Run the bank, and write down after each event what happened and how things are."
function watch_bank(arrivals, services; tellers = 2)
	engine = Engine()
	desk = Tellers(tellers, [])
	starts = zeros(length(arrivals))
	# What each action on the list will do, and to whom. The engine itself doesn't know.
	names = IdDict{Any,Tuple{Int,String}}()
	for i in eachindex(arrivals)
		action = process(engine, () -> customer(engine, i, services[i], desk, starts))
		names[action] = (i, "arrives")
		schedule!(engine, arrivals[i], action)
	end
	queue = Int[]
	look(happened) = (; clock = engine.clock, happened, free = desk.free, queue = copy(queue),
	                    events = [(event.time, names[event.action]) for event in engine.events])
	steps = Any[look(nothing)]      # Any, as `happened` changes its type
	engine.main = current_task()
	while !isempty(engine.events)
		event = popfirst!(engine.events)
		who, what = pop!(names, event.action)
		engine.clock = event.time
		event.action()
		new = findfirst(other -> !haskey(names, other.action), engine.events)
		if what == "is done"
			isnothing(new) || (names[engine.events[new].action] = (popfirst!(queue), "goes to a teller"))
		elseif isnothing(new)
			push!(queue, who)
		else
			names[engine.events[new].action] = (who, "is done")
		end
		push!(steps, look((who, what)))
	end
	return steps
end

# ╔═╡ c9dd83d2-5fd0-49b4-b3bd-eb402e5b490a
bank_steps = watch_bank(arrivals, services);

# ╔═╡ 65a03f69-01ae-4a47-aa6d-f19f11c4f5f0
"Show the bank after a number of events."
function show_step(steps, n)
	now = steps[n + 1]
	time(t) = isinteger(t) ? Int(t) : t
	name((who, what)) = "C$who $what"
	list(items) = isempty(items) ? "nobody" : join(items, ", ")
	Markdown.parse((isnothing(now.happened) ? "**Before the start**\n\n" :
		"**Minute $(time(now.clock)): $(name(now.happened))**\n\n") *
		"| | |\n|:--|:--|\n| Free tellers | $(now.free) |\n| In the queue | $(list("C$i" for i in now.queue)) |\n" *
		"| Future events | $(isempty(now.events) ? "none, so the run ends" : join(("$(time(t)) $(name(what))" for (t, what) in now.events), ", ")) |\n")
end

# ╔═╡ 87e19a2b-ada5-47eb-9f18-deb006141570
show_step(bank_steps, step)

# ╔═╡ Cell order:
# ╟─9813d12b-61cb-490c-af52-3e0118d1655e
# ╟─008f2fb2-0b73-4d1f-9708-213589de0ba9
# ╟─6aac0310-f747-4644-99e8-2195920ea88c
# ╠═bda47893-ea88-4b3a-8781-32211b59f846
# ╟─4af87c0a-6cf2-4830-ba33-5adebb190d3f
# ╟─f022e02e-7a0f-440e-92fc-36380b6cfdd9
# ╟─838b9473-7a67-4cf8-b62d-bc45f99dd164
# ╠═26e7dac3-133c-4e45-b361-3c69cf962a64
# ╠═f5b2b699-f373-404f-b009-4b6f2536e477
# ╠═0e815986-06de-4f69-becc-8de222638036
# ╟─ab602deb-5831-46a2-9a61-f4077e8e46dd
# ╠═06fb1d59-55ab-431e-9dd5-acc0474a5a2d
# ╟─c76a24d9-b860-4967-9ae6-f9049d59d9a7
# ╠═48511941-bde0-4071-b80c-ab4d7ca7de57
# ╟─03325294-2440-4ea1-8e27-f86249d417b5
# ╟─fa3f6ca4-142b-433e-a9d0-1dc02a20a590
# ╟─b69b396b-63b2-4dc9-8c0c-1abf20020982
# ╠═99597374-0500-48f3-8b03-6fcfe1e8c645
# ╟─8147e98e-b40d-40d0-b7b0-51548da1ac37
# ╠═f9d911d1-4be0-42fe-95ee-e7202eef3a1f
# ╟─dc48b7c7-1ff0-4d07-990f-c17b17fd89c9
# ╠═23d8478d-4079-47ca-afd3-f202c1de473d
# ╟─f7869948-e69a-451e-be2a-d3a39acc54cd
# ╟─7f1aff93-2f35-4bb1-956d-df4a0f10350a
# ╟─74b64558-8607-4bd1-af3c-35472471888b
# ╠═e25650be-a947-44e4-959f-b2af44493b4c
# ╟─6027fcb1-6867-45ab-a748-86b148c8eefe
# ╟─ed56f168-b8f7-4a9e-81fd-18d3c4e04e04
# ╟─6d75eab4-c9d7-4819-858c-38235adaf2d4
# ╠═b9313821-aabc-456c-b23e-e78b33a17d7e
# ╟─9bee9080-95fe-4c30-8a5c-195e0601dd62
# ╠═b8bbc401-9f79-4921-ae7c-e5f0c0b27d97
# ╟─c255ea58-962b-4952-a091-26d448de9c56
# ╠═5f71a86a-8fe4-44c2-83e7-c349f8b587ad
# ╠═3e227fa2-3ae8-4026-b176-5954e616637d
# ╟─507ddb0b-c587-442f-b820-7ada36d35bf1
# ╠═20ced562-e06f-4382-84a4-cdc5b290daae
# ╟─d42feb3d-a183-45ad-84b1-59b367f20d83
# ╟─6f6e54ce-500b-4271-880a-c1f98cc7e968
# ╟─9568df0b-6cdd-4097-951f-015b3d710c6c
# ╠═c4dfb45f-add8-457c-b065-b372d1c0b2cd
# ╠═40f6b232-e7b0-4571-9fb8-cc208813b3ab
# ╟─e678b7c3-2a9c-427a-8fe7-d3bdadd34039
# ╠═ca8230ff-6a00-4a4b-93b4-89c4603c3dd9
# ╟─cd1b97d7-12e6-4b53-ad2b-14fe04bb4d16
# ╟─54d77651-2e6f-4305-9f24-075faab9a547
# ╟─60d191af-ef34-46e9-90a0-0f35f8610a76
# ╟─87e19a2b-ada5-47eb-9f18-deb006141570
# ╟─cb884086-d801-4fb2-bbfb-7d78469cd948
# ╟─c67e12a0-7fa7-481d-8a70-32057c20cc16
# ╟─c73d15ca-292a-4510-bcb3-77908f9e2a76
# ╠═f9839843-7215-46f9-8dd5-e8e87dd0211d
# ╟─ddb641c3-5632-4ebd-b490-42f98be9929b
# ╟─e027f842-6415-4021-888c-70beb7da3246
# ╟─78087704-0804-45bb-8064-d52132701566
# ╟─1018473a-5e73-4fb4-8ef9-189f49483117
# ╟─2dd19e08-012d-4509-987c-2ce2986f6f46
# ╟─f153cd8a-629a-46f5-9872-bc6328a4005a
# ╟─3c7e3511-083d-49e0-b810-135d46efe432
# ╟─e503c3c0-d1b9-48e6-8123-6b01c7317422
# ╟─e8e5f1e1-246d-48e3-a701-274d77139e87
# ╟─c9dd83d2-5fd0-49b4-b3bd-eb402e5b490a
# ╟─65a03f69-01ae-4a47-aa6d-f19f11c4f5f0
