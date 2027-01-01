### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Random arrivals, and customers who give up"
#> description = "Lesson 7 of Simulation with EventLoom: random times, a lunch hour, lost customers, and what they cost"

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

# ╔═╡ dcada5de-ebbe-4b19-b0a4-eebea6588a2d
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: Button, ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "07-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 4968c5fc-691c-47ab-9852-8af664130ee5
md"""
# Random arrivals, and customers who give up

*Simulation with EventLoom, lesson 7 of 12. About an hour.*

At lunchtime, a bank gets so busy that customers turn around and leave. **Is it cheaper to lose them, or to pay another teller?**

Until now, every customer came with a timetable. Real customers don't, and you will see that this alone makes them wait. By the end you will be able to:

- draw random times between arrivals;
- let more customers come at some hours than at others;
- let customers give up, and count them;
- compare ways to staff a bank by what they cost.

**Before you start:** do lesson 3, and lesson 6 for priorities.
"""

# ╔═╡ 39190d2e-ea25-4223-81d3-2188be337a7d
TableOfContents(title = "Lesson 7")

# ╔═╡ b75f5489-cb32-4307-a187-63494a54e44f
md"""
## 1. What "random" does to a queue

Suppose that a customer comes **every 5 minutes on average**. That can mean very different things. Each row is an hour, and each dot is an arrival:
"""

# ╔═╡ d6aa3037-bc49-4d8f-b4df-6c7a06ab1290
md"""
The random customers don't know about each other. So sometimes three come almost together, and then nobody for a quarter of an hour. That isn't a special kind of bad luck. It is what "independent of each other" looks like.

The times between such arrivals have an **exponential distribution**. Most of them are short, and a few are very long: 63% are shorter than the mean. This gives one with a mean of 1:
"""

# ╔═╡ 656adc0f-e981-4555-bcf8-55bc9bfa0db0
-log(1 - rand())

# ╔═╡ d0c2e8c2-6bd5-4e19-a4ad-5e44991b61d6
md"""
Run the cell a few times. `rand()` is a random number from 0 up to 1, and `log` is the natural logarithm. (With `1 - rand()`, it never has to take the logarithm of 0.)

### Exercise 1: a random gap

This function always returns the mean, like a timetable. Make it return a random time from an exponential distribution with **any** mean.
"""

# ╔═╡ ae1ea515-ceae-40a5-8023-d73b6c6f2535
my_gap(mean) = mean

# ╔═╡ 7321a4c6-8c0e-4eed-afa6-4814c36ba662
check_gap(my_gap)

# ╔═╡ 04500056-2b93-4a8e-9f49-350d6f4d072b
solution(md"""
A mean of 5 instead of 1 makes every time five times as long:

```julia
my_gap(mean) = -mean * log(1 - rand())
```
""")

# ╔═╡ 57c83d1f-1c4c-466c-b0eb-aa4d8afe8ffd
md"""
### Does it matter?

One teller, a customer every 5 minutes on average, and 4 minutes of service on average. So the teller is busy for 80% of the time, and has some time to spare. The lesson's own copy of your function is called `random_gap`.

**Predict first:** how long do customers wait on average,

- if both times are always the same;
- if the arrivals are random;
- if the arrivals **and** the service times are random?
"""

# ╔═╡ 5fb530e6-fed0-4999-9142-98c063fe27c4
md"Minutes of service on average: $(@bind service Slider([2.0, 3.0, 4.0, 4.5]; default = 4.0, show_value = true))"

# ╔═╡ 7eeaf562-a8b4-4182-92da-3d6e2b04922d
md"""
With a timetable, nobody ever waits. With the same averages and random times, customers wait about 8 minutes, or about 16. **The waiting comes from the irregularity, and not from too much work.** When five customers come at once, a queue builds up. When nobody comes, the teller can't work ahead for later. The time is lost.

Move the slider, and watch the last row. From 80% to 90% busy, the wait more than doubles. That is why a teller who is busy "only" 90% of the time has angry customers.

## 2. The hour of the day

This is our bank. It is open for 8 hours, from 9 to 5, and lunchtime is from 12 to 2. For each hour, there is a mean time between customers:
"""

