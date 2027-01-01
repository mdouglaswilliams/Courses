### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Events, and the bug when two happen at once"
#> description = "Lesson 5 of Simulation with EventLoom: a bank made of events, and a bug that hides until two things happen in the same minute"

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

# ╔═╡ 4799438b-0356-4069-8f22-46c511ce3979
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "05-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ c0d7ca66-0e08-4fc4-966c-defb2caafa07
md"""
# Events, and the bug when two happen at once

*Simulation with EventLoom, lesson 5 of 12. About an hour.*

In this lesson you build the bank of lesson 3 again, in another way. The code will be short and clear, and it will serve the first customers correctly. Then, for a few minutes, two tellers will serve three people at once. **How can code that looks right do that, and how would you ever notice?**

By the end you will be able to:

- write a model with **events** instead of processes;
- find and repair a bug that only appears when two things happen at the same time;
- choose between events and processes.

**Before you start:** do lessons 3 and 4. You need the seven customers, and the list of future events.
"""

# ╔═╡ de47d14d-4b35-44b9-b489-bd89a1db6934
TableOfContents(title = "Lesson 5")

# ╔═╡ 768cebd7-7c29-4bda-8441-a1c180211190
md"""
## 1. Events that schedule events

A process is the whole life of a customer, in which time passes. An **event** is a single moment. It changes something, takes no time at all, and is over. In EventLoom you define one with `@event`:
"""

# ╔═╡ f63292a3-5cfb-4866-938b-d67ac257e7d5
@event bus(n) begin
	println(current_time(), ": bus ", n, " stops here")
	if n < 4
		@schedule in 10 bus(n + 1)
	end
end

# ╔═╡ 9d39d066-1330-4d7d-b9be-7330b39b887b
@simulation begin
	@schedule at 5 bus(1)
	start_simulation()
end

# ╔═╡ b1d8eb23-280e-4e4b-84d0-9bf359e1d024
md"""
Only the first bus was scheduled from outside. After that, **each bus schedules the next one**. That is how a model with events keeps going, and it ends when no event is left.

- `@schedule in 10` counts from now, and `@schedule at 10` is a time on the clock.
- There is no `work` in an event, as an event can't take time. Whatever happens later has to be another event.

## 2. The bank, in three events

Without processes, nobody remembers how things are. So the bank has to write down its **state**:
"""

# ╔═╡ a7e46d16-87cd-4d8c-9d4f-372e4e1a4d29
@kwdef mutable struct Bank
	arrivals::Vector{Float64}
	services::Vector{Float64}
	walk::Float64 = 0.0           # minutes to walk from the queue to a teller
	free::Int = 2                 # tellers who are free
	queue::Vector{Int} = []       # the customers who wait, by number
	starts::Vector{Float64} = zeros(length(arrivals))
end

# ╔═╡ b87e54b0-eb7b-4366-8c11-a8d2e08704ec
md"""
Three things can happen to a customer: they **arrive**, they **start** with a teller, and they **leave**. A simple rule says who looks after the tellers:

> `start` takes a teller, and `leave` gives one back.

This is `start`, for customer number `i`:
"""

# ╔═╡ c2474717-ad68-4f68-a6d1-cf5b6514667b
md"""
### Exercise 1: the arrival

The first part is there already: each customer schedules the next one, like the buses. Add what happens to customer `i`:

- If a teller is free, schedule `start(bank, i)`, in `bank.walk` minutes.
- If not, customer `i` joins the end of `bank.queue`.
"""

# ╔═╡ a2100cee-d29e-41df-af05-183bd827f10d
@event my_arrive(bank, i) begin
	if i < length(bank.arrivals)
		@schedule at bank.arrivals[i + 1] my_arrive(bank, i + 1)
	end
	# your code goes here
end

# ╔═╡ 84809000-e456-43a2-8d8e-daaaff4f176f
solution(md"""
```julia
@event my_arrive(bank, i) begin
	if i < length(bank.arrivals)
		@schedule at bank.arrivals[i + 1] my_arrive(bank, i + 1)
	end
	if bank.free > 0
		@schedule in bank.walk start(bank, i)
	else
		push!(bank.queue, i)
	end
end
```
""")

