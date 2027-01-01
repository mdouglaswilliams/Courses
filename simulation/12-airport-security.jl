### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Project: airport security"
#> description = "Lesson 12 of Simulation with EventLoom: a project from a description to a recommendation, about the security check of an airport"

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

# ╔═╡ df04c4b7-2d7e-4d78-8ea6-f16ccde9e4ea
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	using Random: Xoshiro
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "12-checks.jl"))
	include(joinpath(@__DIR__, "12-playback.jl"))
	using .Tools, .Checks, .Playback
end;

# ╔═╡ 42b7504b-c86b-471e-88d7-672c1e170ddd
md"""
# Project: airport security

*Simulation with EventLoom, lesson 12 of 12. An hour or two.*

The head of a small airport writes to you:

> Every morning, there is a long queue in front of our three screening lanes, and people miss their flights. We are about to order a fourth lane. It costs a lot. Before I sign: **is that the right thing to buy?**

This lesson has less explanation than the others, and more for you to do. You go the whole way, from a description to a recommendation, in five steps. Each has an exercise.

**Before you start:** do lessons 6 to 9. You need resources and priorities, arrivals that change during the day, intervals, and the choice of a queue. Lessons 10 and 11 aren't needed here.
"""

# ╔═╡ 458f7397-4138-4c7d-89e3-8213274bd5d9
TableOfContents(title = "Lesson 12")

# ╔═╡ b9a7ec50-291d-4aef-9138-beda0a452ddc
md"""
## The description

You spend a morning at the airport, and write this down:

- The check is open from 5 to 9 o'clock. From 5 to 6, and from 8 to 9, 1.5 passengers a minute arrive on average. From 6 to 8, it is 2.5 a minute.
- First, one of **2 officers** checks the passport. That takes 0.3 to 0.9 minutes. There is one queue. One in five passengers has a premium ticket, and goes to its front.
- Then, each passenger chooses the shortest of **3 lanes**. The bag goes through the X-ray machine there, which takes 0.4 to 1 minute.
- One in ten bags has to be searched by hand. There is **1 search officer** for all lanes. A search takes 2 to 5 minutes.
- During a search, **the bag is still on the belt**. So the lane stands still until the search is over.

A passenger who needs more than **20 minutes** for all of this is *late*. The head of the airport wants at most **2%** of the passengers to be late.

(The airport and its numbers are made up. The questions that you ask are the same at a real one.)

## Step 1: understand it by hand

Take the smallest airport that has everything: one officer, one lane, one search officer. Three passengers come. The times are in minutes:

| Passenger | Arrives | Passport | X-ray | Search |
|--:|--:|--:|--:|--:|
| 1 | 0 | 1 | 1 | 4 |
| 2 | 0.5 | 1 | 1 | none |
| 3 | 1.5 | 1 | 1 | none |

### Exercise 1: when is each one done?
"""

# ╔═╡ 4a2583a3-043b-4be4-a767-6d5388d176f1
my_done = [missing, missing, missing]

# ╔═╡ 6580423e-027e-489f-af8b-83861457f476
check_done(my_done)

# ╔═╡ 36840585-f83a-4fb8-ba11-3f5a715d4486
solution(md"""
| Passenger | Passport | X-ray | Search | Done |
|--:|:--|:--|:--|--:|
| 1 | 0 to 1 | 1 to 2 | 2 to 6 | 6 |
| 2 | 1 to 2 | 6 to 7 | | 7 |
| 3 | 2 to 3 | 7 to 8 | | 8 |

```julia
my_done = [6, 7, 8]
```

Passenger 2 is at the lane at minute 2, and it is free of people. But the bag of passenger 1 is still on the belt.
""")

# ╔═╡ bdfc8f9e-cd49-4a14-8206-5c87c4eedc1a
md"""
You have now found out how the parts work together. And you have a case with a known answer, which you will need in a moment.

## Step 2: build it

What are the parts of the model?

- What **moves** through the system is a process: the passenger.
- What passengers **wait for** is a resource: the officers, each of the lanes, and the search officer.
- What comes **from outside** is made before the run, so that each design gets the same: a morning of passengers.

Here is the small case, and the airport:
"""

# ╔═╡ 23d7896f-af61-43fe-999f-1e0ece3b2510
small_morning = (; arrivals = [0, 0.5, 1.5], premium = [false, false, false],
                 passport = [1, 1, 1], xray = [1, 1, 1], search = [4, 0, 0])

# ╔═╡ b2024b4b-c1c5-4c29-8883-46f7733e5b5b
function build_airport(plan)
	return (; officers = Resource(plan.officers, "officers"; history = false),
	          lanes = [Resource(1, "lane"; history = false) for k in 1:plan.lanes],
	          searchers = Resource(plan.searchers, "searchers"; history = false))
