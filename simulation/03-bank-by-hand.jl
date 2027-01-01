### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "A bank by hand, then in code"
#> description = "Lesson 3 of Simulation with EventLoom: a queue with pencil and paper, then as a simulation"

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

# ╔═╡ 4df0db0f-d368-4a39-9a5e-601776350b44
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	# Not all of PlutoUI, as it has a Resource too
	import PlutoUI
	using PlutoUI: Select, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "03-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 29f19194-6438-409b-8198-ea631f01db20
md"""
# A bank by hand, then in code

*Simulation with EventLoom, lesson 3 of 12. About an hour.*

Seven people walk into a bank with two tellers. **How long do they wait, and would a third teller help?**

You will answer with pencil and paper first, and then with a simulation. Doing it by hand shows you what a simulation does. It also gives you numbers that you can trust, to check your code against.

By the end you will be able to:

- work out a small queue by hand;
- measure it: the mean wait, the average queue and the utilization;
- model it in EventLoom with a **process** and a **resource**.

**Before you start:** you need to be able to program in some language. Lesson 1 introduces Julia, but new Julia is explained here too.

**How the exercises work:** change the code of a cell, then press **Shift+Enter** to run it. Everything that depends on it runs again. The box below an exercise tells you how you are doing.
"""

# ╔═╡ ce3af70f-f9b7-437e-9c2b-11decb67ba75
TableOfContents(title = "Lesson 3")

# ╔═╡ dd19ed5b-f445-4cb9-aaab-e3acb0167081
md"""
## 1. A morning at the bank

The rules are simple:

- There are **two tellers** and **one queue**.
- Whoever has waited longest goes to the first teller who is free.
- If a teller is free when you arrive, you don't wait.

Here is when each customer arrives, in minutes after the bank opens, and how many minutes they need with a teller:

| Customer | Arrives | Needs |
|:--|--:|--:|
| C1 | 0 | 6 |
| C2 | 1 | 4 |
| C3 | 3 | 5 |
| C4 | 4 | 8 |
| C5 | 6 | 3 |
| C6 | 7 | 1 |
| C7 | 9 | 2 |

**Make a guess before you work anything out.** How many of the seven have to wait? A guess that turns out wrong is the best way to notice something new.
"""

# ╔═╡ c78ef714-5748-459c-bf2b-93b4b5abf9da
md"""
My guess: $(@bind guess Select([missing => "choose a number"; [n => string(n) for n in 0:7]]))
"""

# ╔═╡ 3fe525c1-1b3f-4917-b19e-6c5fceb52c9e
ismissing(guess) ? unanswered("Choose a number above. You will find out in part 2.") :
	Markdown.parse("You guessed **$guess**. You will find out in part 2.")

# ╔═╡ 900e3ede-6aeb-4758-b5c0-8bebe871ee2d
md"""
## 2. By hand

Follow the first four customers:

- **C1** arrives at 0. Both tellers are free, so C1 starts at once, and leaves at 0 + 6 = **6**.
- **C2** arrives at 1. The other teller is free. C2 leaves at 1 + 4 = **5**.
- **C3** arrives at 3. Both tellers are busy, until 6 and until 5. So C3 waits until **5**, and leaves at 5 + 5 = **10**.
- **C4** arrives at 4. The tellers are now busy until 6 and until 10. So C4 waits until **6**, and leaves at 6 + 8 = **14**.

All you ever need to know is **when each teller is next free**. The next customer takes the earlier of the two.
"""

# ╔═╡ 88f2708f-8547-4401-8e79-ee8c778f0fc0
begin
	arrivals = [0, 1, 3, 4, 6, 7, 9]
	services = [6, 4, 5, 8, 3, 1, 2]
end;

# ╔═╡ 9c5dd09e-a578-4cbb-b45c-0264c883433e
md"""
### Exercise 1: finish the timeline

The tellers are busy until 10 and until 14. When do C5, C6 and C7 start? Replace each `missing`. The chart below follows you.
"""

# ╔═╡ 12962f39-d8a0-4e1b-a214-6e366c9af3ea
my_starts = [0, 1, 5, 6, missing, missing, missing]

# ╔═╡ c5b7ad96-9a36-4998-9098-04686747da27
check_starts(my_starts)

