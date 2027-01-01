### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "One queue or several?"
#> description = "Lesson 9 of Simulation with EventLoom: the same bank with one queue and with a queue for each teller, compared with the same customers"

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

# ╔═╡ 4e30809d-e87c-4f84-8221-fa1df58136e2
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	using Random: Xoshiro
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "09-checks.jl"))
	include(joinpath(@__DIR__, "09-playback.jl"))
	using .Tools, .Checks, .Playback
end;

# ╔═╡ 1cb723e6-8133-4320-9e31-e7f3dd5373b0
md"""
# One queue or several?

*Simulation with EventLoom, lesson 9 of 12. About an hour.*

In a bank, everybody stands in one queue, and the next customer goes to the next free teller. In a supermarket, each till has its own queue, and you choose one. **Which is better, and for whom?**

By the end you will be able to:

- build two designs of the same bank, and change only what differs;
- let the customers of a model make choices, and still get the same results each time;
- let a customer leave one queue and join another;
- compare designs by more than the mean, and say which one suits whom.

**Before you start:** do lesson 8. You need seeds, confidence intervals, and the idea of sending the same customers to both banks.
"""

# ╔═╡ 3611e6a8-95f0-46e8-8b4c-24f3c30642fb
TableOfContents(title = "Lesson 9")

# ╔═╡ 317819d5-cffc-465d-bca5-88d233af2bdb
md"""
## 1. Two designs, four customers

Both banks have two tellers. Only the queues differ:

- **One queue:** a customer waits for *any* teller. That is a resource with 2 units, as in the lessons before.
- **Own queues:** a customer chooses a teller, and waits for *that* one. These are two resources with 1 unit each.
"""

# ╔═╡ 9e958be9-2a3e-4ed8-8d9b-ba5bb9eaa46e
one_queue() = [Resource(2, "tellers"; history = false)]

# ╔═╡ 2fc53b2e-dc28-4ac0-9bce-0a04a3b48e57
own_queues() = [Resource(1, "teller 1"; history = false), Resource(1, "teller 2"; history = false)]

# ╔═╡ e313aaa6-339a-4c8f-ab48-1f8e180346f7
md"""
Both functions return a **list** of resources, so that the same model can use either. They are functions because every run needs new tellers.

These are the four customers of a very short day. `arrivals` says when each one comes, and `minutes` how long they need with a teller:
"""

# ╔═╡ 8e28af0f-751f-4750-8dcc-78bd868a4654
small_day = (; run = 0, arrivals = [0, 1, 2, 3], minutes = [10, 3, 5, 2])

# ╔═╡ 43c05a6e-ff38-4810-bae9-ff86dade1a76
md"""
`(; name = value, …)` is a **named tuple**: a few values in one, each with a name. `small_day.minutes` is the list of minutes.

A customer makes a choice, waits, and is served. What `choose` does depends on the design, so it is an argument, and you can pass it any function:
"""

# ╔═╡ 8343f665-fd8c-4f09-9a43-169444bf71c6
@process customer(i, day, tellers, choose, waits) begin
	teller = choose(tellers, day, i)
	@with_resource teller begin
		waits[i] = current_time() - day.arrivals[i]
		work(day.minutes[i])
	end
end

# ╔═╡ 241c571f-5dca-420d-96f2-aabbacfccdc2
function bank_waits(day, tellers, choose)
	waits = zeros(length(day.arrivals))
	@simulation begin
		for (i, time) in enumerate(day.arrivals)
			@schedule at time customer(i, day, tellers, choose, waits)
		end
		start_simulation()
	end
	return waits
end

# ╔═╡ 9b53bf95-d4d4-4b3d-8772-1adbc8cdc68d
md"""
With one queue, there is nothing to choose:
"""

# ╔═╡ 04b1da56-5abc-47fb-9399-ad7ef4e22e50
the_only_one(tellers, day, i) = tellers[1]

# ╔═╡ d3120db4-44a4-4d26-a15e-50f1a16f37d4
md"""
**Predict first:** now each teller has their own queue. Customer 1 goes to teller 1, customer 2 to teller 2, customer 3 to teller 1, and customer 4 to teller 2. When does customer 3 start? And what does teller 2 do in the end?
"""

# ╔═╡ 45021383-4e0c-46c1-a3fe-080f74640b52
md"""
Customer 3 starts at minute 10, and not at 4. Two things went wrong:

- Customer 4 came later and was served **earlier**.
- From minute 6 on, teller 2 had nothing to do, **while customer 3 was waiting** two steps away.

That can't happen with one queue. But four customers prove nothing, as you know from lesson 8. So here are proper days, with 100 customers each. The customers are the bank's of lesson 8: one every 4 minutes on average, who needs from 2 to 10 minutes.
"""