# ╔═╡ 601d9f1f-38a8-4fea-8570-cdd3c18edd46
day_gaps = [20, 10, 6, 1.5, 1.5, 6, 10, 20];

# ╔═╡ 139285cd-75f6-445e-9a5f-e93c454b27f2
md"""
So about 3 customers come in the first hour, and about 40 in each of the two hours around lunch.

When does the next one come? The obvious way is to look up the mean of the current hour, and add a random gap. But suppose that it is 11:50 in a quiet place, where a customer comes once an hour, and the gap is 70 minutes. Then the next one would come at 1 o'clock. The bank would sleep through half of the rush, only because the gap was drawn before it began.

The repair is short: if the gap reaches **beyond the end of the hour**, forget it, go to the end of the hour, and draw again with the mean of the next one. You can do that because random arrivals have no memory. How long nobody has come says nothing about when the next one comes.

### Exercise 2: the next arrival

`time` is in minutes since the bank opened. The hours count from 1, so hour number `hour` ends at `60 * hour`. After the last hour, the function returns `Inf`, for "never". Add the repair.
"""

# ╔═╡ 728cffe2-7116-495a-b20c-233aa0d3db73
solution(md"""
The function can call itself, with the end of the hour as the new time:

```julia
function my_next_arrival(time, gaps)
	hour = floor(Int, time / 60) + 1
	if hour > length(gaps)
		return Inf
	end
	next = time + random_gap(gaps[hour])
	if next >= 60 * hour
		return my_next_arrival(60 * hour, gaps)
	end
	return next
end
```
""")

# ╔═╡ cd2ba7c3-d13d-4bbe-92b9-3a2e8a80f123
md"""
Here are both ways in a village, where almost nobody comes outside lunchtime. The table has the customers in each hour, as the mean of 2,000 days:
"""

# ╔═╡ ecbce09c-c3bd-416d-a23a-c60b4ead8102
village_gaps = [60, 60, 30, 1.5, 1.5, 30, 60, 60];

# ╔═╡ 9e0fba74-0c39-414e-9c1f-404b56ab36c4
md"""
The obvious way loses about half of the customers in the first hour of the rush. It would also tell you that the bank has enough tellers.

## 3. A day at the bank

Now everything comes together. One process opens the doors, and lets the customers in:
"""

# ╔═╡ b3a59c68-3a92-4668-ad63-f48d1763e089
md"""
It starts a new process for each customer. So the customers don't have to be known before the run, and the day may bring 100 of them or 140.

**What a customer does** is up to you. After waiting for some time, they lose patience and leave. `@with_resource` can do that:

```julia
served = @with_resource tellers patience=5 begin
	...
	true
end
```

If a teller comes free within 5 minutes, the code inside runs, and `served` is its last value, here `true`. If not, the customer leaves the queue, the code inside is skipped, and `served` is `nothing`. You can ask for that with `isnothing(served)`.

### Exercise 3: a customer who gives up

This one waits for ever. Give them their `patience`. If they give up, write down when, with `push!(lost, current_time())`.
"""

# ╔═╡ bc99219f-cad7-44e0-9521-63d4ce6aea7b
@process my_customer(minutes, patience, tellers, lost) begin
	@with_resource tellers begin
		work(minutes)
	end
end

# ╔═╡ e460c2ee-e260-48da-81ab-8df03ebf49a6
check_customer(my_customer)

# ╔═╡ 80c7e357-c08a-4583-8cc0-0dabc245c346
solution(md"""
```julia
@process my_customer(minutes, patience, tellers, lost) begin
	served = @with_resource tellers patience=patience begin
		work(minutes)
		true
	end
	if isnothing(served)
		push!(lost, current_time())
	end
end
```
""")