end

# ╔═╡ 152ed147-8998-460b-934e-1599e02ecc99
md"""
### Exercise 2: the passenger

The passport check is ready. (`priority` is `true` or `false` here, which count as 1 and 0.) Write the rest:

1. Choose the lane with the fewest people. `people(lane)` counts them, as in lesson 9.
2. Take the lane, and work for `morning.xray[i]` minutes.
3. If `morning.search[i]` is more than 0, get a search officer for that time. **Where** you write this decides whether the lane stands still.
"""

# ╔═╡ af488af4-16fe-4094-b868-7701724f23b2
@process my_passenger(i, morning, airport, done) begin
	@with_resource airport.officers priority = morning.premium[i] begin
		work(morning.passport[i])
	end
	# Your turn
	done[i] = current_time()
end

# ╔═╡ 0b53295e-5b2a-4a74-8f5b-e47516d2f520
solution(md"""
Replace the comment with this:

```julia
	lane = argmin(people, airport.lanes)
	@with_resource lane begin
		work(morning.xray[i])
		if morning.search[i] > 0
			@with_resource airport.searchers begin
				work(morning.search[i])
			end
		end
	end
```

The search is **inside** the block of the lane, so the passenger keeps the lane while waiting for the officer, and during the search.
""")

# ╔═╡ 1b8af3c4-abb8-4282-b201-0ba25e8376e4
md"""
The check has already compared your model with step 1. Always do that first. A model that gets three passengers wrong won't get five hundred right.

Now the real mornings. Arrivals change from hour to hour, as in lesson 7:
"""

# ╔═╡ cfe638ca-236f-4ea0-904d-df6bbc4111df
function busy_morning(run; rates = [1.5, 2.5, 2.5, 1.5])
	rng = Xoshiro(seed(run, 1))
	arrivals = Float64[]
	for (hour, rate) in enumerate(rates)
		time = 60.0 * (hour - 1)
		while true
			time -= log(1 - rand(rng)) / rate
			time >= 60 * hour && break                  # the next hour has its own rate
			push!(arrivals, time)
		end
	end
	n = length(arrivals)
	chance(kind) = [rand(Xoshiro(seed(run, kind, i))) for i in 1:n]
	between(kind, low, high) = low .+ (high - low) .* chance(kind)
	premium = chance(2) .< 0.2
	passport = between(3, 0.3, 0.9)
	xray = between(4, 0.4, 1.0)
	search = ifelse.(chance(5) .< 0.1, between(6, 2, 5), 0.0)
	return (; run, arrivals, premium, passport, xray, search)
end

# ╔═╡ cfbc0b20-214b-4726-ba4b-4dca33ec4638
md"""
(`ifelse.(conditions, a, b)` takes the item of `a` where the condition is true, and `b` where it isn't.)

And another check for which you know the answer. In an airport with far too much of everything, nobody ever waits. So each passenger should need exactly their own times, and nothing more:
"""

# ╔═╡ b44f3d67-2d22-4e77-b3c8-ce54c9bd3eae
md"""
## Step 3: decide what to measure

The head of the airport doesn't care about the mean. People don't miss their flights because of a mean. The number that counts is the share of passengers who are **late**.

### Exercise 3: how many are late?

`stays` is a list with the minutes that each passenger needed. Return how many percent of them needed **more than 20**.
"""

# ╔═╡ a205c53d-b1a9-4897-9623-f53ae59db7d6
function my_late(stays)
	return missing
end

# ╔═╡ 09359f5f-d0ff-4e52-9536-8e9a833eea4c
check_late(my_late)

# ╔═╡ 850823e1-ac8c-4064-ad18-1f0d4e23f164
solution(md"""
```julia
function my_late(stays)
	return 100 * count(stay -> stay > 20, stays) / length(stays)
end
```
""")

# ╔═╡ 28560535-5cd3-4362-b180-ba941d8cd6fa
md"""
This is the airport as it is today, over 200 mornings:
"""

# ╔═╡ 9eee1057-597c-44df-896b-a9e04c6858bf
md"""
So the complaint is justified. The target is 2%, and it is many times that. The chart shows how long passengers need, by the time at which they come:
"""

# ╔═╡ 30698780-a973-4f07-8065-4a7a2be2d951
md"""
The queue grows from 6 o'clock on, and it is longest when the rush is nearly over, at 8.

## Step 4: find what is short

The table above also shows that the letter is right about another thing. People wait **at the lanes**, and hardly anywhere else. The search officer has something to do for only about 70% of the time.

**Predict first:** which of these helps most?

- a third passport officer,
- a fourth lane,
- a second search officer.

These are the costs, for one morning. More staff or fewer, all of it counts:

| | One more costs |
|:--|--:|
| Passport officer | 150 |
| Lane, with its machine and its staff | 600 |
| Search officer | 150 |
"""