# ╔═╡ cb0c5087-252f-48b2-b02b-3c48f35266eb
function busy_day(run; n = 100, gap = 4)
	rng = Xoshiro(seed(run, 1))             # 1 is for arrivals, 2 for minutes
	gaps = [-gap * log(1 - rand(rng)) for i in 1:n-1]
	minutes = [2 + 8 * rand(Xoshiro(seed(run, 2, i))) for i in 1:n]
	return (; run, arrivals = cumsum([0; gaps]), minutes)
end

# ╔═╡ 60edbc0a-dc2f-4c46-bd29-90e25a279736
md"""
`cumsum` adds up as it goes: `cumsum([0, 4, 2])` is `[0, 4, 6]`. So it turns the gaps between customers into times.

A day is made **before** the bank opens. That makes the comparison fair by itself: you give the same day to both banks.

## 2. Choosing blindly

The simplest customers go to any teller, without looking. Your first try could be `rand(tellers)`, which picks one from a list. But then every run comes out differently, even with the same day. The seeds of the day control only the day.

So this choice needs a seed too. The day knows the number of its `run`, and 1 and 2 are taken.

### Exercise 1: a random choice that you can repeat

Let the customer pick a teller at random, with `rand(rng, tellers)`. Make `rng` from the run, the number 3, and the number of the customer.
"""

# ╔═╡ 1c35c556-b7be-4948-9193-c321b6bff5f7
function my_random_choice(tellers, day, i)
	return tellers[1]
end

# ╔═╡ f17b7e0b-77ab-4f94-9dc7-02af80c52b66
check_random(my_random_choice, bank_waits, busy_day, own_queues)

# ╔═╡ 236b820c-d6ab-48f3-9be2-9c7d5548bc4c
solution(md"""
```julia
function my_random_choice(tellers, day, i)
	rng = Xoshiro(seed(day.run, 3, i))
	return rand(rng, tellers)
end
```
""")

# ╔═╡ d77d818d-d34b-486c-8dfd-5f6b83e8e6d9
md"""
How bad is it to choose blindly? **Predict first:** the tellers are as fast as before, and the customers are the same. How much longer is the mean wait?
"""

# ╔═╡ 655d7719-2d6a-4d20-867c-1ced9e8bc000
md"""
It is **more than twice** as long. (With one queue, it should be the 4.0 of lesson 8. The 0.11 more is chance, as these are only 500 days.) And the customers bring no more work than before. All of the extra wait comes from a teller who is free, while somebody waits for the other one.

You can watch that happen. This is a playback: the model has already run, and wrote down when each customer was served, and by whom. The page only shows it, so this also works in the web copy, without Julia.

The same customers come to both banks, at the same times. Press **Play**, or move the time yourself, and **watch the tellers at the bottom**:
"""

# ╔═╡ 814d9f5e-f400-43f5-81c1-4dc28a4650b0
md"""
At the top, a teller is free only if nobody waits. At the bottom, a teller is often free beside a long queue.

(This is day 33. I chose it because its waits are close to the means of all 500 days.)

## 3. Choosing the shortest queue

Real customers look before they choose. They go to the teller with the fewest people. For a resource with 1 unit,

- `teller.queue_length[]` is how many are waiting;
- `teller.allocated[]` is how many are being served, so 0 or 1.

### Exercise 2: look first

Return the teller with the fewest people. `argmin(f, list)` gives the item of a list for which `f` is smallest. So all you have to write is `my_people`. (`begin … end` only keeps the two definitions in one cell.)
"""

# ╔═╡ 3c0c14c5-512c-4654-8556-d72649bcd7b0
begin
	my_people(teller) = 0
	my_shortest(tellers, day, i) = argmin(my_people, tellers)
end

# ╔═╡ 67f3c037-7fc3-4332-bc29-6ee322c860ca
check_shortest(my_shortest, bank_waits, busy_day, own_queues)

# ╔═╡ b5affec8-79c3-459e-9361-2e4d139649ac
solution(md"""
```julia
begin
	my_people(teller) = teller.queue_length[] + teller.allocated[]
	my_shortest(tellers, day, i) = argmin(my_people, tellers)
end
```

With `queue_length` alone, a teller who is free looks the same as one who is busy, but has no queue. The customer would sometimes wait beside a free teller.
""")