# ╔═╡ 235be0d4-4230-438c-9fa6-2da53fdf444e
md"""
In our bank, a visit takes 3 minutes on average, and customers wait for 5 minutes at most. This function runs one day. (`lunch_tellers` comes in part 5.)
"""

# ╔═╡ 129783ec-3b7b-48f3-9997-9656b4763ee4
md"""
Tellers: $(@bind n_tellers Slider(1:4; default = 2, show_value = true)) $(@bind another_day Button("Another day"))
"""

# ╔═╡ 8fc025d9-ddfd-4d6d-ac97-8bb32d7de2c1
md"""
Press the button a few times. No two days are alike, and a single day tells you little. From here on, all numbers are the means of 400 days.

This is how the queue grows and shrinks over the day, **if nobody ever gives up**:
"""

# ╔═╡ c1054222-420e-4cb8-ba5e-413a90e9d787
md"""
With two tellers, 40 customers of 3 minutes each are exactly as much as they can do in an hour. So any irregularity stays in the queue until the rush is over.

## 4. What does it cost?

With their patience of 5 minutes, this many customers leave without being served. About 118 come each day:
"""

# ╔═╡ 606e514c-508e-4ab6-b19b-2088b337ccc4
md"""
### Exercise 4: the cheapest bank

A teller costs **160 a day**. A customer who leaves costs the bank **10**. With how many tellers does it lose the least?
"""

# ╔═╡ 409f4195-4793-48d1-a993-e6c5c9774846
best_tellers = missing

# ╔═╡ 2b2ed141-f243-4fbc-bdc6-97e98e4e92da
check_best(best_tellers)

# ╔═╡ 8d93f13c-316e-49e0-a15d-bfe11a8196b1
solution(md"""
| Tellers | Pay | Lost customers | Together |
|--:|--:|--:|--:|
| 1 | 160 | about 45 × 10 = 450 | about 610 |
| 2 | 320 | about 13 × 10 = 130 | about **450** |
| 3 | 480 | about 2 × 10 = 20 | about 500 |
| 4 | 640 | almost 0 | about 640 |

```julia
best_tellers = 2
```

So it is right for this bank to lose some customers. A bank that never loses one pays people to stand around.
""")

# ╔═╡ 8d9dcb14-374f-440a-9ff7-c84369bad991
md"""
## 5. A teller only at lunchtime

Nearly all of the customers are lost between 12 and 2. So why pay somebody for the whole day? Another teller could come only for these two hours, for 40.

A `Resource` has the same number of units all day. But there is a trick: if the teller belongs to the bank all day, something else can **keep them busy** while they aren't there. An absence is a process that takes a teller, like a customer who stays for hours.

### Exercise 5: an absence

This process lets the time pass until `until`, but it doesn't take a teller. Let it take one. A teller whose lunchtime is over leaves before the next customer is served, so the absence should have a **priority** of 1.
"""

# ╔═╡ 576c30ac-a088-4e93-8e64-4a5769d7aa02
@process my_absence(until, tellers) begin
	work(until - current_time())
end

# ╔═╡ 5bb7a2b8-9857-42b0-9341-262e9aaa12a0
check_absence(my_absence)

# ╔═╡ 934c7308-b6d7-45cb-83db-2a760abf631d
solution(md"""
```julia
@process my_absence(until, tellers) begin
	@with_resource tellers priority=1 begin
		work(until - current_time())
	end
end
```

If all tellers are busy at 2 o'clock, the absence starts a little later. It still ends on time, as the length is worked out only when it has a teller.
""")

# ╔═╡ 87cab676-d318-4cf4-b75e-74e6a9e0b231
md"""
Now you can compare them all. What is a customer worth? Change it, and see how the answer changes. The cheapest is in bold:
"""

# ╔═╡ 2399a5c6-09ed-4da9-b550-a5e21a07b6c7
md"A lost customer costs $(@bind value Slider([2, 5, 10, 20, 50]; default = 10, show_value = true))"