# ╔═╡ 8dadac27-7add-43bb-bbb7-2cb7db821a8e
md"Officers: $(@bind n_officers Slider(1:4; default = 2, show_value = true)) Lanes: $(@bind n_lanes Slider(2:5; default = 3, show_value = true)) Search officers: $(@bind n_searchers Slider(1:3; default = 1, show_value = true))"

# ╔═╡ 283921a4-e885-4cca-904d-73456f330c27
md"""
### Exercise 4: the cheapest plan

Find the cheapest plan with at most 2% of the passengers late.
"""

# ╔═╡ 0f7ee77a-2177-4c40-aefc-05d036ac105c
my_plan = (; officers = 2, lanes = 3, searchers = 1)          # as it is today

# ╔═╡ a2b005af-ed92-4e4e-b848-7df8d4869aff
solution(md"""
```julia
my_plan = (; officers = 2, lanes = 3, searchers = 2)
```

One more search officer costs 150, and does more than **two** more lanes, which cost 1,200.
""")

# ╔═╡ d4795cfe-6834-4bfc-90ac-654a757cf265
md"""
### Why?

Watch a morning. This is a playback: the model has already run, and wrote down when each passenger got to each place. The page only shows it, so this also works in the web copy, without Julia.

The same passengers come to both airports, at the same times. It starts in the middle of the rush. Press **Play**, or move the time yourself. **What are the lanes at the top doing while the people wait?**
"""

# ╔═╡ 730e322f-ea17-409c-ac22-5eb6d0132d3d
md"""
People stand in front of the lanes, but the lanes aren't slow. They **stand still**. Whenever two bags have to be searched at the same time, the second one waits for the officer, and its lane waits with it. Soon there may be a third. For those minutes, the airport has only one lane, or none.

With another lane, there is one more that can stand still. On this morning, the four lanes even spend more minutes waiting for the officer than the three do. With another search officer, they hardly ever do.

So don't look for the shortage where the queue is. Ask **what the people at its head are waiting for**. And don't trust the utilization either: the search officer was less busy than the lanes, and was still the one who held up everybody.

## Step 5: say how sure you are

You recommend a second search officer. How much better will it be? As in lesson 8, both airports get the same mornings, so you can take the difference for each morning.

### Exercise 5: the effect

`new` and `old` are lists with the percentage of late passengers, for the same mornings. Return the two ends of the 95% interval for the mean difference *new − old*. `average(list)` and `margin(list)` are ready to use.
"""

# ╔═╡ 4a309055-eb7c-4046-a57e-bf0d837a8bc4
function my_effect(new, old)
	return 0, 0
end

# ╔═╡ 796c6383-e11a-42f7-9ed3-2c18011a785b
check_effect(my_effect)

# ╔═╡ 252df012-3a6d-488c-86e1-6b3448b5dbc4
solution(md"""
```julia
function my_effect(new, old)
	difference = new .- old
	return average(difference) - margin(difference), average(difference) + margin(difference)
end
```
""")

# ╔═╡ de690cf4-9223-4af3-91f5-fcc4959ae297
md"""
## The question that nobody asked

You were asked what to **buy**. But look at the last point of the description again: the lane stands still because the bag stays on the belt. Does it have to?

Suppose that there is a table beside the lanes. A passenger whose bag has to be searched takes it there, and waits at the table. The lane goes on. In the model, that is one `end` in another place:

```julia
	@with_resource lane begin
		work(morning.xray[i])
	end                                         # the lane is free again
	if morning.search[i] > 0
		@with_resource airport.searchers begin
			work(morning.search[i])
		end
	end
```

**Predict first:** how many are late, with the staff of today?
"""

# ╔═╡ 4d6c67f7-6671-400e-9420-8302206dbc6e
md"""
And the same morning as before, now with the table. Look at the lanes, and then at the search officer:
"""

# ╔═╡ 70d68a52-f09b-4412-b13b-8eafe9b36e8f
md"""
The officer is as busy as ever, and bags still wait. But nobody has to wait behind them.

A table does it, without anybody new. You could even **close** a lane. The airport was about to order a fourth one, and two are enough.

The best answers often aren't among the options that you were given. A model helps you to find them, as you have to write down exactly what waits for what.

## Your report

The head of the airport won't read your notebook. Write them a few sentences, and then compare them with these. A good report says what to do, how much it helps, how sure you are, and what you left out.
"""