# ╔═╡ 8a546d09-2776-4fc8-96eb-296c400128b1
md"""
That repairs almost everything. The mean is now only about 22 seconds longer than with one queue. But is that difference real? The days are the same, so take the difference for each day:
"""

# ╔═╡ fef051a5-a47b-414f-8cdf-ef6a8243be10
md"""
0 is far outside. One queue is better, by a little.

## 4. Changing queues

One fault is left. It is the one of customer 3: a teller is free, and somebody still waits for the other one. In a supermarket, that doesn't last long. As soon as a till is free, somebody from another queue walks over.

How does a process leave a queue? `cancel(process)` ends a process, wherever it waits, and takes it out of the queue. Then a **new** process, for the same customer, starts at the free teller. Nothing is lost, as the wait is counted from the arrival in `day`.

This happens when a customer has been served, and leaves:
"""

# ╔═╡ 0d7a9448-8efe-4fc2-a6dd-5b822bd81d15
@process changing_customer(i, day, teller, bank) begin
	@with_resource teller begin
		bank.waits[i] = current_time() - day.arrivals[i]
		work(day.minutes[i])
	end
	j = bank.mover(teller, bank.customers)          # who comes over to this teller?
	if !isnothing(j)
		cancel(bank.customers[j])
		bank.customers[j] = changing_customer(j, day, teller, bank)
		@schedule now bank.customers[j]
	end
end

# ╔═╡ 9a5646fb-4790-4ae0-ac90-3cb1e2b1a526
md"""
- `bank` is a named tuple with everything that the customers share.
- `bank.customers` is the list of all processes so far, in the order in which they arrived.
- `bank.mover` is a function that says who changes. It returns the number of a customer, or `nothing`.

### Exercise 3: who changes?

Write that function. If somebody is still at this teller, nobody changes, so return `nothing`. Otherwise, the **last** of the waiting customers does, as they have the most to gain.

A process that waits for a resource has the state `:delayed`, as you saw in lesson 6. `findlast(f, list)` gives the position of the last item for which `f` is true, or `nothing` if there is none. `people(teller)` is ready to use, and counts as in exercise 2.
"""

# ╔═╡ ff86ce81-84c0-4d92-aff6-bfd9ec83affe
function my_mover(teller, customers)
	return nothing
end

# ╔═╡ 4ad5982d-0961-450f-86ad-a4a463b77e66
solution(md"""
```julia
function my_mover(teller, customers)
	people(teller) > 0 && return nothing
	return findlast(p -> p.state === :delayed, customers)
end
```

You don't have to ask which queue they are in. If nobody is at this teller, everybody who waits is waiting for the other one.
""")

# ╔═╡ f530abdd-ddf5-4e81-a4c5-ec8fd2c0188e
md"""
**Predict first:** is one queue still better?
"""

# ╔═╡ f067efe3-b823-49c8-a22f-ae43495f7785
md"""
The difference is gone. And here the interval is so narrow that you can say more than "can't tell": if there is a difference, it is less than a second or so.

There is a reason. In both banks, a teller is never free while somebody waits. So the tellers get through the work equally fast, and at any time there are about as many people waiting. **Who** goes next makes no difference to the mean, as long as nobody chooses by how many minutes a customer needs.

## 5. The mean isn't everything

So is it all the same? Ask customer 3, who saw somebody else come later and go first.

### Exercise 4: who was overtaken?

`starts` is the list of the times at which the customers were served, in the order in which they **arrived**. A customer was overtaken if anybody after them in the list started earlier. Return how many customers were overtaken.

`any(f, list)` is true if `f` is true for at least one item, and `starts[i+1:end]` is the part of the list after customer `i`.
"""

# ╔═╡ 37771e91-3115-4b8c-af05-2b8e115aef6d
function my_overtaken(starts)
	return count(i -> false, eachindex(starts))
end

# ╔═╡ f1a7559b-3bd7-475f-8f5b-4ca41c32f245
check_overtaken(my_overtaken)

# ╔═╡ 05e2b615-8601-4bef-8025-a6d6570f7da7
solution(md"""
```julia
function my_overtaken(starts)
	return count(i -> any(s -> s < starts[i], starts[i+1:end]), eachindex(starts))
end
```
""")

# ╔═╡ e4a994a5-b55c-45de-90e5-7898edb84b20
md"""
Now the whole picture, with a mean over 500 days in each cell:
"""