# ╔═╡ 9d3660b3-6529-4a67-b7e8-dc204b6adb19
md"""
With one teller all day and two more at lunchtime, there are three when it matters, for less money than two all day. **It isn't only how many people work there, but when.** You can only see that if the model has a lunch hour.

The simulation can't tell you what a customer is worth. But it tells you when the answer matters, and when it doesn't.

## 6. Three common mistakes

**Looking only at those who were served.** With one teller, the customers who are served wait less than 2 minutes on average. That sounds excellent. But more than a third of all customers leave, and they aren't in that number: they waited 5 minutes for nothing. When customers can give up, always give both numbers.

**Using the mean of the whole day.** 118 customers in 8 hours are one every 4.1 minutes. Here is the same bank with two tellers, with a lunch hour and with that one mean for the whole day:
"""

# ╔═╡ 83401343-5306-4e83-9d17-277b4d47da1d
md"""
The same number of customers come, and nearly all of the problem is gone. So a model without the lunch hour says that everything is fine.

**Taking the exponential distribution for everything.** It is right for people who arrive independently of each other. It is often wrong for how long something takes, as it says that very short times are the most common. If you have measured real service times, look at them first. We use it here to keep things simple.

## Summary

- Random arrivals make queues, even if there is time to spare on average. The busier the tellers, the worse it gets.
- Times between independent arrivals have an exponential distribution: `-mean * log(1 - rand())`.
- If the mean changes with the hour, a gap that reaches beyond the hour is drawn again from its end.
- `patience=5` lets a process give up. Count those who do.
- To compare choices, put everything into one number, such as money. Say what you assumed, and try other values.

## If you want more

1. Not everybody is equally patient. Give each customer a random patience with a mean of 5 minutes. Does the bank lose more customers, or fewer?
2. Some customers see a long queue and don't even join it. `length(tellers.queue)` may not be what you need, so look up `queue_length` in the EventLoom manual, and let a customer leave at once if more than 4 people are waiting.
3. What if the lunch tellers come at 11:45 already, and not at 12? Is it worth the 5 more that it costs for each of them?
4. The service times are random here. Make every visit exactly 3 minutes long, and compare the lost customers.

**Next:** all of these numbers came from random days. How sure can you be that two tellers are better than three? Lesson 8 shows how to give a result together with its uncertainty.
"""

# ╔═╡ 77cd1122-3e8d-4df8-b0ac-67cb6e2e338f
"A random time from an exponential distribution."
random_gap(mean) = -mean * log(1 - rand())

# ╔═╡ e21b29ae-9532-4851-bd75-6638b2721966
function my_next_arrival(time, gaps)
	hour = floor(Int, time / 60) + 1
	if hour > length(gaps)
		return Inf
	end
	next = time + random_gap(gaps[hour])
	# your code goes here
	return next
end

# ╔═╡ b3812456-0195-468c-992c-d03d65342bbd
check_next_arrival(my_next_arrival)

# ╔═╡ c852731c-30a2-4b33-afb7-bb1c1cf05116
"When the next customer comes, if each hour has its own mean time between them."
function next_arrival(time, gaps)
	hour = floor(Int, time / 60) + 1
	hour > length(gaps) && return Inf
	next = time + random_gap(gaps[hour])
	next < 60 * hour ? next : next_arrival(60 * hour, gaps)
end

# ╔═╡ a75a99fc-0202-42d8-aed2-505670dc707f
"The same, without the repair at the end of the hour."
function careless_arrival(time, gaps)
	hour = floor(Int, time / 60) + 1
	hour > length(gaps) ? Inf : time + random_gap(gaps[hour])
end

# ╔═╡ 24983c6d-fba8-4dd0-bcc8-38f1c02c79f5
@process customer(minutes, patience, tellers, lost) begin
	served = @with_resource tellers patience=patience begin
		work(minutes)
		true
	end
	if isnothing(served)
		push!(lost, current_time())
	end
end