# ╔═╡ 3e88110a-1798-476b-b902-eda970002491
md"""
### Exercise 2: the leaving

Customer `i` is done:

- One more teller is free.
- If somebody is in the queue, take the first one out, and schedule their `start`, in `bank.walk` minutes.
"""

# ╔═╡ 114c5cfb-3119-4575-86f3-cbf301249aa4
@event my_leave(bank, i) begin
	# your code goes here
end

# ╔═╡ 8384368a-59ea-4266-8253-283730e345ee
solution(md"""
```julia
@event my_leave(bank, i) begin
	bank.free += 1
	if !isempty(bank.queue)
		next = popfirst!(bank.queue)
		@schedule in bank.walk start(bank, next)
	end
end
```
""")

# ╔═╡ 4c420593-6996-474a-b736-b17d22f1ba21
md"""
### Run it

As in the other lessons, the lesson has its own copies of your events, `arrive` and `leave`. This function runs a bank from its first event:
"""

# ╔═╡ e1ea4f32-a645-4b9a-96b0-92e68e427770
function run_bank(first_event, arrivals, services; walk = 0)
	bank = Bank(; arrivals, services, walk)
	@simulation begin
		@schedule at arrivals[1] first_event(bank, 1)
		start_simulation()
	end
	return bank
end

# ╔═╡ 7a91ebd2-15da-454d-9ec0-fb535164e064
begin
	arrivals = [0, 1, 3, 4, 6, 7, 9]
	services = [6, 4, 5, 8, 3, 1, 2]
end;

# ╔═╡ f9e4dc8b-a79f-401c-a095-ff2a1c408d60
md"""
Lesson 3 advised you to try a small case first. By hand, the first four customers start at 0, 1, 5 and 6:
"""

# ╔═╡ 711865f9-5a3c-45ac-ac95-e68a3ed71302
md"""
That is right. (Nobody needs time to walk yet, as `walk` is 0.) So the bank seems to work.

## 3. Now all seven

**Predict first:** by hand, the other three start at 10, 13 and 14. What will the events say?
"""

# ╔═╡ 42e96147-e71d-4039-a524-e0da4843df99
md"""
Look at the chart between minutes 6 and 9. C3, C4 and C5 are all being served, by **two** tellers.

Notice what did *not* happen. There was no error. The mean wait came out as 1 minute instead of 2.71, which looks like good news. And at the end of the day, two tellers are free, just as they should be. If you didn't have the right numbers from lesson 3, would you have doubted these?

### Exercise 3: what happens at minute 6?

Until minute 5, everything is right. At minute 6, four events happen one after another. The first is that C1 leaves. Which are the other three, and in which order? Choose from these:

`"C4 starts"`, `"C5 starts"`, `"C5 arrives"`

You know from lesson 4 how to do this: write down when each event was **put on the list**. And look at `bank.free` each time.
"""

# ╔═╡ 2bdd3680-542a-4758-97cb-9d23081891c6
my_minute_six = ["C1 leaves", missing, missing, missing]

# ╔═╡ a5eecf48-b6d4-4b40-b64c-09ed682a59d0
check_minute_six(my_minute_six)

# ╔═╡ 45d5a69b-4a1d-4d21-9167-8b0f60591141
md"""
So C5 arrived in the gap **between** two events that belong together. When C1 left, the teller was promised to C4, but the state said "one teller is free". For a moment, the state told a lie, and C5 believed it.

If you have written programs with threads, you know this as a **race condition**. Here it needs no threads. It only takes two events with a gap between them.

## 4. The repair

The bank must never say something that isn't true, not even between two events at the same minute. A teller is taken **as soon as they are promised**, and not only when the customer gets there. So `start` doesn't touch `free` any more, and whoever schedules a `start` has to have a teller for it:
"""

# ╔═╡ ceedf490-e16a-42d0-bf4e-02a7b1981b4d
md"""
### Exercise 4: repair the leaving

This is still the old `leave`, except that it schedules `careful_start`. Repair it. (You have written something very similar in lesson 4.)
"""

# ╔═╡ 6b96711b-3bfc-4f27-92ca-46675d73881f
solution(md"""
The teller only becomes free if nobody is waiting:

```julia
@event my_careful_leave(bank, i) begin
	if isempty(bank.queue)
		bank.free += 1
	else
		next = popfirst!(bank.queue)
		@schedule in bank.walk careful_start(bank, next)
	end
end
```
""")