# ╔═╡ 4ccc0f84-f39f-48fd-91fa-0b76540847a1
md"""
What is left out matters most. Which of these could turn the recommendation around? Real passengers arrive in groups. Some are slow to pack up, and block the end of the lane too. Maybe more bags are searched on some days. And is one in ten right, or did you just see a quiet morning? If you can't find out, try it: change the number in the model, and see if your advice stays the same.
"""

# ╔═╡ 2f56ee93-8b1b-4470-a0d1-dd05c1cfbefb
md"Bags to search: $(@bind search_share Slider(6:2:16; default = 10, show_value = true)) of 100"

# ╔═╡ f77068c3-605f-4c34-89e7-6b6c1a72588a
md"""
(These are only 100 mornings, so the numbers for 10 differ a little from those above.)

- With **8** of 100, the fourth lane would have been enough too, only at four times the price.
- With **12**, the table alone isn't enough any more. The second search officer still is.
- From **14** on, you need both.

So the recommendation depends on a number that you guessed from one morning. Count the bags before you decide. That is worth more than another thousand runs. And if you can't count them, a table **and** a second officer are safe in every row, and still much cheaper than a lane.

## Three common mistakes

**Building everything at once.** Start with the smallest case that has all the parts, work it out by hand, and compare. Then add the rest, one thing at a time.

**Answering the question as it was asked.** "Do we need a fourth lane?" has the answer "it helps a little". That is true, and useless. The real question was why people are late.

**Hiding what you don't know.** A narrow interval looks convincing. But it covers only chance. Say which numbers you counted and which you guessed, and what happens if the guess is wrong.

## What you can do now

This was the last lesson. In this course, you have

- built an engine, and seen that there is no magic in it (lessons 3 to 5);
- modeled people who wait, give up, change queues and get in each other's way (lessons 6, 7 and 9);
- learned how much a result is worth, and how to compare fairly (lesson 8);
- let processes talk to each other, and quantities change all the time (lessons 10 and 11);
- gone from a letter to a recommendation.

For your own model, take these steps along: **describe it, do a tiny case by hand, build it, check it where you know the answer, decide what to measure, change one thing at a time, say how sure you are, and say what is missing.**

## If you want more

1. Premium passengers go first at the passport check. Are they late less often? Would they notice a premium **lane** more?
2. Some airports have members whose fingerprints are checked by a machine. They skip the passport check, and go straight to the lanes. Let one in four passengers be such a member. Who gains?
3. The rush lasts from 6 to 8. Does the second search officer have to be there for the whole morning? Find the shortest shift that does it.
4. Find a queue near you: a canteen, a doctor, a car wash. Watch it for half an hour, and write down when people come and how long they take. Then build it.

**Next:** the second course, *Rules with Retiform*, is about another way to write programs. You don't say what happens when. You say what is true under which conditions, and an engine finds out what follows.
"""

# ╔═╡ 1e48afcf-5c2d-407c-b920-128d6ed021ba
const TODAY = (; officers = 2, lanes = 3, searchers = 1);

# ╔═╡ 4339f45b-b259-4517-b3d4-85710f2e5c57
const MORNINGS = 200;

# ╔═╡ 50d51313-35fa-41e0-bc09-7cc7c8d713be
"The mean of a list."
average(list) = sum(list) / length(list)

# ╔═╡ 8bb56f60-49bc-46ff-af2f-101847d69df9
"The margin of the mean, for a 95% confidence interval."
function margin(results)
	middle = average(results)
	deviation = sqrt(sum(x -> (x - middle)^2, results) / (length(results) - 1))
	return 1.96 * deviation / sqrt(length(results))
end

# ╔═╡ 69cc4981-e2fe-4c73-bcac-4c13d05d7d79
"A number for a table, with a proper minus sign."
rounded(x, digits = 1) = replace(string(round(x; digits) + 0.0), "-" => "−")      # + 0.0 makes -0.0 into 0.0

# ╔═╡ 9d757ae3-bc01-49a9-9e3f-cff873ce6eaa
"How many people are at a lane, waiting or being served."
people(lane) = lane.queue_length[] + lane.allocated[]

# ╔═╡ c68fd1a8-c031-4754-8992-e3c2fad4c806
"How many percent of the passengers are late."
late(stays) = 100 * count(>(20), stays) / length(stays)

# ╔═╡ f8f69422-dbc7-4dd9-9ec4-66708804e46c
@process passenger(i, morning, airport, done) begin
	@with_resource airport.officers priority = morning.premium[i] begin
		work(morning.passport[i])
	end
	lane = argmin(people, airport.lanes)
	@with_resource lane begin
		work(morning.xray[i])
		if morning.search[i] > 0
			@with_resource airport.searchers begin
				work(morning.search[i])
			end
		end
	end
	done[i] = current_time()
