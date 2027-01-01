### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "One run is not an answer"
#> description = "Lesson 8 of Simulation with EventLoom: how far runs differ, confidence intervals, fair comparisons, and warming up"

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

# ╔═╡ 2620fb02-e53d-4416-ad99-9c1b27051a9d
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	using Random: Xoshiro
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "08-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 96b95586-5bce-4b72-bd48-c0e4e9131b71
md"""
# One run is not an answer

*Simulation with EventLoom, lesson 8 of 12. About an hour.*

A bank has a new form that saves every customer 18 seconds with the teller. The manager simulates the old bank once and the new bank once, and the **old** one has the shorter waits. **Should they throw the new form away?**

By the end you will be able to:

- repeat a run with other random numbers, and see how much the results differ;
- give a result together with its uncertainty;
- compare two banks fairly, and say when you can't tell which is better;
- leave out the time that a model needs to settle down.

**Before you start:** do lesson 7. From lesson 1, you need to remember that a mean of random numbers is random too. No statistics are needed.
"""

# ╔═╡ 0e716b84-3fd1-4651-9d4f-704dd0785eb6
TableOfContents(title = "Lesson 8")

# ╔═╡ ab8ba9ac-3bea-486b-ab85-aaee5ba42d74
md"""
## 1. The same bank, ten times

The bank has two tellers. A customer comes every 4 minutes on average, and needs from 2 to 10 minutes. Everything in this lesson is about the **mean wait of 100 customers**.

Each run needs its own random numbers, but we also want to be able to repeat a run exactly. So every customer gets their own random number generator, made from the number of the run and the number of the customer:
"""

# ╔═╡ dbc91f38-63ec-4c7f-a360-9c0acec3d08d
@process customer(run, i, saved, tellers) begin
	rng = Xoshiro(seed(run, 2, i))              # 2 is for customers
	minutes = 2 + 8 * rand(rng) - saved
	@with_resource tellers begin
		work(minutes)
	end
end

# ╔═╡ f78b2563-b418-453e-9729-843020d2fadb
@process arrivals(run, n, saved, tellers) begin
	rng = Xoshiro(seed(run, 1))                 # 1 is for arrivals
	for i in 1:n
		@schedule now customer(run, i, saved, tellers)
		if i < n
			work(-4 * log(1 - rand(rng)))
		end
	end
end

# ╔═╡ 554cacfb-f8f0-4705-b706-82c94991f541
function mean_wait(run; saved = 0.0)
	tellers = Resource(2, "tellers"; history = false)
	@simulation begin
		@schedule at 0 arrivals(run, 100, saved, tellers)
		start_simulation()
	end
	return tellers.wait.stats.mean
end

# ╔═╡ 9681b15d-05e4-4142-85b8-6604a68b5dad
md"""
- `Xoshiro(number)` makes a random number generator. The same number always gives the same random numbers. It is called the **seed**.
- `seed(run, 2, i)` is EventLoom's way to make one seed out of several numbers.
- `saved` is the time that the new form saves. The old bank has 0.

So run number 1 is always the same, and run number 2 is another day in the same bank. **Predict first:** how much will the mean waits of ten runs differ?
"""

# ╔═╡ 405dd534-aa3f-4d79-ba6b-823ccc8959f7
ten_runs = [mean_wait(run) for run in 1:10]

# ╔═╡ e5a798c7-0547-4d5d-bc7d-db76c056e3c7
dots_chart(["10 runs" => ten_runs], 12; x = "Mean wait in minutes", caption = "Each dot is a run with 100 customers.")

# ╔═╡ 04fa0d52-2e54-43fa-8a96-07ac484035a8
md"""
It is the same bank each time, with the same tellers and the same rules. And yet one run says less than 2 minutes, and another more than 8. If you had made only one of these runs, you would have reported it as *the* mean wait.

### Back to the manager

The new form saves 0.3 minutes for each customer. Here is one run of the old bank, and one of the new:
"""

# ╔═╡ edd5cff1-3694-4035-bf34-9488f52dd36a
md"Number of the run: $(@bind number Slider(1:40; default = 17, show_value = true))"