# ╔═╡ 06a4a635-e975-4a32-ac8f-675c751fade7
md"""
Look at the first and the last row. The **mean** wait is the same. But with own queues, the unluckiest customer of the day waits about 2 minutes longer, and 12 of 100 customers are overtaken.

Here is day 33 again, now with customers who look first. Those who have been overtaken turn orange. **Look for a customer who walks over to the other teller**, and for those who stay behind:
"""

# ╔═╡ 472a8243-1861-4dd4-a0b2-b165edf08dd0
md"""
With changing, no teller is free while somebody waits, just as with one queue. What is left is the orange: people who came first, and are served later.

If some customers wait longer and the mean is the same, others must wait less. Those are the lucky ones who overtook them. One queue is not faster than changing. It is **fairer**.

## 6. The way to the teller

Why doesn't every supermarket have one queue, then? One reason is the way. In a single queue, the next customer stands at its head, some steps away. While they walk, the teller waits. With own queues, the next one is already there.

For the model, a walk is time that the teller can't use, so it adds to the minutes of each customer. In the table, customers with own queues choose the shortest one and don't change.
"""

# ╔═╡ e9ba8452-95fd-4bec-98e0-9c49545a9da8
md"Walk from the single queue: $(@bind walk Slider([0, 3, 6, 10, 15, 20, 30]; default = 0, show_value = true)) seconds"

# ╔═╡ fcb2ac5b-2f6f-4866-be5a-e753a52f83ce
md"""
Find the walk at which one queue loses its lead in the mean wait. Then find the one at which it loses its lead in the longest wait. They are not the same.

**About 6 seconds** are enough to use up the whole advantage in the mean. That is little, but it happens a hundred times a day, at a teller who is busy most of the time.

### Exercise 5: which design for whom?

Use the slider to answer these. Each answer is `"one queue"`, `"own queues"` or `"can't tell"`.

1. The walk takes 10 seconds. A shop wants the shortest **mean** wait.
2. The walk takes 10 seconds. At an airport, people miss their flights if they wait **very long**.
3. The walk takes 6 seconds. A shop wants the shortest **mean** wait.
4. The walk takes 30 seconds. In an office, the only complaint is that others are served **out of turn**.
"""

# ╔═╡ 5de278d2-22e5-4a39-8705-c21c308350e6
my_designs = [missing, missing, missing, missing]

# ╔═╡ 7a7f2a3d-417f-4fe9-b123-4489ea68e640
check_designs(my_designs)

# ╔═╡ 16d3e1cf-2055-4618-a4c7-b89a2a2e762d
solution(md"""
```julia
my_designs = ["own queues", "one queue", "can't tell", "one queue"]
```

1. The interval of the mean is above 0, so one queue has the longer waits.
2. The interval of the longest wait is below 0, so one queue is better.
3. 0 is inside the interval.
4. With one queue, nobody is ever overtaken, however far they walk. That is so even though **everything else** is worse now.
""")

# ╔═╡ 9a36389f-d157-4333-9185-572bba1291bb
md"""
So "which is better?" has no answer until you say **better at what**. The simulation gives you the numbers. What matters is a decision, and somebody has to make it.

## 7. Three common mistakes

**Using the same seed for two things.** Suppose that you had written `seed(day.run, 2, i)` in exercise 1. That seed already makes the customer's minutes. The program runs, the choice looks random, and the results can be repeated. But now the choice **depends on the minutes**, so one teller gets the long jobs:
"""

# ╔═╡ d3eac6ad-28cb-4274-96a1-f2a29c22a1b7
md"""
Nothing warns you. Give each kind of random number a number of its own.

**Making the same teller twice.** `fill(x, 2)` looks like a short way to make a list of two. But it puts the **same** `x` in the list twice:
"""

# ╔═╡ 8acded11-b969-4e74-a681-8109bb6d313c
let
	tellers = fill(Resource(1, "teller"), 2)
	tellers[1] === tellers[2]
end