# ╔═╡ f5fd0f61-e5a9-42f8-a1e0-5de147834ba9
solution(md"""
- **C5** takes the teller who is free at **10**, and leaves at 13.
- **C6** arrives before C5 has even started. The tellers are free at 13 and 14, so C6 starts at **13**, and leaves at 14.
- **C7** starts at **14**, when both tellers become free.

```julia
my_starts = [0, 1, 5, 6, 10, 13, 14]
```

So five of the seven wait. C6 needs only 1 minute with a teller, and waits 6 minutes for it.
""")

# ╔═╡ 1d981c5a-887b-4270-975a-273f4e964c0a
md"""
## 3. Three numbers that describe a bank

A timeline shows everything, but you can't compare two banks by looking at timelines of a thousand customers. These three numbers sum one up:

| | What it tells you | How to work it out |
|:--|:--|:--|
| **Mean wait** | how long a customer waits | all the waiting ÷ the number of **customers** |
| **Average queue** | how many people are in the queue | all the waiting ÷ the number of **minutes** |
| **Utilization** | how busy the tellers are | all the serving ÷ the minutes that the tellers have |

The first two start from the same number. If two people are in the queue for three minutes, that is six minutes of waiting, however you count it. But one is an average over customers, and the other is an average **over time**. Mixing them up is the most common mistake in this lesson.

The clock runs from 0 until the last customer leaves, at **16**.

### Exercise 2: measure the bank

You can type a calculation, such as `3 / 4`, and leave the arithmetic to Julia. Give the utilization as a number from 0 to 1.
"""

# ╔═╡ 44e46fdf-29fa-450b-a19b-653ed4a1bd4c
begin
	my_mean_wait = missing
	my_average_queue = missing
	my_utilization = missing
end;

# ╔═╡ 3abb68cf-ccf0-4c6c-abfa-c18c468c4c37
check_measures(my_mean_wait, my_average_queue, my_utilization)

# ╔═╡ f08a963b-1eb4-4fa6-b38f-a70bdf0791a9
solution(md"""
The waits are 0, 0, 2, 2, 4, 6 and 5 minutes, which add up to 19. The service times add up to 29 minutes, and two tellers have 2 × 16 = 32 minutes between them.

```julia
begin
	my_mean_wait = 19 / 7
	my_average_queue = 19 / 16
	my_utilization = 29 / 32
end;
```
""")

# ╔═╡ 7d658228-cb0f-48c9-a3e1-02828fd73a89
md"""
## 4. The same bank in code

By hand, you followed each customer from arriving to leaving. EventLoom lets you write exactly that down. The life of a customer is a **process**: ordinary code, in which time can pass.

Something that customers have to share, such as tellers, is a **resource**.
"""

# ╔═╡ 5263a757-d994-4f85-80df-4173d97c2367
@process talkative_customer(name, minutes, tellers) begin
	println(current_time(), ": ", name, " arrives")
	@with_resource tellers begin
		println(current_time(), ": ", name, " goes to a teller")
		work(minutes)
	end
	println(current_time(), ": ", name, " leaves")
end

# ╔═╡ cfa137d2-63d5-4e67-8c52-d41d1ba7cf6a
md"""
- `@process` defines a process. It looks like a function with a name and arguments. The `@` marks a **macro**, which is how a Julia package can add words to the language.
- `@with_resource tellers begin ... end` takes a teller, **waits in the queue if none is free**, runs the code inside, and gives the teller back.
- `work(minutes)` lets that much time pass. Nothing really waits: the clock jumps to the next moment when something happens.

Now a bank with only **one** teller, and two customers:
"""

# ╔═╡ 3414f83c-8203-44e4-89fa-413d6f1c48c0
let
	tellers = Resource(1, "tellers")
	@simulation begin
		@schedule at 0 talkative_customer("Ann", 5, tellers)
		@schedule at 2 talkative_customer("Bob", 5, tellers)
		start_simulation()
	end
end