# ╔═╡ f06f97e5-3dda-4400-88cc-e0a4256ed841
md"""
The new form is really better, as you will see. But if you make one run of each, you get the wrong answer in almost 4 of 10 cases. That is hardly better than tossing a coin.

## 2. How sure can you be?

One run is a poor guide, but the **mean of many runs** is a good one. How good? That depends on two things:

- how much the runs differ from each other. The **standard deviation** says that: roughly how far a typical run is from the mean.
- how many runs there are.

With `n` runs, the mean of the runs is typically off by the standard deviation, divided by `sqrt(n)`. In 95% of the cases, it is off by less than 1.96 times that. This is the **margin**:

> margin = 1.96 × deviation ÷ √n

The range from *mean − margin* to *mean + margin* is called a **95% confidence interval**.

### Exercise 1: an interval

`average(results)` and `deviation(results)` are ready to use, and `length(results)` is the number of runs. Return the two ends of the interval.
"""

# ╔═╡ 5d05f01f-3e86-4dbe-b8c7-87bbca772c43
solution(md"""
```julia
function my_interval(results)
	margin = 1.96 * deviation(results) / sqrt(length(results))
	return average(results) - margin, average(results) + margin
end
```
""")

# ╔═╡ 5677a178-f37d-4b3c-910e-080faf2a7e20
md"""
### Does it work?

You can test that with a simulation. From 40,000 runs, we know that the true mean wait is very close to **4.0** minutes. Here, 40 people each make their own 100 runs, and work out their interval. How many of them catch the true mean?
"""

# ╔═╡ b9074b08-3bae-466c-8c88-a6456af23afe
md"""
About 95% of such intervals catch the true value, and 5% don't. And here is the catch: **nobody can tell which kind they have.** That is what "95% sure" means. It says how often the method works, and not whether it worked for you. (With other runs, another number of them would miss. Anything from 0 to 5 is normal.)

(With only a few runs, the intervals are too short. In this bank, those from 10 runs catch the true mean in only 87% of the cases. So make 100 runs, or more.)

### Exercise 2: how many runs?

With 100 runs, the margin is about 0.5 minutes. How many runs do you need for a margin of **0.1** minutes?
"""

# ╔═╡ aaacbd09-4197-4975-89e4-be44f6a246d9
runs_needed = missing

# ╔═╡ c8bc3b01-06cf-4515-83d0-d40bcb330be0
check_runs(runs_needed)

# ╔═╡ ccee05c8-d948-4ce1-aabd-63adde121e80
solution(md"""
The margin should be 5 times smaller. As the number of runs is under a square root, you need 5 × 5 = 25 times as many:

```julia
runs_needed = 2_500
```
""")

# ╔═╡ 55ea3eb8-4876-4339-942b-4097c4fc8bcf
md"""
It is the same as in lesson 1: each further digit costs a hundred times the work.

## 3. A fair comparison

To find out whether the new form helps, you don't need to know the two mean waits. You need the **difference** between them, and its interval.

- If the whole interval is below 0, the new bank has shorter waits.
- If the whole interval is above 0, it has longer ones.
- If 0 is inside, you **can't tell** yet. That doesn't mean that they are equal.

### Exercise 3: read the results

Somebody compared four new ideas with the old bank. These are the intervals for *new wait − old wait*, in minutes:

| Idea | From | To |
|--:|--:|--:|
| 1 | −0.9 | −0.7 |
| 2 | −0.5 | 0.3 |
| 3 | 0.1 | 0.6 |
| 4 | −0.02 | −0.01 |

For each one, write `"better"`, `"worse"` or `"can't tell"`.
"""

# ╔═╡ 55e8cf36-f0f1-49ca-9551-f992f8c4bc68
my_verdicts = [missing, missing, missing, missing]

# ╔═╡ 5d550c0c-6415-4a9e-9ea6-513e162c13e2
check_verdicts(my_verdicts)