# ╔═╡ 41d9b427-9ee5-46a9-9dab-4cc8f13c921d
md"""
With the lesson's own copy, `careful_leave`, the numbers are those of lesson 3 again:
"""

# ╔═╡ f1172c06-5220-4c75-b720-6d5b438dcfe8
md"""
### A repair that only hides the bug

There is a quicker way. EventLoom can also schedule something `now`:

```julia
@schedule now start(bank, next)
```

What is scheduled `now` goes on a list of its own, which comes **before** everything else that is due at this minute. So C4 would start before C5 arrives, and the seven customers would get the right numbers, even with the old rule.

But the state still lies between the two events. It just isn't asked. Suppose that a customer needs a moment to walk to the teller. Then the start can't be `now` any more, and the gap is open again. Move the slider:
"""

# ╔═╡ e8e04d72-b179-48ba-b4ee-3e820980e213
md"Walking to the teller takes $(@bind walk Slider([0.0, 0.25, 0.5, 1.0]; default = 0.5, show_value = true)) minutes"

# ╔═╡ ae13efa7-de80-4732-a250-24a191400e1b
md"""
The careful bank never has more than two customers with a teller. The old rule manages three, and with a walk of one minute even four.

But look at a quarter of a minute: there the old rule gets everything right. That is luck. On this morning, nobody happens to arrive during those 15 seconds. A bug that comes and goes when you change a number a little is a good sign that something depends on the exact order of events.

## 5. Why nobody notices

How often does this bug appear? Here are 500 made-up banks of 20 customers in each row. The numbers are the share in which at least one customer starts at the wrong time:
"""

# ╔═╡ 2dd22b25-23af-4223-9193-3d757c968e24
md"""
- With whole minutes, two things often happen in the same minute, and most of the banks go wrong.
- With random times such as 3.7182…, two events almost never have exactly the same time. **The bug is still there, and no test finds it.** It waits for the day when somebody uses real data, rounded to minutes.
- With a walk, there is a real gap, and the times don't have to be the same.

These are three ways to find such a bug:

1. **Test with whole numbers,** so that things happen at the same time. It is the opposite of what feels realistic, and that is why it works.
2. **Check what must always be true.** With `@assert bank.free >= 0` as its second line, `start` stops with an error at minute 6, instead of giving a wrong answer at the end.
3. **Compare with something else:** numbers worked out by hand, or a second model written in another way. The table above does that. It compares each bank with one that is written with processes.

## 6. Events or processes?

The process of lesson 3 never had this bug. `@with_resource` hands a teller straight to the next customer, so the gap doesn't exist.

Processes are also easier to extend. Suppose that every customer first **fills in a form**, which takes some time, and joins the queue only after that.

### Exercise 5: a form first

Change the process. The customers fill in the form by themselves, so they don't need a teller for it.
"""

# ╔═╡ 07aba568-d8dc-44ac-afec-8266489958a7
@process my_customer(i, form, minutes, tellers, starts) begin
	@with_resource tellers begin
		starts[i] = current_time()
		work(minutes)
	end
end

# ╔═╡ de95fbbb-f20f-472d-9917-881a83d3afb0
check_form(my_customer)

# ╔═╡ 64f08499-da16-4b5b-84e6-c41f099a8ce1
solution(md"""
One line, before the customer asks for a teller:

```julia
@process my_customer(i, form, minutes, tellers, starts) begin
	work(form)
	@with_resource tellers begin
		starts[i] = current_time()
		work(minutes)
	end
end
```
""")

# ╔═╡ 89cd3e85-cc1b-48ec-b882-01682ee40439
md"""
With events, the arrival has to be cut in two. The bank needs a field for the form, and a fourth event, which does what `arrive` did before:

```julia
@event arrive(bank, i) begin
	# schedule the next arrival, as before
	@schedule in bank.form join_queue(bank, i)
end

@event join_queue(bank, i) begin
	# go to a teller or into the queue, as before
end
```

| | Events | Processes |
|:--|:--|:--|
| You describe | what can happen | what a customer goes through |
| A customer's story | is spread over several events | is in one place |
| Shared things and queues | you look after them yourself | a `Resource` does it |
| Cost for the computer | a function call | a task, which takes more time and memory |
| Good for | arrivals, breakdowns, closing time; very large models | customers, patients, ships |

In EventLoom you can use both in the same model, and most models do. Often an event brings in the customers, and each customer is a process.

## 7. Three common mistakes

**Calling an event instead of scheduling it.** This line does nothing at all, and there is no error:
"""