# ╔═╡ f85c26cf-6454-4133-b8c8-998744e8d3b2
md"""
`===` asks whether two things are one and the same. This bank has one teller, whom the customers find in two places. Write `[Resource(1, "teller") for k in 1:2]`, which makes a new one each time.

**Taking the customers of the model for real ones.** Ours count heads. Real ones look at the baskets too, stay with their friends, or don't notice that a till is free. Between "never changes" and "always changes at once" lie 22 seconds of mean wait, and a real shop is somewhere in between.

## Summary

- To compare two designs, build one model, and pass it what differs: here the tellers, and a function that chooses.
- Make the day first, and give the same day to each design.
- Every random choice needs its own seed, and different kinds of choices need different ones.
- A queue for each teller costs time only if a teller can be free while somebody waits. If customers change queues, the mean wait is that of one queue.
- One queue is fairer: nobody is overtaken, and the longest waits are shorter.
- A walk of a few seconds can outweigh all that. Decide what matters before you compare.

## If you want more

1. Let the **first** of the waiting customers change, and not the last. What happens to the mean, the longest wait and the number who are overtaken? Explain it.
2. Try four tellers, with a customer every 2 minutes. Does one queue help more or less than with two?
3. Make teller 2 an express till, for customers who need less than 5 minutes. Who gains, and who pays for it?
4. Section 4 says that the order makes no difference to the mean, as long as nobody chooses by the minutes. Break that rule: in the bank with one queue, serve the shortest job first, with a `priority` from lesson 6. What happens to the mean, and to the longest wait?

The two banks are a classic question. Edward C. Russell models them in examples 3 and 5 of *Building Simulation Models with SIMSCRIPT II.5* (CACI, 1999).

**Next:** in this lesson, a customer who left ended the wait of another. In lesson 10, processes affect each other while they work: two ships in a harbor share the cranes, and each arrival slows down the other one.
"""

# ╔═╡ 4c2e6637-0cfc-45f6-9754-914aacc3bdbb
"The mean of a list."
average(list) = sum(list) / length(list)

# ╔═╡ c307a0e3-015e-480a-909b-28bab7ab3ae0
"The margin of the mean, for a 95% confidence interval."
function margin(results)
	middle = average(results)
	deviation = sqrt(sum(x -> (x - middle)^2, results) / (length(results) - 1))
	return 1.96 * deviation / sqrt(length(results))
end

# ╔═╡ 6d0bc3cf-83ba-41fa-970e-168614dff02d
"A number for a table, with two decimals and a proper minus sign."
function rounded(x, digits = 2)
	whole, part = split(string(round(x; digits) + 0.0), '.')      # + 0.0 makes -0.0 into 0.0
	return replace(whole * "." * rpad(part, digits, '0'), "-" => "−")
end

# ╔═╡ 05402bfe-3588-4bd6-bb6e-dfc440c56dc3
"How many people are at a teller, waiting or being served."
people(teller) = teller.queue_length[] + teller.allocated[]

# ╔═╡ bfe3433c-4897-4f87-9d64-4483d01b69b4
random_choice(tellers, day, i) = rand(Xoshiro(seed(day.run, 3, i)), tellers)

# ╔═╡ 68747c15-ee67-4277-b1a3-4974322c08f7
shortest_queue(tellers, day, i) = argmin(people, tellers)

# ╔═╡ b2147da6-ff28-4686-a2d3-fbbf1d11acc3
"Who changes to a teller, if nobody is there: the last of the waiting customers."
last_waiting(teller, customers) =
	people(teller) > 0 ? nothing : findlast(p -> p.state === :delayed, customers)

# ╔═╡ 73b3ed90-b094-4623-9a0a-85b1c0cc7728
@event arrive(i, day, bank) begin
	teller = bank.choose(bank.tellers, day, i)
	push!(bank.customers, changing_customer(i, day, teller, bank))
	@schedule now last(bank.customers)
end

# ╔═╡ ff33835d-cce2-4b99-8302-b53a63d5ab50
"The waits in a bank with own queues, whose customers change as `mover` says."
function changing_waits(day, mover = last_waiting; tellers = own_queues(), choose = shortest_queue)
	waits = zeros(length(day.arrivals))
	bank = (; tellers, choose, customers = Process[], waits, mover)
	@simulation begin
		for (i, time) in enumerate(day.arrivals)
			@schedule at time arrive(i, day, bank)
		end
		start_simulation()
	end
	return waits
end

# ╔═╡ aa37325e-bae4-44ae-9f69-6640850f78e4
check_mover(my_mover, changing_waits, busy_day)

# ╔═╡ dfad0f3d-0e31-456d-94f6-77596f49a35a
"Run a day, and write down which queue each customer joined, who served them, and when."
function record(day, choose; tellers = own_queues(), changes = false)
	number(teller) = findfirst(==(teller), tellers)
	joined, moved = zeros(Int, length(day.arrivals)), Dict{Int,Int}()
	function noted_choice(tellers, day, i)
		teller = choose(tellers, day, i)
		joined[i] = number(teller)
		return teller
	end
	function noted_mover(teller, customers)
		j = last_waiting(teller, customers)
		isnothing(j) || (moved[j] = number(teller))
		return j
	end
	waits = changes ? changing_waits(day, noted_mover; tellers, choose = noted_choice) : bank_waits(day, tellers, noted_choice)
	return (; starts = day.arrivals .+ waits, joined, teller = [get(moved, i, joined[i]) for i in eachindex(joined)], queues = length(tellers))