# ╔═╡ 70f6a4b4-ac8f-4230-b71c-30dffde7ff61
solution(md"""
```julia
my_verdicts = ["better", "can't tell", "worse", "better"]
```

Idea 4 is certainly better, by about one second. Nobody will notice. An interval tells you whether there **is** a difference. Whether it **matters** is another question.
""")

# ╔═╡ 305f0910-a77f-40f1-b524-217cd0075cbe
md"""
### The same customers for both

A lot of the noise in a comparison comes from the customers. On one day, many of them come at once, and on another they don't. If the old bank gets the bad day and the new one the good day, you compare the days, and not the banks.

In real life, you can't help it. In a simulation, you can: let **the same customers**, with the same arrivals and the same wishes, come to both banks. All it takes is the same run number, as each customer's random numbers depend only on that.

### Exercise 4: a fair difference

This function compares a run of the new bank with **another** run of the old one. Repair it.
"""

# ╔═╡ 818ed417-679b-494f-9a0f-1b79d00c96cf
my_difference(run) = mean_wait(run + 1000; saved = 0.3) - mean_wait(run)

# ╔═╡ cb3c99f4-8dbb-41ee-8056-5682a99b66eb
check_difference(my_difference, mean_wait)

# ╔═╡ 11359f37-f9fb-4a7d-8f4b-45c4532a1b72
solution(md"""
```julia
my_difference(run) = mean_wait(run; saved = 0.3) - mean_wait(run)
```
""")

# ╔═╡ fd87d226-077a-461e-8b58-857236b28651
md"""
How much does that help? Both rows are made from 100 runs of each bank:
"""

# ╔═╡ 086c898e-ae12-4beb-bf06-40cccd4897a9
md"""
The margin is several times smaller, for the same work. To get there with different customers, you would need more than twenty times as many runs. Statisticians call this **common random numbers**.

So the manager should keep the new form. It saves each customer 0.3 minutes with a teller, and about **0.8 minutes** of waiting on top. That is 20% less waiting from 5% less work, as everybody behind a customer gains too.

## 4. Settling down

The bank so far opened, served 100 customers, and closed. It started empty, as real banks do. But think of a hospital, a website, or a factory that runs day and night. It is never empty, and your model of it is, **at the start of every run**.

This is a busier bank that never closes, with a customer every 3.5 minutes. This time we look at the **length of the queue**. The chart shows its mean over 1,000 runs, minute by minute:
"""

# ╔═╡ af1983bb-b73c-49c4-9cf3-4a02f7a0af23
md"""
At first there is hardly a queue, as the bank starts empty. It takes about 400 minutes until it has settled down. If you want to know what it is like on a normal day, the time before that only pulls your answer down.

More runs don't help against it, as **every** run has the same fault. The remedy is to let the model run for a while, and then to start the statistics again. EventLoom has `reset_stats!(tellers)` for that. It forgets the numbers, but leaves the customers and tellers where they are.

### Exercise 5: warm up

This function runs the bank for the time `warm_up`, and then goes on for the time `measure`. But it counts everything. Let it count only the second part. (The result is the average queue of lesson 3, an average over time.)
"""

# ╔═╡ 7f0e8045-8ce1-42b5-9faf-ffd26651eac1
solution(md"""
```julia
function my_steady_queue(run, warm_up, measure)
	tellers = Resource(2, "tellers"; history = false)
	@simulation begin
		@schedule at 0 endless_arrivals(run, tellers)
		start_simulation(until = warm_up)
		reset_stats!(tellers)
		start_simulation(until = warm_up + measure)
	end
	return tellers.queue_length.stats.mean
end
```
""")

# ╔═╡ 75698bfc-9ee9-406d-a2f9-f85f086da9f6
md"""
How long should the warm-up be? Move the slider. Each result comes from 1,000 runs, which are measured for 500 minutes. In the long run, the average queue in this bank is **2.75** customers.
"""

# ╔═╡ 528aaed6-b5fd-4360-94cd-3cda0fa7aa28
md"Warm-up: $(@bind warm_up Slider([0, 50, 100, 200, 400, 800]; default = 0, show_value = true)) minutes"