# ╔═╡ 3d4e2b04-8a60-40ba-b3c6-a5960d357f7f
bus(1)

# ╔═╡ c17d38f6-c2c3-4797-8860-6e9da829c888
md"""
It only *makes* an event. Without `@schedule`, it never gets on the list. If a part of a model seems to be missing, look for this first.

**Forgetting to schedule the next one.** If `arrive` doesn't schedule the next arrival, the run ends after one customer, again without an error. So always look at how many customers a run has served.

**Counting on the order of events at the same time.** If you put all seven arrivals on the list before the run starts, the old bank gives the right numbers for them. C5's arrival then comes before C1's leaving, and C5 joins the queue. The bug is still there. A model shouldn't be right only because of the order in which you happened to write things down.

## Summary

- An event is a moment. It changes the state, schedules other events, and takes no time.
- **The state has to be true after every event**, as another event can come next. Take a thing as soon as it is promised.
- Bugs with events at the same time give wrong answers without an error. Look for them with whole numbers, with `@assert`, and by comparing two models.
- Use a process for something with a story, and an event for something that just happens.

## If you want more

1. Add `@assert bank.free >= 0` to a copy of `start`, and run the seven customers. What does the error tell you? Would the same check have helped if there were always three tellers and only two of them in use?
2. Write the bank with the form in events, by filling in the outline above. How do you check it?
3. The bank closes at minute 8: whoever comes later is sent away, and whoever is inside is still served. Do it with events and with processes. Which one is easier this time?
4. Is the careful bank fair? Suppose that C1 leaves and C5 arrives in the same minute, and nobody is in the queue. Does the order of the two events matter now?

**Next:** lesson 6 goes further with processes and resources: urgent patients, jobs that need two machines, and two processes that wait for each other for ever.
"""

# ╔═╡ 5532115c-3a7c-4529-937b-39c4c87ce7f6
@event leave(bank, i) begin
	bank.free += 1
	if !isempty(bank.queue)
		next = popfirst!(bank.queue)
		@schedule in bank.walk start(bank, next)
	end
end

# ╔═╡ 9f248623-c65b-4453-bab5-b1b47742dbe7
@event start(bank, i) begin
	bank.free -= 1
	bank.starts[i] = current_time()
	@schedule in bank.services[i] leave(bank, i)
end

# ╔═╡ c0cd4a1e-6497-482c-adfb-7b2c6b7d0b19
check_arrive(my_arrive, start)

# ╔═╡ e11a744f-bef5-4033-9b92-57874774b863
check_leave(my_leave, start)

# ╔═╡ d76b8f56-83a3-4c9c-85da-e2bafd27d30d
@event arrive(bank, i) begin
	if i < length(bank.arrivals)
		@schedule at bank.arrivals[i + 1] arrive(bank, i + 1)
	end
	if bank.free > 0
		@schedule in bank.walk start(bank, i)
	else
		push!(bank.queue, i)
	end
end

# ╔═╡ f85edaa6-4b70-4ffa-b3a7-1a6e041906a9
run_bank(arrive, arrivals[1:4], services[1:4]).starts

# ╔═╡ 66ec24b5-1dfa-4816-ab6a-988799c2f2f3
seven = run_bank(arrive, arrivals, services)

# ╔═╡ e30c4183-732b-4fa7-b8cd-569925424176
timeline_chart(arrivals, seven.starts, services; title = "The bank with events.")

# ╔═╡ fe4b7e91-5e69-4e07-a8f6-0624a4167ca6
@event careful_leave(bank, i) begin
	if isempty(bank.queue)
		bank.free += 1
	else
		next = popfirst!(bank.queue)
		@schedule in bank.walk careful_start(bank, next)
	end
end

# ╔═╡ a604351a-4cfc-42ad-9639-c387e7520d90
@event careful_start(bank, i) begin
	bank.starts[i] = current_time()
	@schedule in bank.services[i] careful_leave(bank, i)
end