end

# ╔═╡ db80a608-ae0b-4098-bdee-37c49e90fac9
@process passenger_with_table(i, morning, airport, done) begin
	@with_resource airport.officers priority = morning.premium[i] begin
		work(morning.passport[i])
	end
	lane = argmin(people, airport.lanes)
	@with_resource lane begin
		work(morning.xray[i])
	end
	if morning.search[i] > 0
		@with_resource airport.searchers begin
			work(morning.search[i])
		end
	end
	done[i] = current_time()
end

# ╔═╡ a1117710-d9f7-4d09-a3b3-03d2c2e3cf07
"When each passenger of a morning is done, and the airport after the run. `new_passenger` makes the processes."
function run_airport(morning, plan, new_passenger = get(plan, :table, false) ? passenger_with_table : passenger)
	airport, done = build_airport(plan), fill(NaN, length(morning.arrivals))
	@simulation begin
		for (i, time) in enumerate(morning.arrivals)
			@schedule at time new_passenger(i, morning, airport, done)
		end
		start_simulation()
	end
	return done, airport
end

# ╔═╡ 4c0ee874-3d06-4f96-8986-bbcf6856a572
check_passenger(my_passenger, run_airport)

# ╔═╡ 7faa20fe-393d-4740-8955-ac5eaa9ce866
# The same passenger, with or without a table, who also writes down when each step starts
@process recorded_passenger(i, morning, airport, done, log) begin
	@with_resource airport.officers priority = morning.premium[i] begin
		log.passport_start[i] = current_time()
		work(morning.passport[i])
	end
	lane = argmin(people, airport.lanes)
	log.lane[i] = findfirst(==(lane), airport.lanes)
	@with_resource lane begin
		log.lane_start[i] = current_time()
		work(morning.xray[i])
		if morning.search[i] > 0 && !log.table
			@with_resource airport.searchers begin
				log.search_start[i] = current_time()
				work(morning.search[i])
			end
		end
	end
	if morning.search[i] > 0 && log.table
		@with_resource airport.searchers begin
			log.search_start[i] = current_time()
			work(morning.search[i])
		end
	end
	done[i] = current_time()
end

# ╔═╡ 4dcf2a4d-a903-45f1-af7e-8fffdf8eb3aa
"Run a morning, and write down when each passenger got where."
function record(plan; morning = busy_morning(1))
	n = length(morning.arrivals)
	log = (; table = get(plan, :table, false), passport_start = zeros(n), lane = zeros(Int, n), lane_start = zeros(n), search_start = zeros(n))
	done, _ = run_airport(morning, plan, (i, morning, airport, done) -> recorded_passenger(i, morning, airport, done, log))
	return (; plan, done, log...)
end

# ╔═╡ 89193d09-5174-4a72-8c08-4969845f6efb
playback(busy_morning(1), ["Today" => record(TODAY), "A second search officer" => record((; TODAY..., searchers = 2)), "A fourth lane" => record((; TODAY..., lanes = 4))])

# ╔═╡ 742b3884-7734-447b-a37e-bc45d361fdc2
playback(busy_morning(1), ["Today" => record(TODAY), "A table" => record((; TODAY..., table = true)), "A table, and one lane fewer" => record((; TODAY..., lanes = 2, table = true))])

# ╔═╡ d4d1244b-1e06-4429-a767-fd0c9d44b6f6
"What happens on many mornings: the stays of each one, and for each station the mean wait and how busy it is."
function simulate(plan; mornings = MORNINGS, change = identity)
	runs = map(1:mornings) do run
		morning = change(busy_morning(run))
		done, airport = run_airport(morning, plan)
		busy(r) = r.allocated.stats.mean / r.units
		lanes = airport.lanes
		waits = (airport.officers.wait.stats.mean,
		         sum(l.wait.stats.mean * l.wait.stats.n for l in lanes if l.wait.stats.n > 0) / length(done), airport.searchers.wait.stats.mean)
		(; morning.arrivals, stays = done .- morning.arrivals, waits, busy = (busy(airport.officers), average(busy.(lanes)), busy(airport.searchers)))
	end
	return runs
end

# ╔═╡ 085ed7ef-f55d-4387-9214-f8e2ae3f5c41
const SIMULATED = Dict{Any,Any}();

# ╔═╡ 89b7df95-84b5-47d0-9229-e025a2c7a205
"The runs of a plan. Each plan is simulated only once."
runs_of(plan) = get!(() -> simulate(plan), SIMULATED, NamedTuple(pairs(plan)))

# ╔═╡ 7ca3a4d1-4047-424e-a150-c0c9de5a10e1
"The percentage of late passengers on each morning."
late_shares(plan) = [late(run.stays) for run in runs_of(plan)]