end

# ╔═╡ ff6c1fb9-7518-44af-9a05-03431213a573
playback(busy_day(33), ["One queue" => record(busy_day(33), the_only_one; tellers = one_queue()), "Own queues, any teller" => record(busy_day(33), random_choice)])

# ╔═╡ ed1c5814-b0af-43cc-b3b5-a587296e1d59
playback(busy_day(33), ["One queue" => record(busy_day(33), the_only_one; tellers = one_queue()), "Own queues, and changing" => record(busy_day(33), shortest_queue; changes = true), "Own queues, the shortest" => record(busy_day(33), shortest_queue)])

# ╔═╡ 50ecc24b-dbf1-4c5b-afec-3f6c77b349cd
"How many customers were served after somebody who came later."
function overtaken(starts)
	number, earliest = 0, Inf
	for start in reverse(starts)
		number += start > earliest
		earliest = min(earliest, start)
	end
	return number
end

# ╔═╡ f4b621b0-e3fb-4e99-b64e-9ad54b0da312
"The results of one design on many days: a list for each measure, with a number for each day."
function results(waits_of; days = 500, walk = 0)
	mean, longest, passed = Float64[], Float64[], Float64[]
	for run in 1:days
		day = busy_day(run)
		waits = waits_of((; day.run, day.arrivals, minutes = day.minutes .+ walk / 60))
		push!(mean, average(waits))
		push!(longest, maximum(waits))
		push!(passed, overtaken(day.arrivals .+ waits))
	end
	return (; mean, longest, passed)
end

# ╔═╡ 57013338-2f64-46d8-848c-ba92cd1f219f
one = results(day -> bank_waits(day, one_queue(), the_only_one));

# ╔═╡ a0d3ea2b-3424-4539-b4fe-5741e28ff3dc
blind = results(day -> bank_waits(day, own_queues(), random_choice));

# ╔═╡ 5e30a647-7a9c-4233-814b-817bfc828f64
shortest = results(day -> bank_waits(day, own_queues(), shortest_queue));

# ╔═╡ fd6eb11d-a6cf-48b0-b373-361db521ac49
changing = results(changing_waits);

# ╔═╡ 265944e9-f5a0-4e5c-9062-605dc449b5a9
tangled = results(day -> bank_waits(day, own_queues(), (tellers, day, i) -> rand(Xoshiro(seed(day.run, 2, i)), tellers)));

# ╔═╡ 732f377b-6f10-440b-89e8-be7daa957ba9
"A table of designs, each a pair of a name and its results. With `all`, it has every measure."
function compare(designs; all = false)
	head = all ? "| Design | Mean wait | Longest wait | Overtaken, of 100 |\n|:--|--:|--:|--:|\n" :
	             "| Design | Mean wait, in minutes |\n|:--|--:|\n"
	rows = map(designs) do (name, r)
		"| $name | $(rounded(average(r.mean))) |" *
			(all ? " $(rounded(average(r.longest), 1)) | $(rounded(average(r.passed), 1)) |" : "") * "\n"
	end
	return Markdown.parse(head * join(rows))
end

# ╔═╡ da41960c-6bad-460c-8fc2-60acce8fd34e
compare(["One queue" => one, "Own queues, any teller" => blind])

# ╔═╡ 6d79f0fa-df66-4be3-a374-5e2894536310
compare(["One queue" => one, "Own queues, any teller" => blind, "Own queues, the shortest" => shortest])

# ╔═╡ 036fd605-9269-46cb-b026-18e64f1216e9
compare(["One queue" => one, "Own queues, the shortest" => shortest, "Own queues, and changing" => changing])

# ╔═╡ 66575873-fb7a-4730-a335-590231b75f44
compare(["One queue" => one, "Own queues, any teller" => blind, "Own queues, the shortest" => shortest, "Own queues, and changing" => changing]; all = true)

# ╔═╡ 2c020816-940e-44e2-9aac-f041b461e2c9
compare(["Any teller, seed 3" => blind, "Any teller, seed 2" => tangled])

# ╔═╡ 3b5abfab-b956-4dba-a29c-f248fefa35c6
"The 95% confidence interval of a difference, as text."
function interval_text(new, old)
	d = new .- old
	return "$(rounded(average(d) - margin(d))) to $(rounded(average(d) + margin(d)))"