# ╔═╡ 64805f10-2b0e-44a8-b54a-0e51a768d73a
@event careful_arrive(bank, i) begin
	if i < length(bank.arrivals)
		@schedule at bank.arrivals[i + 1] careful_arrive(bank, i + 1)
	end
	if bank.free > 0
		bank.free -= 1            # promised, so no longer free
		@schedule in bank.walk careful_start(bank, i)
	else
		push!(bank.queue, i)
	end
end

# ╔═╡ 26e795ea-70cd-469d-b497-8f67d0a5c30e
run_bank(careful_arrive, arrivals, services).starts

# ╔═╡ e804b3bb-fbd8-4281-bf56-bb36bbc3bd2a
@event my_careful_leave(bank, i) begin
	bank.free += 1
	if !isempty(bank.queue)
		next = popfirst!(bank.queue)
		@schedule in bank.walk careful_start(bank, next)
	end
end

# ╔═╡ e4914946-2215-4564-aafa-bcffc4b3be70
check_careful_leave(my_careful_leave, careful_start)

# ╔═╡ a02a0d19-7809-416a-b303-783a4063ac3b
@process bank_customer(i, minutes, walk, tellers, starts) begin
	@with_resource tellers begin
		work(walk)
		starts[i] = current_time()
		work(minutes)
	end
end

# ╔═╡ 4237754f-097a-42e6-84cd-0dd5fa455e76
"When the customers start in a bank with processes, as in lesson 3."
function process_bank(arrivals, services; walk = 0)
	tellers = Resource(2, "tellers")
	starts = zeros(length(arrivals))
	@simulation begin
		for i in eachindex(arrivals)
			@schedule at arrivals[i] bank_customer(i, services[i], walk, tellers, starts)
		end
		start_simulation()
	end
	return starts
end

# ╔═╡ 333ea4f3-cf20-4901-8253-88170f18a980
"A number without needless decimals."
short(x) = string(isinteger(x) ? Int(x) : round(x; digits = 2))

# ╔═╡ a9b976b5-3ae6-4c74-ba48-b1d82e872514
"The most customers who are with a teller at the same time."
most_at_once(bank) = maximum(bank.starts) do time
	count(i -> bank.starts[i] <= time < bank.starts[i] + bank.services[i], eachindex(bank.starts))
end

# ╔═╡ ff3991e5-7e22-478b-a4b5-caea05ab907d
"Put the starts of a bank with events beside those of lesson 3."
function compare(bank, right)
	mean_wait(starts) = short(sum(starts .- bank.arrivals) / length(starts))
	rows = ["| C$i | $(short(bank.starts[i])) | $(short(right[i])) |\n" for i in eachindex(right)]
	Markdown.parse("| Starts | Events | Lesson 3 |\n|:--|--:|--:|\n" * join(rows) *
		"| **Mean wait** | $(mean_wait(bank.starts)) | $(mean_wait(right)) |\n")
end

# ╔═╡ 070cda28-436a-45a9-9bdf-7cc37e05a123
compare(seven, process_bank(arrivals, services))

# ╔═╡ bf5482a4-61de-4415-bb4b-e814d8c102a2
begin
	# The three events again, and each one writes down what it did
	@event watched_arrive(bank, i, log) begin
		if i < length(bank.arrivals)
			@schedule at bank.arrivals[i + 1] watched_arrive(bank, i + 1, log)
		end
		if bank.free > 0
			@schedule in bank.walk watched_start(bank, i, log)
		else
			push!(bank.queue, i)
		end
		push!(log, (current_time(), "C$i arrives", bank.free, copy(bank.queue)))
	end

	@event watched_start(bank, i, log) begin
		bank.free -= 1
		bank.starts[i] = current_time()
		@schedule in bank.services[i] watched_leave(bank, i, log)
		push!(log, (current_time(), "C$i starts", bank.free, copy(bank.queue)))
	end

	@event watched_leave(bank, i, log) begin
		bank.free += 1
		if !isempty(bank.queue)
			next = popfirst!(bank.queue)
			@schedule in bank.walk watched_start(bank, next, log)
		end
		push!(log, (current_time(), "C$i leaves", bank.free, copy(bank.queue)))
	end
end;

# ╔═╡ ff8a61ac-640d-4a33-9656-5c3d85da212a
"Everything that happens in the bank with the bug."
function watch_bank(arrivals, services)
	log = []
	bank = Bank(; arrivals, services)
	@simulation begin
		@schedule at arrivals[1] watched_arrive(bank, 1, log)
		start_simulation()
	end
	return log