# ╔═╡ 97c44ce9-e748-427d-b717-0d8dc828a3c2
"What a plan costs more than today, for one morning."
extra_cost(plan) = 150 * (plan.officers - 2) + 600 * (plan.lanes - 3) + 150 * (plan.searchers - 1)

# ╔═╡ 2ca29131-ba9a-44b6-a7c8-a719a7aaa2ec
check_plan(my_plan, late_shares, extra_cost)

# ╔═╡ 28246516-f464-4b45-b615-824aab348195
"An airport where nobody waits, compared with the passengers' own times."
function show_empty_airport()
	morning = busy_morning(1)
	done, _ = run_airport(morning, (; officers = 1000, lanes = 1000, searchers = 1000))
	own = morning.passport .+ morning.xray .+ morning.search
	largest = maximum(abs.(done .- morning.arrivals .- own))
	Markdown.parse("With 1,000 of everything, the $(length(done)) passengers of morning 1 need their own times, " *
		(largest < 1e-9 ? "with no difference but rounding." : "with a difference of up to $largest minutes."))
end

# ╔═╡ 93b1a796-7ecb-40e6-b589-b9781a69b0cb
show_empty_airport()

# ╔═╡ bc433e09-b6e7-49c2-a1bf-407e916ae7f0
"The airport of today, station by station."
function show_today()
	runs, shares = runs_of(TODAY), late_shares(TODAY)
	mean_of(f) = average(f.(runs))
	row(name, k) = "| $name | $(rounded(mean_of(r -> r.waits[k]))) | $(round(Int, 100 * mean_of(r -> r.busy[k])))% |\n"
	Markdown.parse("Late passengers: **$(rounded(average(shares)))%**, interval $(rounded(average(shares) - margin(shares))) to $(rounded(average(shares) + margin(shares))).\n\n" *
		"| Station | Mean wait, in minutes | Busy |\n|:--|--:|--:|\n" * row("Passport officers", 1) * row("Lanes", 2) * row("Search officer", 3))
end

# ╔═╡ 5a01b70a-3243-4618-b1eb-fbd3ad0329bd
show_today()

# ╔═╡ ef31f6e4-5e41-49f7-bf14-5a7ab66dc699
"Draw how long passengers need, by the time of their arrival, for one or two plans."
function show_by_time(plans)
	middles = 5:10:235
	curves = map(plans) do (name, plan)
		sums, counts = zeros(length(middles)), zeros(Int, length(middles))
		for run in runs_of(plan), (time, stay) in zip(run.arrivals, run.stays)
			k = floor(Int, time / 10) + 1
			sums[k] += stay
			counts[k] += 1
		end
		name => (5 .+ middles ./ 60, sums ./ counts)
	end
	return line_chart(curves; x = "Time of arrival, in hours", y = "Mean minutes needed")
end

# ╔═╡ 4bf7c208-3451-473b-97f1-1d0f7f35bba4
show_by_time(["today" => TODAY])

# ╔═╡ 35c43d2a-78e8-41f4-8284-b121f0035c1c
show_by_time(["a fourth lane" => (; officers = 2, lanes = 4, searchers = 1), "a second search officer" => (; officers = 2, lanes = 3, searchers = 2)])

# ╔═╡ 9427b5ab-3297-4aad-aff2-c51d929f2a73
"Show what a plan does and costs."
function show_plan(plan)
	shares, runs, cost = late_shares(plan), runs_of(plan), extra_cost(plan)
	mean_stay = average([average(run.stays) for run in runs])
	money = cost == 0 ? "as much as today" : "$(abs(cost)) $(cost > 0 ? "more" : "less") than today"
	Markdown.parse("Late: **$(rounded(average(shares)))%**, interval $(rounded(average(shares) - margin(shares))) to $(rounded(average(shares) + margin(shares))). " *
		"A passenger needs $(rounded(mean_stay)) minutes on average. The plan costs **$money**.")
end

# ╔═╡ 0cbf40ff-f606-411a-9e44-d8a4c0a1b5ee
show_plan((; officers = n_officers, lanes = n_lanes, searchers = n_searchers))

# ╔═╡ e24a6f61-8275-43c1-8b71-9ed9494bc905
"Compare plans with today."
function compare_plans(plans)
	old = late_shares(TODAY)
	money(cost) = cost == 0 ? "0" : (cost > 0 ? "+" : "−") * string(abs(cost))
	rows = map(plans) do (name, plan)
		new = late_shares(plan)
		d = new .- old
		"| $name | $(rounded(average(new)))% | $(rounded(average(d) - margin(d))) to $(rounded(average(d) + margin(d))) | $(money(extra_cost(plan))) |\n"
	end
	Markdown.parse("| Plan | Late | Change, in percentage points | Cost |\n|:--|--:|--:|--:|\n| Today | $(rounded(average(old)))% | | 0 |\n" * join(rows))