# ╔═╡ 67c0e509-7f09-43dc-8e87-65856ec549a9
md"""
Without a warm-up, the interval is narrow, and it is **wrong**. A confidence interval knows about chance. It knows nothing about a mistake that is in every run.

To choose a warm-up time, draw a chart like the one above, and take the point where it becomes flat. If you aren't sure, take more. It costs only computer time.

**Don't do this to a bank that closes in the evening.** It really is empty in the morning, and the short waits of the first customers are part of its day.

## 5. Three common mistakes

**Working out the interval from the customers of one run.** One run has 100 waits, so why not use those? Here is how often such an interval catches the true mean:
"""

# ╔═╡ 625addbc-d39c-4250-8cd7-4e95fd91fc76
md"""
It claims 95%, and it isn't anywhere near that. The formula needs results that don't depend on each other. But if one customer waits long, the next one probably does too. So 100 customers tell you far less than 100 separate results. Use **one number from each run**, and let each run have the same number of customers, or the same length for an average over time. Otherwise a busy run with many customers counts no more than a quiet one, and the mean wait comes out too low.

**Adding runs until you like the answer.** If you look at the interval after every run, and stop as soon as 0 is outside, you will "find" differences that don't exist. Decide first how exact you need to be, work out the number of runs, and then look.

**Believing that a small margin means a good model.** With a million runs, you know very exactly what your *model* does. If its customers come at the wrong times, or never lose patience, you know the wrong thing very exactly.

## Summary

- One run gives one possible result. Make many, with other random numbers, and give each one a seed so that you can repeat it.
- The margin of a mean is 1.96 × deviation ÷ √n. For half the margin, you need four times the runs.
- To compare, look at the interval of the **difference**, and let the same customers come to both. If 0 is inside, you can't tell.
- If a model starts in a state that isn't typical, warm it up, and then use `reset_stats!`.
- An interval covers chance. It doesn't cover mistakes in the model.

## If you want more

1. How sure was lesson 7 that two tellers are cheaper than three? Work out the cost of each of 400 days for both, and an interval for the difference.
2. The new form costs money. How many seconds must it save, so that the waits get shorter by at least half a minute? Try several values of `saved`, with an interval for each.
3. What if the form saves time only for every second customer? Change `customer`, and keep the comparison fair.
4. The mean isn't everything. Let `mean_wait` return the **longest** wait of a run, `tellers.wait.stats.max`. How much do the runs differ now, and what does that mean for the number of runs?

**Next:** lesson 9 takes up a question that every supermarket has to answer: one queue for all, or one for each till? You now have the tools to answer it properly.
"""

# ╔═╡ 75241413-0161-4ad1-bdee-44750d2e6cd5
"The mean of a list."
average(list) = sum(list) / length(list)

# ╔═╡ fb041626-7e12-4793-9342-174be38a958c
function my_interval(results)
	margin = 0
	return average(results) - margin, average(results) + margin
end

# ╔═╡ 8ed0074d-c4ee-4e4d-8f64-f4db52ac3049
check_interval(my_interval)

# ╔═╡ 59f6ba01-49a1-4152-b624-2c8544e9e238
"The standard deviation of a list: how far a typical number is from the mean."
function deviation(list)
	middle = average(list)
	sqrt(sum(x -> (x - middle)^2, list) / (length(list) - 1))
end

# ╔═╡ 6addc794-dad1-4144-b48b-010a68f9ca6f
"The margin of the mean, for a 95% confidence interval."
margin(results) = 1.96 * deviation(results) / sqrt(length(results))

# ╔═╡ 80c0474e-2062-46fa-9eea-ad852ed21130
"A number for a table, with a proper minus sign."
rounded(x, digits = 2) = replace(string(round(x; digits)), "-" => "−")

# ╔═╡ 6aa10414-2caa-44d0-a98a-270cbd636730
"Show one run of each bank, with different customers."
function show_pair(number)
	old, new = mean_wait(number), mean_wait(number + 1000; saved = 0.3)
	Markdown.parse("| | Mean wait |\n|:--|--:|\n| Old bank | $(rounded(old)) |\n| New bank | $(rounded(new)) |\n\n" *
		"By this, the **$(new < old ? "new" : "old")** bank is better.")