# ╔═╡ e67540e1-0c56-4ded-b0e9-a1537f63948f
md"""
Read the lines in order. Bob arrives at 2, but doesn't go to the teller until 5, when Ann leaves. Nowhere does the code say "wait until 5". That comes from two processes that want the same teller.

- `Resource(1, "tellers")` makes a resource with one unit.
- `@schedule at 2 ...` starts a process when the clock reaches 2.
- `start_simulation()` runs until there is nothing left to do.
- `let ... end` keeps the names inside it to itself, so that other cells can use `tellers` too.

**Try it:** change Bob's arrival to 6, or give the bank two tellers. Predict the lines before you run it.

### All seven customers

This customer doesn't print anything. It writes down when it starts, in a list that all of the customers share:
"""

# ╔═╡ a31150f8-24a6-4cfd-8bc7-14cd1399c793
@process customer(i, minutes, tellers, starts) begin
	@with_resource tellers begin
		starts[i] = current_time()
		work(minutes)
	end
end

# ╔═╡ 666ebdc9-c823-4b05-b09d-cfde938a0c93
"Run a bank, and return when each customer starts, and what describes the bank."
function run_bank(arrivals, services; tellers = 2)
	bank = Resource(tellers, "tellers")
	starts = zeros(length(arrivals))
	@simulation begin
		for i in eachindex(arrivals)
			@schedule at arrivals[i] customer(i, services[i], bank, starts)
		end
		start_simulation()
	end
	# If nobody ever queues, EventLoom has no queue lengths to average, and gives NaN
	average_queue = bank.queue_length.stats.mean
	(; starts,
	   mean_wait = bank.wait.stats.mean,
	   average_queue = isnan(average_queue) ? 0.0 : average_queue,
	   longest_queue = bank.queue_length.stats.max,
	   utilization = bank.allocated.stats.mean / tellers)
end

# ╔═╡ b0404a87-751e-4966-a63f-fa5fc52ecb08
md"""
A resource measures itself: `bank.wait`, `bank.queue_length` and `bank.allocated` collect their statistics while the simulation runs. EventLoom knows which to average over customers and which over time.

*New Julia:* `eachindex(arrivals)` counts 1, 2, 3 and so on, as Julia's lists start at 1. The `;` before `tellers = 2` makes it an option that you give by name. `(; starts, ...)` returns several results with names.
"""

# ╔═╡ 2c5a94ef-d39b-4a8f-90ec-6258cf34217c
seven = run_bank(arrivals, services)

# ╔═╡ 022bd8bd-23fa-4a02-9fc4-1762a8a8fa32
md"""
Here is the moment you did all that arithmetic for:
"""

# ╔═╡ ff3673f7-f3ef-4e6e-9a76-001b4f446dd8
md"""
This is called **verification**: checking that a model does what you meant it to do. A small case that you can work out by hand is one of the best ways to do it. The next time you build a model, start with one.

## 5. Would a third teller help?

By hand, that would mean starting again. Now it is one number. **Predict first:** with three tellers instead of two, what happens to the mean wait of 2.71 minutes?
"""

# ╔═╡ d45da9c7-1b45-489a-842a-d59d640a66ad
md"Tellers: $(@bind n_tellers Slider(1:5; default = 2, show_value = true))"

# ╔═╡ 98820dcc-4cc1-42f6-8b3b-cdeb036d97c3
md"""
**Question:** the third teller adds half as many tellers again. Why does the wait fall by much more than that? And what does a fourth one add?
"""

# ╔═╡ 371fb385-57bc-4528-94a8-166775466fdd
solution(md"""
The mean wait falls from 2.71 minutes to 0.29, by almost 90%. Waiting builds up: each late start makes the next customer late too. One more teller stops most of that before it begins.

A fourth teller takes away the last 0.29 minutes, but the four are busy only 60% of the time. Somebody has to decide what a minute of a customer's time is worth. The simulation can't, but it can say what each choice costs.

With one teller, the mean wait is 11 minutes, and the teller never has a moment's rest.
"""; summary = "Show the answer")

# ╔═╡ f414a319-ce83-4ea5-8c26-e6ab17814e1d
md"""
## 6. On your own: ten customers

Another morning, again with **two tellers**. This time you know what each customer came for:

| Customer | Arrives | Comes to | Needs |
|:--|--:|:--|--:|
| C1 | 0 | open an account | 10 |
| C2 | 1 | withdraw money | 4 |
| C3 | 1.5 | pay money in | 2 |
| C4 | 2 | pay in, with cash back | 3 |
| C5 | 3.5 | withdraw money | 4 |
| C6 | 6 | pay in, with cash back | 3 |
| C7 | 8 | open an account | 10 |
| C8 | 8.5 | withdraw money | 4 |
| C9 | 9.5 | pay money in | 2 |
| C10 | 10 | pay in, with cash back | 3 |

### Exercise 3: by hand again

Find the mean wait, and the most people who are in the queue at the same time. Use paper. It takes about ten minutes, and it is the last time that you have to.
"""