end

# ╔═╡ 8f252db8-c2a8-4383-9e5d-ce6fd54c7c8f
compare_plans(["A fourth lane" => (; officers = 2, lanes = 4, searchers = 1), "A second search officer" => (; officers = 2, lanes = 3, searchers = 2)])

# ╔═╡ 1e377cd4-b133-4069-8654-3f021b9b79d0
compare_plans(["A table, and the staff of today" => (; officers = 2, lanes = 3, searchers = 1, table = true), "A table, and one lane fewer" => (; officers = 2, lanes = 2, searchers = 1, table = true)])

# ╔═╡ 8110d766-0473-48d9-af4e-a0cbfebf6f31
"A report to compare with."
function sample_report()
	percent(plan) = rounded(average(late_shares(plan)))
	text = [
		"> **Please don't order the fourth lane.** Today, about $(percent(TODAY))% of your passengers need more than 20 minutes. With a fourth lane, it would still be about $(percent((; TODAY..., lanes = 4)))%.",
		"> The lanes aren't too few. They stand still while a bag waits to be searched, as there is only one search officer. **Put up a table for the searches, away from the belts.** Then only about $(percent((; TODAY..., table = true)))% are late, with the staff that you have. If there is no room for a table, hire a second search officer for the morning. That brings it down to about $(percent((; TODAY..., searchers = 2)))%.",
		"> These numbers come from a simulation of $MORNINGS mornings. The arrivals and the times are those that I counted on one morning. The result depends most on how many bags are searched. I assumed one in ten. **Please have somebody count them for a week before you decide.** If it is clearly more, you need the second officer as well."]
	solution(Markdown.parse(join(text, "\n>\n")); summary = "Show a report")
end

# ╔═╡ 3f561b1f-a345-4696-ad78-39e342e606eb
sample_report()

# ╔═╡ cd85da2c-8cc7-4a8b-95ad-0f2c85f7aab1
"The advice, if another share of the bags has to be searched."
function show_sensitivity(share)
	function changed(morning)
		n = length(morning.arrivals)
		draw(kind, low, high) = [low + (high - low) * rand(Xoshiro(seed(morning.run, kind, i))) for i in 1:n]
		(; morning..., search = [p < share / 100 ? t : 0.0 for (p, t) in zip(draw(5, 0, 1), draw(6, 2, 5))])
	end
	plans = ["Today" => TODAY, "A fourth lane" => (; TODAY..., lanes = 4), "A second search officer" => (; TODAY..., searchers = 2),
	         "A table" => (; TODAY..., table = true), "A table and a second search officer" => (; TODAY..., searchers = 2, table = true)]
	rows = map(plans) do (name, plan)
		shares = [late(run.stays) for run in simulate(plan; mornings = 100, change = changed)]
		"| $name | $(rounded(average(shares)))% |\n"
	end
	Markdown.parse("| If $share of 100 bags are searched | Late |\n|:--|--:|\n" * join(rows))
end

# ╔═╡ 92087e25-1ffb-4cb0-b57a-920a22a78a39
show_sensitivity(search_share)