# ╔═╡ 712d1ea7-cf3c-4a55-a900-1f7e159e05f0
@process open_doors(gaps, service, patience, tellers, lost) begin
	while true
		next = next_arrival(current_time(), gaps)
		if next == Inf
			break
		end
		work(next - current_time())
		@schedule now customer(random_gap(service), patience, tellers, lost)
	end
end

# ╔═╡ 1e5740ca-a0cf-45df-bfa9-12205f7b6f84
@process absence(until, tellers) begin
	@with_resource tellers priority=1 begin
		work(until - current_time())
	end
end

# ╔═╡ b11a2466-50bb-49fc-94e0-d612ca908c3d
function run_day(; tellers = 2, lunch_tellers = 0, patience = 5, gaps = day_gaps, service = 3)
	desk = Resource(tellers + lunch_tellers, "tellers")
	lost = Float64[]
	@simulation begin
		for i in 1:lunch_tellers
			@schedule at 0 absence(180, desk)           # not there from 9 to 12,
			@schedule at 300 absence(480, desk)         # and from 2 to 5
		end
		@schedule at 0 open_doors(gaps, service, patience, desk, lost)
		start_simulation()
	end
	served = desk.wait.stats.n - 2 * lunch_tellers      # an absence isn't a customer
	return (; served, lost = length(lost), desk)
end

# ╔═╡ 910b3a84-624c-43da-8d11-83734af5e85e
"A number for a table."
rounded(x, digits = 1) = string(round(x; digits))

# ╔═╡ 9caaf1cc-57dc-43c4-96a5-54c2eca0d1ed
"An hour with a timetable, and some with random arrivals."
function show_hours_of_arrivals()
	function random_hour()
		times = [random_gap(5)]
		while last(times) < 60
			push!(times, last(times) + random_gap(5))
		end
		times[1:end-1]
	end
	rows = ["Timetable" => collect(2.5:5:60); ["Random $i" => random_hour() for i in 1:5]]
	dots_chart(rows, 60; x = "Minutes", caption = "Every row has 12 customers on average.")
end

# ╔═╡ 6dbdc48e-83bf-4b6b-988d-19f4027e4366
show_hours_of_arrivals()

# ╔═╡ 2f50109d-f2a2-4e3c-83e2-6fb6bfeb89b1
begin
	@process plain_customer(minutes, tellers) begin
		@with_resource tellers begin
			work(minutes)
		end
	end

	@process many_customers(gap, minutes, n, tellers) begin
		for i in 1:n
			work(gap())
			@schedule now plain_customer(minutes(), tellers)
		end
	end
end;

# ╔═╡ ba7e9ed6-0c6c-4d87-bbd0-5650f8794d54
"The mean wait of many customers with one teller. The gaps and the minutes of service are functions."
function long_run(gap, minutes; n = 100_000)
	teller = Resource(1, "teller"; history = false)
	@simulation begin
		@schedule at 0 many_customers(gap, minutes, n, teller)
		start_simulation()
	end
	teller.wait.stats.mean
end

# ╔═╡ 56513a19-96ad-4e56-a03c-b37de743b223
"Compare a timetable with random times."
function show_randomness(service)
	rows = [("Timetable", () -> 5.0, () -> service),
	        ("Random arrivals", () -> random_gap(5), () -> service),
	        ("Random arrivals and service", () -> random_gap(5), () -> random_gap(service))]
	Markdown.parse("The teller is busy for **$(round(Int, 20 * service))%** of the time. Each row is a run with 100,000 customers.\n\n" *
		"| | Mean wait in minutes |\n|:--|--:|\n" *
		join("| $name | $(rounded(long_run(gap, minutes))) |\n" for (name, gap, minutes) in rows))
end

# ╔═╡ 13bc5dfb-c6b3-4ce4-b9d3-13ec42e6734b
show_randomness(service)

# ╔═╡ 67c672e6-3ad6-4ec9-828d-b1dfee503957
"The mean number of arrivals in each hour."
function arrivals_by_hour(next, gaps; days = 2_000)
	counts = zeros(length(gaps))
	for day in 1:days
		time = next(0.0, gaps)
		while time < 60 * length(gaps)
			counts[floor(Int, time / 60) + 1] += 1
			time = next(time, gaps)
		end
	end
	counts / days