end

# ╔═╡ 374720b1-f258-46d6-af02-450145414016
"Show what happens up to a minute."
function show_log(arrivals, services, minute)
	rows = ["| $(short(time)) | $what | $(replace(string(free), "-" => "−")) | $(join(("C$i" for i in queue), ", ")) |\n"
	        for (time, what, free, queue) in watch_bank(arrivals, services) if time <= minute]
	Markdown.parse("| Minute | What happens | Free tellers | Queue |\n|--:|:--|--:|:--|\n" * join(rows))
end

# ╔═╡ 53f98cdd-68ad-4ea2-a082-769f808f4bab
solution(ExperimentalLayout.vbox([md"""
- C5's arrival was scheduled at minute 4, when C4 arrived. So it is on the list already when C1 leaves.
- **C1 leaves.** One teller is free. C4 is first in the queue, so C4's start goes on the list, **behind** C5's arrival.
- **C5 arrives**, and sees one free teller. So C5's start goes on the list too.
- **C4 starts**, and takes the teller. None is free.
- **C5 starts**, and takes the same teller. Now −1 tellers are free.

```julia
my_minute_six = ["C1 leaves", "C5 arrives", "C4 starts", "C5 starts"]
```

This is what the bank did up to then. The last two columns show how things were after each event:
""", show_log(arrivals, services, 6)]))

# ╔═╡ eac660d7-1ec1-45cc-885a-aa42d6df5f18
"Show both banks when customers have to walk to the teller."
function show_walk(arrivals, services, walk)
	old = run_bank(arrive, arrivals, services; walk)
	careful = run_bank(careful_arrive, arrivals, services; walk)
	rows = ["| C$i | $(short(old.starts[i])) | $(short(careful.starts[i])) |\n" for i in eachindex(arrivals)]
	Markdown.parse("| Starts | Old rule | Careful |\n|:--|--:|--:|\n" * join(rows) *
		"| **Most with a teller at once** | $(most_at_once(old)) | $(most_at_once(careful)) |\n")
end

# ╔═╡ a8a9edcf-e232-465c-8f80-06c21fb23910
show_walk(arrivals, services, walk)

# ╔═╡ 2492cdbd-6640-43a9-bb93-3bca36a308cd
"How many of 500 random banks differ from the one with processes, in percent."
function failure_table(banks = 500, customers = 20)
	whole(low, high) = rand(low:high, customers)
	any_time(low, high) = low .+ (high - low) .* rand(customers)
	percent(first_event, times, walk) = round(Int, 100 / banks * count(1:banks) do _
		arrivals, services = cumsum(times(0, 8)), times(2, 10)
		!(run_bank(first_event, arrivals, services; walk).starts ≈ process_bank(arrivals, services; walk))
	end)
	rows = [("Whole minutes", whole, 0), ("Any time", any_time, 0), ("Any time, and half a minute to walk", any_time, 0.5)]
	Markdown.parse("| Times | Old rule | Careful |\n|:--|--:|--:|\n" *
		join("| $name | $(percent(arrive, times, walk))% | $(percent(careful_arrive, times, walk))% |\n"
		     for (name, times, walk) in rows))
end

# ╔═╡ d341e857-e06d-4131-bc72-054865c38546
failure_table()