# ╔═╡ Cell order:
# ╟─42b7504b-c86b-471e-88d7-672c1e170ddd
# ╟─458f7397-4138-4c7d-89e3-8213274bd5d9
# ╟─b9a7ec50-291d-4aef-9138-beda0a452ddc
# ╠═4a2583a3-043b-4be4-a767-6d5388d176f1
# ╟─6580423e-027e-489f-af8b-83861457f476
# ╟─36840585-f83a-4fb8-ba11-3f5a715d4486
# ╟─bdfc8f9e-cd49-4a14-8206-5c87c4eedc1a
# ╠═23d7896f-af61-43fe-999f-1e0ece3b2510
# ╠═b2024b4b-c1c5-4c29-8883-46f7733e5b5b
# ╟─152ed147-8998-460b-934e-1599e02ecc99
# ╠═af488af4-16fe-4094-b868-7701724f23b2
# ╟─4c0ee874-3d06-4f96-8986-bbcf6856a572
# ╟─0b53295e-5b2a-4a74-8f5b-e47516d2f520
# ╟─1b8af3c4-abb8-4282-b201-0ba25e8376e4
# ╠═cfe638ca-236f-4ea0-904d-df6bbc4111df
# ╟─cfbc0b20-214b-4726-ba4b-4dca33ec4638
# ╟─93b1a796-7ecb-40e6-b589-b9781a69b0cb
# ╟─b44f3d67-2d22-4e77-b3c8-ce54c9bd3eae
# ╠═a205c53d-b1a9-4897-9623-f53ae59db7d6
# ╟─09359f5f-d0ff-4e52-9536-8e9a833eea4c
# ╟─850823e1-ac8c-4064-ad18-1f0d4e23f164
# ╟─28560535-5cd3-4362-b180-ba941d8cd6fa
# ╟─5a01b70a-3243-4618-b1eb-fbd3ad0329bd
# ╟─9eee1057-597c-44df-896b-a9e04c6858bf
# ╟─4bf7c208-3451-473b-97f1-1d0f7f35bba4
# ╟─30698780-a973-4f07-8065-4a7a2be2d951
# ╟─8dadac27-7add-43bb-bbb7-2cb7db821a8e
# ╟─0cbf40ff-f606-411a-9e44-d8a4c0a1b5ee
# ╟─283921a4-e885-4cca-904d-73456f330c27
# ╠═0f7ee77a-2177-4c40-aefc-05d036ac105c
# ╟─2ca29131-ba9a-44b6-a7c8-a719a7aaa2ec
# ╟─a2b005af-ed92-4e4e-b848-7df8d4869aff
# ╟─d4795cfe-6834-4bfc-90ac-654a757cf265
# ╟─89193d09-5174-4a72-8c08-4969845f6efb
# ╟─730e322f-ea17-409c-ac22-5eb6d0132d3d
# ╠═4a309055-eb7c-4046-a57e-bf0d837a8bc4
# ╟─796c6383-e11a-42f7-9ed3-2c18011a785b
# ╟─252df012-3a6d-488c-86e1-6b3448b5dbc4
# ╟─8f252db8-c2a8-4383-9e5d-ce6fd54c7c8f
# ╟─35c43d2a-78e8-41f4-8284-b121f0035c1c
# ╟─de690cf4-9223-4af3-91f5-fcc4959ae297
# ╟─1e377cd4-b133-4069-8654-3f021b9b79d0
# ╟─4d6c67f7-6671-400e-9420-8302206dbc6e
# ╟─742b3884-7734-447b-a37e-bc45d361fdc2
# ╟─70d68a52-f09b-4412-b13b-8eafe9b36e8f
# ╟─3f561b1f-a345-4696-ad78-39e342e606eb
# ╟─4ccc0f84-f39f-48fd-91fa-0b76540847a1
# ╟─2f56ee93-8b1b-4470-a0d1-dd05c1cfbefb
# ╟─92087e25-1ffb-4cb0-b57a-920a22a78a39
# ╟─f77068c3-605f-4c34-89e7-6b6c1a72588a
# ╟─df04c4b7-2d7e-4d78-8ea6-f16ccde9e4ea
# ╟─1e48afcf-5c2d-407c-b920-128d6ed021ba
# ╟─4339f45b-b259-4517-b3d4-85710f2e5c57
# ╟─50d51313-35fa-41e0-bc09-7cc7c8d713be
# ╟─8bb56f60-49bc-46ff-af2f-101847d69df9
# ╟─69cc4981-e2fe-4c73-bcac-4c13d05d7d79
# ╟─9d757ae3-bc01-49a9-9e3f-cff873ce6eaa
# ╟─c68fd1a8-c031-4754-8992-e3c2fad4c806
# ╟─f8f69422-dbc7-4dd9-9ec4-66708804e46c
# ╟─db80a608-ae0b-4098-bdee-37c49e90fac9
# ╟─a1117710-d9f7-4d09-a3b3-03d2c2e3cf07
# ╟─7faa20fe-393d-4740-8955-ac5eaa9ce866
# ╟─4dcf2a4d-a903-45f1-af7e-8fffdf8eb3aa
# ╟─d4d1244b-1e06-4429-a767-fd0c9d44b6f6
# ╟─085ed7ef-f55d-4387-9214-f8e2ae3f5c41
# ╟─89b7df95-84b5-47d0-9229-e025a2c7a205
# ╟─7ca3a4d1-4047-424e-a150-c0c9de5a10e1
# ╟─97c44ce9-e748-427d-b717-0d8dc828a3c2
# ╟─28246516-f464-4b45-b615-824aab348195
# ╟─bc433e09-b6e7-49c2-a1bf-407e916ae7f0
# ╟─ef31f6e4-5e41-49f7-bf14-5a7ab66dc699
# ╟─9427b5ab-3297-4aad-aff2-c51d929f2a73
# ╟─e24a6f61-8275-43c1-8b71-9ed9494bc905
# ╟─8110d766-0473-48d9-af4e-a0cbfebf6f31
# ╟─cd85da2c-8cc7-4a8b-95ad-0f2c85f7aab1