end

# ╔═╡ 78931afc-c233-4fdf-8a85-b9b0f8f7f45f
"Compare the obvious way with the right one."
function show_village(gaps)
	careless, right = arrivals_by_hour(careless_arrival, gaps), arrivals_by_hour(next_arrival, gaps)
	hour(i) = "$(mod1(8 + i, 12)) to $(mod1(9 + i, 12))"
	Markdown.parse("| Hour | Expected | The obvious way | With the repair |\n|:--|--:|--:|--:|\n" *
		join("| $(hour(i)) | $(rounded(60 / gaps[i])) | $(rounded(careless[i])) | $(rounded(right[i])) |\n" for i in eachindex(gaps)))
end

# ╔═╡ 6834541f-f11c-4d43-baf1-5864e7c19027
show_village(village_gaps)

# ╔═╡ 25b6eb6b-eeb6-4be1-bbf3-a7245739db83
"Show one random day."
function show_day(tellers, _)
	day = run_day(; tellers)
	Markdown.parse("On this day, **$(day.served + day.lost)** customers came, and **$(day.lost)** of them left without being served. " *
		"The longest queue was **$(Int(day.desk.queue_length.stats.max))**.")
end

# ╔═╡ fd552fb3-1b4e-444c-94a4-e1c285cf70f5
show_day(n_tellers, another_day)

# ╔═╡ e78b5c36-9f9d-456f-a192-dbdf933cd4f3
@event look(i, tellers, queue) begin
	queue[i] += tellers.queue_length[]
end

# ╔═╡ 248b8319-b3fe-40a2-9a5c-dee94ff8f00d
"The mean length of the queue at every fifth minute of the day, if nobody gives up."
function mean_queue(tellers; days = 400)
	times = 0:5:480
	queue = zeros(length(times))
	for day in 1:days
		desk = Resource(tellers, "tellers")
		@simulation begin
			for (i, time) in enumerate(times)
				@schedule at time look(i, desk, queue)
			end
			@schedule at 0 open_doors(day_gaps, 3, Inf, desk, Float64[])
			start_simulation()
		end
	end
	times / 60, queue / days
end

# ╔═╡ f771ebe5-53ac-4163-8ae7-1e8bc170716c
"Draw the queue over the day for two numbers of tellers."
queue_over_day(one, other) =
	line_chart(["$one tellers" => mean_queue(one), "$other tellers" => mean_queue(other)];
	           x = "Hours after opening (lunchtime is from 3 to 5)", y = "Customers in the queue")

# ╔═╡ 684b39aa-b4ce-40eb-8321-e7f136958986
queue_over_day(2, 3)

# ╔═╡ fa22c9f7-083a-4a21-aff3-26b5b59faf55
"The means of many days."
function mean_day(; days = 400, options...)
	lost = served = waited = 0.0
	for _ in 1:days
		day = run_day(; options...)
		lost += day.lost
		served += day.served
		waited += day.desk.wait.stats.mean * day.desk.wait.stats.n
	end
	(; lost = lost / days, served = served / days, wait = waited / served)
end

# ╔═╡ 44b3eb05-b3b5-4246-a574-b51f42126a5c
staff = [mean_day(; tellers) for tellers in 1:4];

# ╔═╡ 5b2547b6-4e3b-4570-87b5-0b4952018b64
part_time = mean_day(; tellers = 1, lunch_tellers = 2);

# ╔═╡ 193e511b-33d2-40bc-b466-28a551d4c9e9
"Show how many customers are lost with each number of tellers."
staff_table(staff) =
	Markdown.parse("| Tellers | Lost customers a day | Mean wait of those served |\n|--:|--:|--:|\n" *
		join("| $n | $(rounded(day.lost)) | $(rounded(day.wait)) |\n" for (n, day) in enumerate(staff)))