end

# ╔═╡ 1c0a6c2e-c5da-483f-b234-471957074a6e
"The difference between two designs, with its interval."
difference_line(name, new, old) =
	Markdown.parse("Mean wait, *$name*: **$(rounded(average(new .- old)))** minutes, interval $(interval_text(new, old)).")

# ╔═╡ 0d0f5895-bfa5-4da4-94b9-3e25e1961859
difference_line("own queues − one queue", shortest.mean, one.mean)

# ╔═╡ 1a0dcd3e-0e80-40a9-a60a-61b80fae727f
difference_line("changing − one queue", changing.mean, one.mean)

# ╔═╡ 6461f95d-c918-4cad-b497-f3efa097c57a
"Compare one queue, with a walk to the teller, and own queues without one."
function show_walk(walk)
	far = results(day -> bank_waits(day, one_queue(), the_only_one); walk)
	row(name, measure) = "| $name | $(rounded(average(far[measure]))) | $(rounded(average(shortest[measure]))) | $(interval_text(far[measure], shortest[measure])) |\n"
	return Markdown.parse("| | One queue | Own queues | One − own, interval |\n|:--|--:|--:|--:|\n" *
		row("Mean wait", :mean) * row("Longest wait", :longest) * row("Overtaken, of 100", :passed))
end

# ╔═╡ 25af9fa9-4b05-48b7-ab6e-8524929ad32c
show_walk(walk)

# ╔═╡ bab7e2af-5c66-4fd9-80ae-7c0f04b8ba4c
"Draw the four customers of the small day."
function show_small_day(tellers, choose, title)
	waits = bank_waits(small_day, tellers, choose)
	return timeline_chart(small_day.arrivals, small_day.arrivals .+ waits, small_day.minutes; title)
end

# ╔═╡ 004b550c-f577-4002-bd23-816c6b8f002a
show_small_day(one_queue(), the_only_one, "One queue.")

# ╔═╡ c2cccfef-3c79-4a79-ba6f-6e06298288ed
show_small_day(own_queues(), (tellers, day, i) -> tellers[isodd(i) ? 1 : 2], "Own queues.")