# ╔═╡ c9a360d4-64e5-4f6c-831d-dc7d5db4299d
begin
	ten_mean_wait = missing
	ten_longest_queue = missing
end;

# ╔═╡ a080de5b-a3b0-4154-bad4-5a0e5f059851
check_ten(ten_mean_wait, ten_longest_queue)

# ╔═╡ 411d2c5a-b9d5-4860-8e2b-8899703a762d
solution(md"""
The customers start at 0, 1, 5, 7, 10, 10, 13, 14, 18 and 20. So they wait 0, 0, 3.5, 5, 6.5, 4, 5, 5.5, 8.5 and 10 minutes, which add up to 48.

At minute 9.5, C9 joins C5, C6, C7 and C8 in the queue. That makes five.

```julia
begin
	ten_mean_wait = 4.8
	ten_longest_queue = 5
end;
```
""")

# ╔═╡ 79b9a907-b2b3-4425-958c-00589cef368d
md"""
### Exercise 4: write the process

This process runs, but it isn't a bank yet: nobody needs a teller. Change it so that each customer takes a teller for the time they need. Try it without looking back at part 4.
"""

# ╔═╡ 02b2432b-f09c-4c65-afdd-6b39368d8d1f
@process my_customer(minutes, tellers) begin
	work(minutes)
end

# ╔═╡ d6b33012-b164-4eb5-b0f8-c486ee621f0b
check_process(my_customer)

# ╔═╡ 67c8d77d-45ad-434b-aaba-4661e0fbe01a
solution(md"""
```julia
@process my_customer(minutes, tellers) begin
	@with_resource tellers begin
		work(minutes)
	end
end
```
""")

# ╔═╡ 17c075f0-5a98-421b-9d8c-1f348310391d
md"""
### Exercise 5: how many tellers?

The bank wants a mean wait of **under one minute** on a morning like this one. What is the smallest number of tellers that does it? The two lists are ready for `run_bank`. To add a cell for your own code, click the **+** above or below this one.
"""

# ╔═╡ 6549fe6d-7e5d-4924-8017-1af8d552683e
begin
	ten_arrivals = [0, 1, 1.5, 2, 3.5, 6, 8, 8.5, 9.5, 10]
	ten_services = [10, 4, 2, 3, 4, 3, 10, 4, 2, 3]
end;

# ╔═╡ 552562e0-ce55-4edc-898d-1b7850248bf0
enough_tellers = missing

# ╔═╡ 37379fd2-9642-4d21-9ba1-4830424fdabf
check_tellers(enough_tellers)

# ╔═╡ b8450bd0-7240-4bf9-acc5-47ac1fecb37e
solution(md"""
Try 1, 2, 3 and so on, until the mean wait is under a minute:

```julia
[run_bank(ten_arrivals, ten_services; tellers = n).mean_wait for n in 1:4]
```

The mean waits are 17.6, 4.8, 0.8 and 0 minutes.

```julia
enough_tellers = 3
```
""")

# ╔═╡ a9dbbde8-bf12-4489-aaba-c8786e45172b
md"""
## 7. Three common mistakes

**Doing the work after giving the teller back.** This runs without an error, and says that nobody ever waits:

```julia
@with_resource tellers begin
end
work(minutes)
```

If a result looks too good, check what is inside the `begin` and `end`.

**Using a resource again for a second run.** A resource keeps collecting. Here the same tellers serve the same seven customers in two runs, and the statistics are of both together:
"""

# ╔═╡ 923fa296-d0f4-4a4e-9831-4addeb9d1584
@process my_simple_customer(minutes, tellers) begin
	@with_resource tellers begin
		work(minutes)
	end
end