end

# ╔═╡ 1ca910b9-c1e3-4cf9-b505-be02e22926e8
show_pair(number)

# ╔═╡ bd977e03-2d6e-4bd6-9b8b-26b1da56db80
"How often one run of each bank gives the wrong answer."
function how_often_wrong(pairs = 1000)
	wrong = count(run -> mean_wait(run + 1000; saved = 0.3) > mean_wait(run), 1:pairs)
	Markdown.parse("In $pairs such pairs, the old bank looks better in **$(round(Int, 100 * wrong / pairs))%**.")
end

# ╔═╡ 3e62311d-e12e-4305-a8ef-6d7365834a7c
how_often_wrong()

# ╔═╡ f3bf6148-3f67-4feb-9252-e75dee18c72d
"Draw the intervals of many people, each from their own runs."
function show_intervals(target; people = 40, runs = 100)
	intervals = map(1:people) do person
		results = [mean_wait(20_000 + runs * person + run) for run in 1:runs]
		average(results) - margin(results), average(results) + margin(results)
	end
	interval_chart(intervals, target; x = "Mean wait in minutes")
end

# ╔═╡ 1fc0ec47-67ed-426f-a260-1a0b0d246745
show_intervals(4.0)

# ╔═╡ 0972d91f-8e50-435e-8d10-77c5e9f4152c
"Compare the new bank with the old, with different customers and with the same."
function compare_methods(runs)
	different = [mean_wait(run + 1000; saved = 0.3) - mean_wait(run) for run in 1:runs]
	same = [mean_wait(run; saved = 0.3) - mean_wait(run) for run in 1:runs]
	row(name, d) = "| $name | $(rounded(average(d))) | $(rounded(margin(d))) | $(rounded(average(d) - margin(d))) to $(rounded(average(d) + margin(d))) |\n"
	Markdown.parse("| Customers | New − old | Margin | Interval |\n|:--|--:|--:|--:|\n" *
		row("Different ones", different) * row("The same ones", same))
end

# ╔═╡ 00c71743-5110-4ae7-b198-23a0fac5b40f
compare_methods(100)

# ╔═╡ 4fd22597-ec8e-4458-9372-6feb980b0416
begin
	@process steady_customer(run, i, tellers) begin
		rng = Xoshiro(seed(run, 2, i))
		@with_resource tellers begin
			work(2 + 8 * rand(rng))
		end
	end

	@process endless_arrivals(run, tellers) begin
		rng = Xoshiro(seed(run, 1))
		i = 0
		while true
			i += 1
			@schedule now steady_customer(run, i, tellers)
			work(-3.5 * log(1 - rand(rng)))
		end
	end
end;

# ╔═╡ 03c41cc3-532d-413d-a8be-767fb4d434b8
function my_steady_queue(run, warm_up, measure)
	tellers = Resource(2, "tellers"; history = false)
	@simulation begin
		@schedule at 0 endless_arrivals(run, tellers)
		start_simulation(until = warm_up)
		start_simulation(until = warm_up + measure)
	end
	return tellers.queue_length.stats.mean
end

# ╔═╡ 0d573df9-ae0c-49e3-9946-7be297070d58
"The average queue in the bank that never closes, without the time that it needs to settle down."
function steady_queue(run, warm_up, measure)
	tellers = Resource(2, "tellers"; history = false)
	@simulation begin
		@schedule at 0 endless_arrivals(run, tellers)
		start_simulation(until = warm_up)
		reset_stats!(tellers)
		start_simulation(until = warm_up + measure)
	end
	return tellers.queue_length.stats.mean
end

# ╔═╡ 0c408b77-92a6-4520-b272-0d00b96287f9
check_steady(my_steady_queue, steady_queue)