# ╔═╡ Cell order:
# ╟─1cb723e6-8133-4320-9e31-e7f3dd5373b0
# ╟─3611e6a8-95f0-46e8-8b4c-24f3c30642fb
# ╟─317819d5-cffc-465d-bca5-88d233af2bdb
# ╠═9e958be9-2a3e-4ed8-8d9b-ba5bb9eaa46e
# ╠═2fc53b2e-dc28-4ac0-9bce-0a04a3b48e57
# ╟─e313aaa6-339a-4c8f-ab48-1f8e180346f7
# ╠═8e28af0f-751f-4750-8dcc-78bd868a4654
# ╟─43c05a6e-ff38-4810-bae9-ff86dade1a76
# ╠═8343f665-fd8c-4f09-9a43-169444bf71c6
# ╠═241c571f-5dca-420d-96f2-aabbacfccdc2
# ╟─9b53bf95-d4d4-4b3d-8772-1adbc8cdc68d
# ╠═04b1da56-5abc-47fb-9399-ad7ef4e22e50
# ╟─004b550c-f577-4002-bd23-816c6b8f002a
# ╟─d3120db4-44a4-4d26-a15e-50f1a16f37d4
# ╟─c2cccfef-3c79-4a79-ba6f-6e06298288ed
# ╟─45021383-4e0c-46c1-a3fe-080f74640b52
# ╠═cb0c5087-252f-48b2-b02b-3c48f35266eb
# ╟─60edbc0a-dc2f-4c46-bd29-90e25a279736
# ╠═1c35c556-b7be-4948-9193-c321b6bff5f7
# ╟─f17b7e0b-77ab-4f94-9dc7-02af80c52b66
# ╟─236b820c-d6ab-48f3-9be2-9c7d5548bc4c
# ╟─d77d818d-d34b-486c-8dfd-5f6b83e8e6d9
# ╟─da41960c-6bad-460c-8fc2-60acce8fd34e
# ╟─655d7719-2d6a-4d20-867c-1ced9e8bc000
# ╟─ff6c1fb9-7518-44af-9a05-03431213a573
# ╟─814d9f5e-f400-43f5-81c1-4dc28a4650b0
# ╠═3c0c14c5-512c-4654-8556-d72649bcd7b0
# ╟─67f3c037-7fc3-4332-bc29-6ee322c860ca
# ╟─b5affec8-79c3-459e-9361-2e4d139649ac
# ╟─6d79f0fa-df66-4be3-a374-5e2894536310
# ╟─8a546d09-2776-4fc8-96eb-296c400128b1
# ╟─0d0f5895-bfa5-4da4-94b9-3e25e1961859
# ╟─fef051a5-a47b-414f-8cdf-ef6a8243be10
# ╠═0d7a9448-8efe-4fc2-a6dd-5b822bd81d15
# ╟─9a5646fb-4790-4ae0-ac90-3cb1e2b1a526
# ╠═ff86ce81-84c0-4d92-aff6-bfd9ec83affe
# ╟─aa37325e-bae4-44ae-9f69-6640850f78e4
# ╟─4ad5982d-0961-450f-86ad-a4a463b77e66
# ╟─f530abdd-ddf5-4e81-a4c5-ec8fd2c0188e
# ╟─036fd605-9269-46cb-b026-18e64f1216e9
# ╟─1a0dcd3e-0e80-40a9-a60a-61b80fae727f
# ╟─f067efe3-b823-49c8-a22f-ae43495f7785
# ╠═37771e91-3115-4b8c-af05-2b8e115aef6d
# ╟─f1a7559b-3bd7-475f-8f5b-4ca41c32f245
# ╟─05e2b615-8601-4bef-8025-a6d6570f7da7
# ╟─e4a994a5-b55c-45de-90e5-7898edb84b20
# ╟─66575873-fb7a-4730-a335-590231b75f44
# ╟─06a4a635-e975-4a32-ac8f-675c751fade7
# ╟─ed1c5814-b0af-43cc-b3b5-a587296e1d59
# ╟─472a8243-1861-4dd4-a0b2-b165edf08dd0
# ╟─e9ba8452-95fd-4bec-98e0-9c49545a9da8
# ╟─25af9fa9-4b05-48b7-ab6e-8524929ad32c
# ╟─fcb2ac5b-2f6f-4866-be5a-e753a52f83ce
# ╠═5de278d2-22e5-4a39-8705-c21c308350e6
# ╟─7a7f2a3d-417f-4fe9-b123-4489ea68e640
# ╟─16d3e1cf-2055-4618-a4c7-b89a2a2e762d
# ╟─9a36389f-d157-4333-9185-572bba1291bb
# ╟─2c020816-940e-44e2-9aac-f041b461e2c9
# ╟─d3eac6ad-28cb-4274-96a1-f2a29c22a1b7
# ╠═8acded11-b969-4e74-a681-8109bb6d313c
# ╟─f85c26cf-6454-4133-b8c8-998744e8d3b2
# ╟─4e30809d-e87c-4f84-8221-fa1df58136e2
# ╟─4c2e6637-0cfc-45f6-9754-914aacc3bdbb
# ╟─c307a0e3-015e-480a-909b-28bab7ab3ae0
# ╟─6d0bc3cf-83ba-41fa-970e-168614dff02d
# ╟─05402bfe-3588-4bd6-bb6e-dfc440c56dc3
# ╟─bfe3433c-4897-4f87-9d64-4483d01b69b4
# ╟─68747c15-ee67-4277-b1a3-4974322c08f7
# ╟─b2147da6-ff28-4686-a2d3-fbbf1d11acc3
# ╟─73b3ed90-b094-4623-9a0a-85b1c0cc7728
# ╟─ff33835d-cce2-4b99-8302-b53a63d5ab50
# ╟─dfad0f3d-0e31-456d-94f6-77596f49a35a
# ╟─50ecc24b-dbf1-4c5b-afec-3f6c77b349cd
# ╟─f4b621b0-e3fb-4e99-b64e-9ad54b0da312
# ╟─57013338-2f64-46d8-848c-ba92cd1f219f
# ╟─a0d3ea2b-3424-4539-b4fe-5741e28ff3dc
# ╟─5e30a647-7a9c-4233-814b-817bfc828f64
# ╟─fd6eb11d-a6cf-48b0-b373-361db521ac49
# ╟─265944e9-f5a0-4e5c-9062-605dc449b5a9
# ╟─732f377b-6f10-440b-89e8-be7daa957ba9
# ╟─3b5abfab-b956-4dba-a29c-f248fefa35c6
# ╟─1c0a6c2e-c5da-483f-b234-471957074a6e
# ╟─6461f95d-c918-4cad-b497-f3efa097c57a
# ╟─bab7e2af-5c66-4fd9-80ae-7c0f04b8ba4c