# ╔═╡ 44547c69-7a52-4b38-a0c8-e2489c548f2e
let
	tellers = Resource(2, "tellers")
	for run in 1:2
		@simulation begin
			for i in 1:7
				@schedule at arrivals[i] my_simple_customer(services[i], tellers)
			end
			start_simulation()
		end
		println("After run ", run, ": ", tellers.wait.stats.n, " customers")
	end
end

# ╔═╡ 5e3ea9d2-7354-464d-a234-a269ac4c9339
md"""
That is why `run_bank` makes a new `Resource` each time.

**Leaving out the zeros.** Two of the seven customers didn't wait, and they count: the mean wait is 19 ÷ 7, not 19 ÷ 5. The same goes for a bank where nobody queues at all. Its average queue is 0, not "unknown", which is why `run_bank` turns `NaN` into 0.

## Summary

- To simulate a queue by hand, keep track of when each teller is next free.
- The mean wait is an average over customers. The average queue is an average over time.
- In EventLoom, a **process** is the life of one customer, and a **resource** is what customers share. Waiting takes care of itself.
- Verify a model with a case small enough to work out by hand.
- More tellers mean less waiting but more idle time. The model shows the trade, and people choose.

## If you want more

1. C7 comes to open an account at minute 8 of the second morning. What if they came at minute 0.5 instead? Predict who gains and who loses, and then change `ten_arrivals` in a new cell.
2. Suppose that short visits could go first. `@with_resource tellers priority=p begin ... end` serves a higher `p` before a lower one. Try `p = -minutes`. What happens to the mean wait, and to C7's?
3. Real customers don't come with a timetable. What would you need to know about a bank to make up a believable morning? Lesson 7 takes this up.

**Next:** lesson 4 opens up the engine, and shows what `work` and `@schedule` really do.
"""

# ╔═╡ e70178fa-8a19-4239-99c0-9f7d458fbd98
"Draw the timeline as far as the learner has it."
function draw_starts(starts)
	usable = starts isa AbstractVector && length(starts) == 7 &&
		all(s -> ismissing(s) || s isa Real && 0 <= s <= 100, starts)
	timeline_chart(arrivals, usable ? starts : fill(missing, 7), services;
	               title = "The seven customers.")
end

# ╔═╡ dfdfb9bc-0068-4378-8b31-124dd49f39cf
draw_starts(my_starts)

# ╔═╡ 101d78db-9a3b-49e2-9bde-9355b1023f0b
"Put the learner's numbers beside the simulation's."
function compare(bank, starts, wait, queue, utilization)
	text(x::Real) = string(isinteger(x) ? Int(x) : round(x; digits = 2))
	text(x::AbstractVector) = join((s isa Real ? text(s) : "?" for s in x), ", ")
	text(x) = "?"
	rows = [("Starts", starts, bank.starts), ("Mean wait", wait, bank.mean_wait),
	        ("Average queue", queue, bank.average_queue),
	        ("Utilization", utilization, bank.utilization)]
	Markdown.parse("| | By hand | EventLoom |\n|:--|:--|:--|\n" *
		join(("| $name | $(text(mine)) | $(text(its)) |" for (name, mine, its) in rows), "\n"))
end

# ╔═╡ d8601161-d328-4205-86f9-61c3adfc87d4
compare(seven, my_starts, my_mean_wait, my_average_queue, my_utilization)

# ╔═╡ ec8e02d0-3005-4c1d-ae9d-4f07bb129649
"Show the timeline of a bank and its three numbers."
function show_bank(bank, arrivals, services, tellers)
	number(x) = string(round(x; digits = 2))
	busy = round(Int, 100 * bank.utilization)
	summary = "Mean wait **$(number(bank.mean_wait)) minutes**, average queue " *
		"**$(number(bank.average_queue))**, tellers busy **$busy%** of the time"
	chart = timeline_chart(arrivals, bank.starts, services;
	                       title = tellers == 1 ? "One teller." : "$tellers tellers.")
	PlutoUI.ExperimentalLayout.vbox([Markdown.parse(summary), chart])
end

# ╔═╡ 7b450bdf-d1a3-4dd5-b9a4-1fd38f0008ca
show_bank(run_bank(arrivals, services; tellers = n_tellers), arrivals, services, n_tellers)