# ╔═╡ 327dffec-4cd9-4d69-8c5e-b171262d9b23
begin
	@process noted_customer(run, i, tellers, waits) begin
		rng = Xoshiro(seed(run, 2, i))
		arrival = current_time()
		@with_resource tellers begin
			waits[i] = current_time() - arrival
			work(2 + 8 * rand(rng))
		end
	end

	@process noted_arrivals(run, gap, tellers, waits) begin
		rng = Xoshiro(seed(run, 1))
		for i in eachindex(waits)
			@schedule now noted_customer(run, i, tellers, waits)
			i < length(waits) && work(-gap * log(1 - rand(rng)))
		end
	end
end;

# ╔═╡ c4bec4c8-d43d-40d0-bc41-050162005941
"The wait of each customer of a run."
function all_waits(run, n, gap)
	tellers, waits = Resource(2, "tellers"; history = false), zeros(n)
	@simulation begin
		@schedule at 0 noted_arrivals(run, gap, tellers, waits)
		start_simulation()
	end
	return waits
end

# ╔═╡ 983392e5-fa9d-4e89-87f8-adcad20d13aa
@event look(i, tellers, queue) begin
	queue[i] += tellers.queue_length[]
end

# ╔═╡ 205d4993-793b-4cb3-9893-fc3ea44563c3
"Draw the mean length of the queue over time."
function show_settling(; runs = 1000, minutes = 800)
	times = 0:10:minutes
	queue = zeros(length(times))
	for run in 1:runs
		tellers = Resource(2, "tellers"; history = false)
		@simulation begin
			@schedule at 0 endless_arrivals(run, tellers)
			for (i, time) in enumerate(times)
				@schedule at time look(i, tellers, queue)
			end
			start_simulation(until = minutes)
		end
	end
	line_chart(["mean of $runs runs" => (times, queue / runs), "in the long run" => ([0, minutes], [2.75, 2.75])];
	           x = "Minutes since the start", y = "Customers in the queue")
end

# ╔═╡ 392ea510-21c6-415f-95cb-febf8d932ef0
show_settling()

# ╔═╡ 9d95f89b-6c60-41c5-9d46-7254e948982d
"Show the result with a warm-up."
function show_warm_up(warm_up; runs = 1000)
	results = [steady_queue(3000 + run, warm_up, 500) for run in 1:runs]      # typical runs, close to the mean of many more
	low, high = average(results) - margin(results), average(results) + margin(results)
	Markdown.parse("Average queue **$(rounded(average(results)))**, interval **$(rounded(low)) to $(rounded(high))**. " *
		(low <= 2.75 <= high ? "The long-run value of 2.75 is inside." : "The long-run value of 2.75 is **outside**."))
end

# ╔═╡ 3b7f21f0-104b-4b2d-b6ee-f6b73919aa8e
show_warm_up(warm_up)

# ╔═╡ f15ab0fa-89b5-4ccb-aaf7-5ad44ab8773d
"How often an interval from the customers of a single run catches the true mean."
function one_run_intervals(target; runs = 1000)
	caught = count(1:runs) do run
		waits = all_waits(run, 100, 4)
		abs(average(waits) - target) < margin(waits)
	end
	Markdown.parse("Of $runs such intervals, **$(round(Int, 100 * caught / runs))%** catch it.")
end

# ╔═╡ e7856b06-344c-4d71-877f-7b1e4bd4cea5
one_run_intervals(4.0)