# ╔═╡ 6da2e75c-a7b6-4c70-837b-288af0e0c72c
staff_table(staff)

# ╔═╡ ba7b1fd6-c7d6-4fd2-baf8-d352d9a4a77a
"Compare what each way to staff the bank costs, if a lost customer costs `value`."
function show_costs(staff, value)
	rows = [[("$n all day", 160 * n, day.lost) for (n, day) in enumerate(staff)];
	        ("1 all day, 2 more at lunchtime", 160 + 2 * 40, part_time.lost)]
	costs = [pay + value * lost for (_, pay, lost) in rows]
	cheapest = argmin(costs)
	text(i) = i == cheapest ? "**$(round(Int, costs[i]))**" : string(round(Int, costs[i]))
	Markdown.parse("| Tellers | Pay | Lost customers | Cost a day |\n|:--|--:|--:|--:|\n" *
		join("| $name | $pay | $(rounded(lost)) | $(text(i)) |\n" for (i, (name, pay, lost)) in enumerate(rows)))
end

# ╔═╡ 4f20d6b2-14e8-49ae-9e84-76cf811667ca
show_costs(staff, value)

# ╔═╡ 9c3c9b37-bf49-49b8-932f-6242d1bf37de
"Compare a day with a lunch hour to one with a single mean."
function show_flat_day()
	arrivals = sum(60 ./ day_gaps)
	flat = mean_day(; tellers = 2, gaps = fill(480 / arrivals, 8))
	Markdown.parse("| | Customers a day | Lost |\n|:--|--:|--:|\n" *
		join("| $name | $(round(Int, day.served + day.lost)) | $(rounded(day.lost)) |\n"
		     for (name, day) in (("With a lunch hour", staff[2]), ("One mean for the whole day", flat))))
end

# ╔═╡ 42e20981-5c14-43bb-a6d2-daa452a971a7
show_flat_day()