# ╔═╡ Cell order:
# ╟─c0d7ca66-0e08-4fc4-966c-defb2caafa07
# ╟─de47d14d-4b35-44b9-b489-bd89a1db6934
# ╟─768cebd7-7c29-4bda-8441-a1c180211190
# ╠═f63292a3-5cfb-4866-938b-d67ac257e7d5
# ╠═9d39d066-1330-4d7d-b9be-7330b39b887b
# ╟─b1d8eb23-280e-4e4b-84d0-9bf359e1d024
# ╠═a7e46d16-87cd-4d8c-9d4f-372e4e1a4d29
# ╟─b87e54b0-eb7b-4366-8c11-a8d2e08704ec
# ╠═9f248623-c65b-4453-bab5-b1b47742dbe7
# ╟─c2474717-ad68-4f68-a6d1-cf5b6514667b
# ╠═a2100cee-d29e-41df-af05-183bd827f10d
# ╟─c0cd4a1e-6497-482c-adfb-7b2c6b7d0b19
# ╟─84809000-e456-43a2-8d8e-daaaff4f176f
# ╟─3e88110a-1798-476b-b902-eda970002491
# ╠═114c5cfb-3119-4575-86f3-cbf301249aa4
# ╟─e11a744f-bef5-4033-9b92-57874774b863
# ╟─8384368a-59ea-4266-8253-283730e345ee
# ╟─4c420593-6996-474a-b736-b17d22f1ba21
# ╠═e1ea4f32-a645-4b9a-96b0-92e68e427770
# ╠═7a91ebd2-15da-454d-9ec0-fb535164e064
# ╟─f9e4dc8b-a79f-401c-a095-ff2a1c408d60
# ╠═f85edaa6-4b70-4ffa-b3a7-1a6e041906a9
# ╟─711865f9-5a3c-45ac-ac95-e68a3ed71302
# ╠═66ec24b5-1dfa-4816-ab6a-988799c2f2f3
# ╟─070cda28-436a-45a9-9bdf-7cc37e05a123
# ╟─e30c4183-732b-4fa7-b8cd-569925424176
# ╟─42e96147-e71d-4039-a524-e0da4843df99
# ╠═2bdd3680-542a-4758-97cb-9d23081891c6
# ╟─a5eecf48-b6d4-4b40-b64c-09ed682a59d0
# ╟─53f98cdd-68ad-4ea2-a082-769f808f4bab
# ╟─45d5a69b-4a1d-4d21-9167-8b0f60591141
# ╠═a604351a-4cfc-42ad-9639-c387e7520d90
# ╠═64805f10-2b0e-44a8-b54a-0e51a768d73a
# ╟─ceedf490-e16a-42d0-bf4e-02a7b1981b4d
# ╠═e804b3bb-fbd8-4281-bf56-bb36bbc3bd2a
# ╟─e4914946-2215-4564-aafa-bcffc4b3be70
# ╟─6b96711b-3bfc-4f27-92ca-46675d73881f
# ╟─41d9b427-9ee5-46a9-9dab-4cc8f13c921d
# ╠═26e795ea-70cd-469d-b497-8f67d0a5c30e
# ╟─f1172c06-5220-4c75-b720-6d5b438dcfe8
# ╟─e8e04d72-b179-48ba-b4ee-3e820980e213
# ╟─a8a9edcf-e232-465c-8f80-06c21fb23910
# ╟─ae13efa7-de80-4732-a250-24a191400e1b
# ╟─d341e857-e06d-4131-bc72-054865c38546
# ╟─2dd22b25-23af-4223-9193-3d757c968e24
# ╠═07aba568-d8dc-44ac-afec-8266489958a7
# ╟─de95fbbb-f20f-472d-9917-881a83d3afb0
# ╟─64f08499-da16-4b5b-84e6-c41f099a8ce1
# ╟─89cd3e85-cc1b-48ec-b882-01682ee40439
# ╠═3d4e2b04-8a60-40ba-b3c6-a5960d357f7f
# ╟─c17d38f6-c2c3-4797-8860-6e9da829c888
# ╟─4799438b-0356-4069-8f22-46c511ce3979
# ╟─d76b8f56-83a3-4c9c-85da-e2bafd27d30d
# ╟─5532115c-3a7c-4529-937b-39c4c87ce7f6
# ╟─fe4b7e91-5e69-4e07-a8f6-0624a4167ca6
# ╟─a02a0d19-7809-416a-b303-783a4063ac3b
# ╟─4237754f-097a-42e6-84cd-0dd5fa455e76
# ╟─333ea4f3-cf20-4901-8253-88170f18a980
# ╟─a9b976b5-3ae6-4c74-ba48-b1d82e872514
# ╟─ff3991e5-7e22-478b-a4b5-caea05ab907d
# ╟─bf5482a4-61de-4415-bb4b-e814d8c102a2
# ╟─ff8a61ac-640d-4a33-9656-5c3d85da212a
# ╟─374720b1-f258-46d6-af02-450145414016
# ╟─eac660d7-1ec1-45cc-885a-aa42d6df5f18
# ╟─2492cdbd-6640-43a9-bb93-3bca36a308cd