# ╔═╡ Cell order:
# ╟─96b95586-5bce-4b72-bd48-c0e4e9131b71
# ╟─0e716b84-3fd1-4651-9d4f-704dd0785eb6
# ╟─ab8ba9ac-3bea-486b-ab85-aaee5ba42d74
# ╠═dbc91f38-63ec-4c7f-a360-9c0acec3d08d
# ╠═f78b2563-b418-453e-9729-843020d2fadb
# ╠═554cacfb-f8f0-4705-b706-82c94991f541
# ╟─9681b15d-05e4-4142-85b8-6604a68b5dad
# ╠═405dd534-aa3f-4d79-ba6b-823ccc8959f7
# ╟─e5a798c7-0547-4d5d-bc7d-db76c056e3c7
# ╟─04fa0d52-2e54-43fa-8a96-07ac484035a8
# ╟─edd5cff1-3694-4035-bf34-9488f52dd36a
# ╟─1ca910b9-c1e3-4cf9-b505-be02e22926e8
# ╟─3e62311d-e12e-4305-a8ef-6d7365834a7c
# ╟─f06f97e5-3dda-4400-88cc-e0a4256ed841
# ╠═fb041626-7e12-4793-9342-174be38a958c
# ╟─8ed0074d-c4ee-4e4d-8f64-f4db52ac3049
# ╟─5d05f01f-3e86-4dbe-b8c7-87bbca772c43
# ╟─5677a178-f37d-4b3c-910e-080faf2a7e20
# ╟─1fc0ec47-67ed-426f-a260-1a0b0d246745
# ╟─b9074b08-3bae-466c-8c88-a6456af23afe
# ╠═aaacbd09-4197-4975-89e4-be44f6a246d9
# ╟─c8bc3b01-06cf-4515-83d0-d40bcb330be0
# ╟─ccee05c8-d948-4ce1-aabd-63adde121e80
# ╟─55ea3eb8-4876-4339-942b-4097c4fc8bcf
# ╠═55e8cf36-f0f1-49ca-9551-f992f8c4bc68
# ╟─5d550c0c-6415-4a9e-9ea6-513e162c13e2
# ╟─70f6a4b4-ac8f-4230-b71c-30dffde7ff61
# ╟─305f0910-a77f-40f1-b524-217cd0075cbe
# ╠═818ed417-679b-494f-9a0f-1b79d00c96cf
# ╟─cb3c99f4-8dbb-41ee-8056-5682a99b66eb
# ╟─11359f37-f9fb-4a7d-8f4b-45c4532a1b72
# ╟─fd87d226-077a-461e-8b58-857236b28651
# ╟─00c71743-5110-4ae7-b198-23a0fac5b40f
# ╟─086c898e-ae12-4beb-bf06-40cccd4897a9
# ╟─392ea510-21c6-415f-95cb-febf8d932ef0
# ╟─af1983bb-b73c-49c4-9cf3-4a02f7a0af23
# ╠═03c41cc3-532d-413d-a8be-767fb4d434b8
# ╟─0c408b77-92a6-4520-b272-0d00b96287f9
# ╟─7f0e8045-8ce1-42b5-9faf-ffd26651eac1
# ╟─75698bfc-9ee9-406d-a2f9-f85f086da9f6
# ╟─528aaed6-b5fd-4360-94cd-3cda0fa7aa28
# ╟─3b7f21f0-104b-4b2d-b6ee-f6b73919aa8e
# ╟─67c0e509-7f09-43dc-8e87-65856ec549a9
# ╟─e7856b06-344c-4d71-877f-7b1e4bd4cea5
# ╟─625addbc-d39c-4250-8cd7-4e95fd91fc76
# ╟─2620fb02-e53d-4416-ad99-9c1b27051a9d
# ╟─75241413-0161-4ad1-bdee-44750d2e6cd5
# ╟─59f6ba01-49a1-4152-b624-2c8544e9e238
# ╟─6addc794-dad1-4144-b48b-010a68f9ca6f
# ╟─80c0474e-2062-46fa-9eea-ad852ed21130
# ╟─6aa10414-2caa-44d0-a98a-270cbd636730
# ╟─bd977e03-2d6e-4bd6-9b8b-26b1da56db80
# ╟─f3bf6148-3f67-4feb-9252-e75dee18c72d
# ╟─0972d91f-8e50-435e-8d10-77c5e9f4152c
# ╟─4fd22597-ec8e-4458-9372-6feb980b0416
# ╟─0d573df9-ae0c-49e3-9946-7be297070d58
# ╟─327dffec-4cd9-4d69-8c5e-b171262d9b23
# ╟─c4bec4c8-d43d-40d0-bc41-050162005941
# ╟─983392e5-fa9d-4e89-87f8-adcad20d13aa
# ╟─205d4993-793b-4cb3-9893-fc3ea44563c3
# ╟─9d95f89b-6c60-41c5-9d46-7254e948982d
# ╟─f15ab0fa-89b5-4ccb-aaf7-5ad44ab8773d