# ╔═╡ Cell order:
# ╟─4968c5fc-691c-47ab-9852-8af664130ee5
# ╟─39190d2e-ea25-4223-81d3-2188be337a7d
# ╟─b75f5489-cb32-4307-a187-63494a54e44f
# ╟─6dbdc48e-83bf-4b6b-988d-19f4027e4366
# ╟─d6aa3037-bc49-4d8f-b4df-6c7a06ab1290
# ╠═656adc0f-e981-4555-bcf8-55bc9bfa0db0
# ╟─d0c2e8c2-6bd5-4e19-a4ad-5e44991b61d6
# ╠═ae1ea515-ceae-40a5-8023-d73b6c6f2535
# ╟─7321a4c6-8c0e-4eed-afa6-4814c36ba662
# ╟─04500056-2b93-4a8e-9f49-350d6f4d072b
# ╟─57c83d1f-1c4c-466c-b0eb-aa4d8afe8ffd
# ╟─5fb530e6-fed0-4999-9142-98c063fe27c4
# ╟─13bc5dfb-c6b3-4ce4-b9d3-13ec42e6734b
# ╟─7eeaf562-a8b4-4182-92da-3d6e2b04922d
# ╠═601d9f1f-38a8-4fea-8570-cdd3c18edd46
# ╟─139285cd-75f6-445e-9a5f-e93c454b27f2
# ╠═e21b29ae-9532-4851-bd75-6638b2721966
# ╟─b3812456-0195-468c-992c-d03d65342bbd
# ╟─728cffe2-7116-495a-b20c-233aa0d3db73
# ╟─cd2ba7c3-d13d-4bbe-92b9-3a2e8a80f123
# ╠═ecbce09c-c3bd-416d-a23a-c60b4ead8102
# ╟─6834541f-f11c-4d43-baf1-5864e7c19027
# ╟─9e0fba74-0c39-414e-9c1f-404b56ab36c4
# ╠═712d1ea7-cf3c-4a55-a900-1f7e159e05f0
# ╟─b3a59c68-3a92-4668-ad63-f48d1763e089
# ╠═bc99219f-cad7-44e0-9521-63d4ce6aea7b
# ╟─e460c2ee-e260-48da-81ab-8df03ebf49a6
# ╟─80c7e357-c08a-4583-8cc0-0dabc245c346
# ╟─235be0d4-4230-438c-9fa6-2da53fdf444e
# ╠═b11a2466-50bb-49fc-94e0-d612ca908c3d
# ╟─129783ec-3b7b-48f3-9997-9656b4763ee4
# ╟─fd552fb3-1b4e-444c-94a4-e1c285cf70f5
# ╟─8fc025d9-ddfd-4d6d-ac97-8bb32d7de2c1
# ╟─684b39aa-b4ce-40eb-8321-e7f136958986
# ╟─c1054222-420e-4cb8-ba5e-413a90e9d787
# ╟─6da2e75c-a7b6-4c70-837b-288af0e0c72c
# ╟─606e514c-508e-4ab6-b19b-2088b337ccc4
# ╠═409f4195-4793-48d1-a993-e6c5c9774846
# ╟─2b2ed141-f243-4fbc-bdc6-97e98e4e92da
# ╟─8d93f13c-316e-49e0-a15d-bfe11a8196b1
# ╟─8d9dcb14-374f-440a-9ff7-c84369bad991
# ╠═576c30ac-a088-4e93-8e64-4a5769d7aa02
# ╟─5bb7a2b8-9857-42b0-9341-262e9aaa12a0
# ╟─934c7308-b6d7-45cb-83db-2a760abf631d
# ╟─87cab676-d318-4cf4-b75e-74e6a9e0b231
# ╟─2399a5c6-09ed-4da9-b550-a5e21a07b6c7
# ╟─4f20d6b2-14e8-49ae-9e84-76cf811667ca
# ╟─9d3660b3-6529-4a67-b7e8-dc204b6adb19
# ╟─42e20981-5c14-43bb-a6d2-daa452a971a7
# ╟─83401343-5306-4e83-9d17-277b4d47da1d
# ╟─dcada5de-ebbe-4b19-b0a4-eebea6588a2d
# ╟─77cd1122-3e8d-4df8-b0ac-67cb6e2e338f
# ╟─c852731c-30a2-4b33-afb7-bb1c1cf05116
# ╟─a75a99fc-0202-42d8-aed2-505670dc707f
# ╟─24983c6d-fba8-4dd0-bcc8-38f1c02c79f5
# ╟─1e5740ca-a0cf-45df-bfa9-12205f7b6f84
# ╟─910b3a84-624c-43da-8d11-83734af5e85e
# ╟─9caaf1cc-57dc-43c4-96a5-54c2eca0d1ed
# ╟─2f50109d-f2a2-4e3c-83e2-6fb6bfeb89b1
# ╟─ba7e9ed6-0c6c-4d87-bbd0-5650f8794d54
# ╟─56513a19-96ad-4e56-a03c-b37de743b223
# ╟─67c672e6-3ad6-4ec9-828d-b1dfee503957
# ╟─78931afc-c233-4fdf-8a85-b9b0f8f7f45f
# ╟─25b6eb6b-eeb6-4be1-bbf3-a7245739db83
# ╟─e78b5c36-9f9d-456f-a192-dbdf933cd4f3
# ╟─248b8319-b3fe-40a2-9a5c-dee94ff8f00d
# ╟─f771ebe5-53ac-4163-8ae7-1e8bc170716c
# ╟─fa22c9f7-083a-4a21-aff3-26b5b59faf55
# ╟─44b3eb05-b3b5-4246-a574-b51f42126a5c
# ╟─5b2547b6-4e3b-4570-87b5-0b4952018b64
# ╟─193e511b-33d2-40bc-b466-28a551d4c9e9
# ╟─ba7b1fd6-c7d6-4fd2-baf8-d352d9a4a77a
# ╟─9c3c9b37-bf49-49b8-932f-6242d1bf37de