# ╔═╡ Cell order:
# ╟─29f19194-6438-409b-8198-ea631f01db20
# ╟─ce3af70f-f9b7-437e-9c2b-11decb67ba75
# ╟─dd19ed5b-f445-4cb9-aaab-e3acb0167081
# ╟─c78ef714-5748-459c-bf2b-93b4b5abf9da
# ╟─3fe525c1-1b3f-4917-b19e-6c5fceb52c9e
# ╟─900e3ede-6aeb-4758-b5c0-8bebe871ee2d
# ╠═88f2708f-8547-4401-8e79-ee8c778f0fc0
# ╟─9c5dd09e-a578-4cbb-b45c-0264c883433e
# ╠═12962f39-d8a0-4e1b-a214-6e366c9af3ea
# ╟─c5b7ad96-9a36-4998-9098-04686747da27
# ╟─dfdfb9bc-0068-4378-8b31-124dd49f39cf
# ╟─f5fd0f61-e5a9-42f8-a1e0-5de147834ba9
# ╟─1d981c5a-887b-4270-975a-273f4e964c0a
# ╠═44e46fdf-29fa-450b-a19b-653ed4a1bd4c
# ╟─3abb68cf-ccf0-4c6c-abfa-c18c468c4c37
# ╟─f08a963b-1eb4-4fa6-b38f-a70bdf0791a9
# ╟─7d658228-cb0f-48c9-a3e1-02828fd73a89
# ╠═5263a757-d994-4f85-80df-4173d97c2367
# ╟─cfa137d2-63d5-4e67-8c52-d41d1ba7cf6a
# ╠═3414f83c-8203-44e4-89fa-413d6f1c48c0
# ╟─e67540e1-0c56-4ded-b0e9-a1537f63948f
# ╠═a31150f8-24a6-4cfd-8bc7-14cd1399c793
# ╠═666ebdc9-c823-4b05-b09d-cfde938a0c93
# ╟─b0404a87-751e-4966-a63f-fa5fc52ecb08
# ╠═2c5a94ef-d39b-4a8f-90ec-6258cf34217c
# ╟─022bd8bd-23fa-4a02-9fc4-1762a8a8fa32
# ╟─d8601161-d328-4205-86f9-61c3adfc87d4
# ╟─ff3673f7-f3ef-4e6e-9a76-001b4f446dd8
# ╟─d45da9c7-1b45-489a-842a-d59d640a66ad
# ╟─7b450bdf-d1a3-4dd5-b9a4-1fd38f0008ca
# ╟─98820dcc-4cc1-42f6-8b3b-cdeb036d97c3
# ╟─371fb385-57bc-4528-94a8-166775466fdd
# ╟─f414a319-ce83-4ea5-8c26-e6ab17814e1d
# ╠═c9a360d4-64e5-4f6c-831d-dc7d5db4299d
# ╟─a080de5b-a3b0-4154-bad4-5a0e5f059851
# ╟─411d2c5a-b9d5-4860-8e2b-8899703a762d
# ╟─79b9a907-b2b3-4425-958c-00589cef368d
# ╠═02b2432b-f09c-4c65-afdd-6b39368d8d1f
# ╟─d6b33012-b164-4eb5-b0f8-c486ee621f0b
# ╟─67c8d77d-45ad-434b-aaba-4661e0fbe01a
# ╟─17c075f0-5a98-421b-9d8c-1f348310391d
# ╠═6549fe6d-7e5d-4924-8017-1af8d552683e
# ╠═552562e0-ce55-4edc-898d-1b7850248bf0
# ╟─37379fd2-9642-4d21-9ba1-4830424fdabf
# ╟─b8450bd0-7240-4bf9-acc5-47ac1fecb37e
# ╟─a9dbbde8-bf12-4489-aaba-c8786e45172b
# ╠═44547c69-7a52-4b38-a0c8-e2489c548f2e
# ╟─923fa296-d0f4-4a4e-9831-4addeb9d1584
# ╟─5e3ea9d2-7354-464d-a234-a269ac4c9339
# ╟─4df0db0f-d368-4a39-9a5e-601776350b44
# ╟─e70178fa-8a19-4239-99c0-9f7d458fbd98
# ╟─101d78db-9a3b-49e2-9bde-9355b1023f0b
# ╟─ec8e02d0-3005-4c1d-ae9d-4f07bb129649
