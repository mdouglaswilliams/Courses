### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Joining the two engines"
#> description = "Lesson 5 of Why are software projects late?: a simulation that asks rules for a decision, and why no time may pass while they think"

using Markdown
using InteractiveUtils

# ╔═╡ ba07642d-96a7-4c91-b355-6f5a5aca73a0
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom, Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "05-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 5a467a4f-9ad1-4b5d-a11c-1ebd9a3b7a30
md"""
# Joining the two engines

*Why are software projects late?, lesson 5 of 6. About an hour.*

You have projects that ask for people, and wait (lesson 3). And you have rules that decide who gets them (lesson 4). The projects live in EventLoom, where time passes. The rules live in Retiform, where there is no time at all. **How do the two work together, and what can go wrong between them?**

By the end you will be able to:

- let a simulation ask rules for a decision, and act on it;
- give each part of a model its own facts;
- say where time may pass, and where it may not;
- recognize two processes that wait for each other.

**Before you start:** do lessons 3 and 4. Their processes and rules come back here.
"""

# ╔═╡ 49fa4c8e-0513-4f02-aef7-62eddbc0c452
TableOfContents(title = "Lesson 5")

# ╔═╡ 2505670b-eceb-49e0-be18-d05dfa09b82d
md"""
## 1. Who knows what?

| | EventLoom | Retiform |
|:--|:--|:--|
| Knows | the time, and who works on what | who wants how many people, and who has them |
| Doesn't know | who should get somebody | that there is a clock |
| Consists of | processes, which send messages | rules, which change facts |

Between them stands the **area**. To the projects, it is a process like any other. But when it has to decide something, it asks its rules.

### Exercise 1: one request

The website has all three developers, and the bank asks for two. These six steps follow, but not in this order:

- **A**: The rules run until none of them is ready.
- **B**: The website counts what three people have done, and goes on with one.
- **C**: The bank sends a request to the area.
- **D**: The area sends a message to each project whose people have changed.
- **E**: The area looks at who has how many people now, and who had them before.
- **F**: The request becomes a fact.
"""

# ╔═╡ f510b45d-918f-4d77-a516-521132974a84
my_order = [:C, missing, missing, missing, missing, missing]

# ╔═╡ 1dbade27-04d7-4558-88fa-b4240b2fa0c8
check_order(my_order)

# ╔═╡ faaaa24b-c3fd-4766-beab-78f358b7a916
solution(md"""
```julia
my_order = [:C, :F, :A, :E, :D, :B]
```
""")

# ╔═╡ ed8af278-2fa1-40d5-bf62-308eff9aa4d5
md"""
You know C and B from lesson 3, and A from lesson 4. What is missing is the middle: F, E and D.

## 2. What has changed?

The rules of lesson 4 change facts, and that's all. But one request can change the people of **several** projects, and all of them have to know. So the area compares two tables: who had how many people before, and who has them now.

### Exercise 2: find the changes

`before` and `after` are tables, with the name of a project and its number of people:

```julia
before = Dict(:web => 3)
after  = Dict(:web => 1, :bank => 2)
```

Return a list with a pair for each project whose number has changed, with the **new** number. Here that is `[:web => 1, :bank => 2]`. The order doesn't matter.

- A project can be in only one of the tables. Then it has nobody in the other one. `get(after, name, 0)` looks up a name, and gives 0 if it isn't there.
- `union(keys(before), keys(after))` are the names in both tables, each of them once.
- `[name => 1 for name in names if …]` makes a list of pairs.
"""

# ╔═╡ 6939fff2-82dd-4a54-8c0e-afd64fc6ca98
function my_changes(before, after)
	return missing
end

# ╔═╡ 2e261438-9c9a-4956-b1ec-0f02dd3bf90d
check_changes(my_changes)

# ╔═╡ cd27dd13-1efc-4d72-81cb-84a4d6ef307a
solution(md"""
```julia
function my_changes(before, after)
	names = union(keys(before), keys(after))
	return [name => get(after, name, 0) for name in names
	        if get(after, name, 0) != get(before, name, 0)]
end
```
""")

# ╔═╡ 60ea309a-1de9-4bc6-844c-39ddadc1865a
md"""
The project that is **gone** is easy to forget. When the bank gives its people back, the rules remove the fact about it. But in lesson 3, a project waits for an answer, `staff(0)`, before it goes on. Without the answer, it would wait for ever.

From here on, the lesson uses its own copy, `changes`. It puts those who lose somebody first.

## 3. An office for each area

Managers, developers and testers are three areas, and each needs its own facts. In Retiform, a set of facts with its rules is an `Inference`. We call it the area's **office**:
"""

# ╔═╡ 27155d39-5c76-49ee-b6b5-72d85e7adeb8
function new_office(people)
	office = Inference()
	@inference office begin
		activate(policy)
		@posit staff(0, $people)
	end
	return office
end

# ╔═╡ 29be8b09-0a25-4056-a766-86f291f84d30
md"""
- `policy` are the rules of lesson 4, without any change.
- `@inference office begin … end` opens this office. Until `end`, `@posit`, `retract` and the rules work with **its** facts. Then the office is closed again.
- Inside `@posit`, a word stands for itself. `$people` is the value of the variable.

### Exercise 3: ask the rules

Write the middle of this function. Open the office, add the fact `request(…)` with the name, the importance and the change, and let the rules run with `start_inference()`.
"""

# ╔═╡ 8a750e71-cacd-4359-9b31-b6cd06de8ec2
function my_ask(office, name, importance, change)
	before = who_has(office)
	# Your turn
	return changes(before, who_has(office))
end

# ╔═╡ 4da35f04-07e1-476a-ad1d-8848e2a999f1
check_ask(my_ask, new_office)

# ╔═╡ 6e9207ca-e2be-4d31-a83c-81e55810a1d3
solution(md"""
Replace the comment with this:

```julia
	@inference office begin
		@posit request($name, $importance, $change)
		start_inference()
	end
```
""")

# ╔═╡ ac896af6-5899-449a-bac7-1d6b61de985c
md"""
Look at what the function does **not** need: the time. From outside, the rules are just a function. You ask, and get an answer at the same moment.

## 4. The area

Now the process that stands between the two. `projects` is a table that says which process belongs to a name. The rules only know names, but a message needs a process.

### Exercise 4: tell everybody

The area accepts a request, and asks its rules. Write what comes then: go through the list `changed`, and send each project in it the message `staff(n)`.

`for (name, n) in changed` goes through a list of pairs.
"""

# ╔═╡ d4962471-2732-442f-b6e7-a6c92519ca0b
solution(md"""
Replace the comment with this:

```julia
		for (name, n) in changed
			@send projects[name] staff(n)
		end
```

It has to stand **after** the `end` of `@accept`. Inside, the project would still be waiting for the area's answer, and couldn't listen.
""")

# ╔═╡ e419cc2d-21b3-4dbc-a2f8-946b5a003ad5
md"""
## 5. The company of lesson 1

Do you remember part 3 of lesson 1? Two projects of 10,000 lines share **one** manager. The website is routine, and starts on day 0. The bank is critical, and starts on day 5. Developers and testers are unlimited.

**Predict first:** the planning takes one manager 32 days. On which day is the planning of the website done?
"""

# ╔═╡ 25bdf6c6-5350-4704-a522-55d400df0ea1
md"""
On day 65. The website plans for 5 days. Then the bank takes the manager for 32 days, until day 37. And then there are still 27 days of planning left.

Alone, each of them would be 51 days late, as you know from lesson 3. The bank still is. But the website is now 83 days late, which is 32 days more. These are the numbers of lesson 1.

And what about a whole company? Here are five of them, each with 20 random projects, 20 managers, 100 developers and 50 testers. The last columns compare them with the model:
"""

# ╔═╡ 905bde70-150a-47d0-9481-d0f2f98fd8bb
md"""
It is the same, project by project. (In company 4, one enormous project takes everybody, as in part 5 of lesson 1.) So you have built the whole model of this course: the formulas of lesson 2, the projects of lesson 3, the policy of lesson 4, and now the areas that hold it all together.

## 6. The trap

The area asks the rules, waits until they are done, and **then** sends the messages. Isn't that a detour? A rule could send the message itself, as soon as it has given somebody away. In the first program of this model, in 2011, the rules did just that.

We have tried it. Each rule ends with a call to the project, and the list `changed` isn't needed any more. We ran it with random companies, and it gave **exactly** the same results. So it's fine?

Then somebody makes the model a little more realistic: a call takes half a day. So the rule waits for half a day, and only then goes on.

Take two small offices. One manager works for `web`, and `shop` is waiting for that manager. On day 10, `web` gives the manager back. A little later on the same day, the bank asks the **developers'** office for two of its three people. This is how it ends if no time passes:
"""

# ╔═╡ 9ae7f931-a6f4-4afd-9215-83e448558023
md"""
**Predict first:** and if a call takes half a day?
"""

# ╔═╡ c9f123ba-dfd9-42d3-8d3c-8c0386816ce0
md"""
The shop's project has moved into the **developers'** office! There, it has one person, and nobody knows from where. The developers' office has two different facts about its staff. And among the managers, the shop is still waiting, although somebody is free.

How can that happen? Retiform has only **one** office open at a time. `@inference` opens one, and closes it at the end.

| Day | Managers | Developers | Open |
|--:|:--|:--|:--|
| 10 | `web` gives the manager back. `release` calls `web`, and waits | | managers |
| 10.2 | | the bank asks, and the office is opened | developers |
| 10.5 | the call is over, and `give` gives the manager to the shop | the call to the bank isn't over | **developers** |

The rule `give` still believes that it is in the managers' office, and writes down its facts in the wrong one. Nothing stops. Retiform only prints a warning, *Assertion not found in current environment*. (We have hidden it here.)

And it happens only if two areas have something to do on the same half day. With one area, or with two that are seldom busy, every test passes.

### Exercise 5: where may time pass?

Our area does three things: it accepts a request, asks the rules, and sends the messages. Suppose that half a day passes at one of these places. Are the facts of the two offices `:right` in the end, or `:mixed_up`?

- **before**: after the request has come, and before the office is opened;
- **inside**: while the rules run;
- **after**: when the office is closed, and before the messages are sent.
"""

# ╔═╡ 5ab8c46a-e2ef-44b4-a487-5c9a805ca88e
my_pause = (before = missing, inside = missing, after = missing)

# ╔═╡ bf42e9c9-b876-4abf-8bec-60ac20dda190
check_pause(my_pause)

# ╔═╡ cfbf16dd-fccc-4dd3-97d5-26e19b02397d
solution(md"""
```julia
my_pause = (before = :right, inside = :mixed_up, after = :right)
```

You can try it: `show_offices(two_offices; before = 0.5)`, and the same with `after`.
""")

# ╔═╡ a41b208d-e664-420b-acb4-297cf56264b5
md"""
This isn't only about Retiform. Whenever a program is in the middle of changing something that others use too, nobody else may come in between. So let the rules **decide** and the processes **act**, and keep the two apart.

## 7. Three common mistakes

**Telling only the one who asked.** This area sends one message, to the project that has sent the request:
"""

# ╔═╡ f6797e3c-df41-45ae-a361-e11fe613baae
md"""
Nobody tells the website on day 5 that its manager is gone. So for 27 days, one manager does the work of two, and the website is done with its planning on day 32, as if nothing had happened. Then it gives back a manager that it doesn't have, by the accounts of the office. So it ends up with **−1** people, and the run stops with *@else in needs a delay of 0 or more*.

That message says nothing about the real mistake, which happened 27 days earlier. Try it in a new cell: `run_company(two_projects, (managers = 1, developers = Inf, testers = Inf); area = forgetful_area)`.

**One office for everybody.** If all three areas shared one office, it would have three facts about the staff. A project that asks for a manager could get a tester, and nobody would notice. That is why `new_office` is called **inside** the process, once for each area.

**Calling each other at the same moment.** A project that sends a request waits until the area accepts it. An area that sends a message waits until the project accepts it. What if both do it at once? Here the bank starts at exactly the moment when the website's planning is done:
"""

# ╔═╡ 8af97a4d-f010-444e-9389-1bf1ebb26f8b
md"""
The website wants to give its manager back, and calls the area. The area has just heard of the bank, and calls the website, to take the manager away. Each of them waits for the other to listen, for ever. The model of lesson 1 would do the same, but it notices, and stops with the error that *developments are stuck*.

It takes an exact coincidence. If the bank starts a second earlier or later, all is well, so with random times you will hardly ever see it. But if all your times are whole days, you may. So always look who is still waiting at the end of a run.

## Summary

- The simulation asks, the rules decide, and the simulation acts. Between them stands a process that knows both.
- Each area has its own facts. `@inference office begin … end` says whose facts are meant.
- A decision can change something for many. Compare before and after, and tell everybody whose number is another one.
- While the rules run, no time may pass. Otherwise somebody else can come in between.
- Two processes that call each other at the same moment wait for ever. Look at who is still waiting in the end.

## If you want more

1. In our company, messages take no time. Let half a day pass between two messages, in the loop of `area`. Now a project can call the area while the area is calling it. How often does a company get stuck?
2. How many people does an area have free, over time? Let the area write it down after each decision, and draw it for the developers of a random company.
3. To change the policy, you only have to change the rules. What would you have to change in the area if projects could also ask for a **certain** person?

**Next:** in the last lesson, all of this becomes your tool. You change the policy, and find out whether your idea really helps. To do that fairly, you need lesson 8 of the first course, *One run is not an answer*.
"""

# ╔═╡ dc1043f8-6fe1-4edc-b99a-8e68f60cdd93
md"## The code behind this lesson"

# ╔═╡ 2701b304-bedf-43b6-9a8a-c2ad8e646975
"Ask the rules of an office. Returns the projects whose people have changed."
function ask(office, name, importance, change)
	before = who_has(office)
	@inference office begin
		@posit request($name, $importance, $change)
		start_inference()
	end
	return changes(before, who_has(office))
end

# ╔═╡ a9c16095-790f-4385-a6a4-4ef486b3d819
@process my_area(people) begin
	office = new_office(people)
	projects = Dict()
	while true
		changed = []
		@accept caller request(name, importance, change) begin
			projects[name] = caller
			changed = ask(office, name, importance, change)
		end
		# Your turn
	end
end

# ╔═╡ 420a34e4-af2f-45e1-917b-6111d5863c63
@process forgetful_area(people) begin
	office = new_office(people)
	while true
		client, number = nothing, 0
		@accept caller request(name, importance, change) begin
			ask(office, name, importance, change)
			client, number = caller, get(who_has(office), name, 0)
		end
		@send client staff(number)
	end
end

# ╔═╡ b61b0df7-e2cb-489f-ba71-a5e5f6843f80
@process area(people) begin
	office = new_office(people)
	projects = Dict()
	while true
		changed = []
		@accept caller request(name, importance, change) begin
			projects[name] = caller
			changed = ask(office, name, importance, change)
		end
		for (name, n) in changed
			@send projects[name] staff(n)
		end
	end
end

# ╔═╡ aad48b28-d581-4e95-9631-e9caf9a4136a
"The project of lesson 3. What is new is that it says its name and its importance."
@process project(name, importance, plan, areas, log) begin
	people = 0
	for (i, activity) in enumerate(plan)
		area = areas[activity.area]
		started = current_time()
		@send area request(name, importance, activity.people - people)
		left = activity.work
		since = current_time()
		while left > 0
			@select begin
				@accept caller staff(new) begin
					left -= people * (current_time() - since)
					people = new
					since = current_time()
				end
				@else in left / people begin
					left = 0
				end
			end
		end
		push!(log, (; project = name, activity = activity.name, activity.days, started, ended = current_time()))
		if i == length(plan) || plan[i + 1].area != activity.area
			@send area request(name, importance, -people)
			@accept caller staff(new) begin
				people = new
			end
		end
	end
end

# ╔═╡ ebc5f403-52b8-4d09-a774-b227fcae9a0a
"The two projects of lesson 1."
two_projects = [(name = :web, importance = 0, start = 0, plan = activity_plan(10)),
	(name = :bank, importance = 2, start = 5, plan = activity_plan(10))];

# ╔═╡ 5f4f3833-9f77-45d3-b132-98657ca8cd02
"Run a company, and return what its projects did, activity by activity. `staff` has the people of each area."
function run_company(projects, staff; area = area)
	log = []
	@simulation begin
		areas = Dict(string(name) => area(people) for (name, people) in pairs(staff))
		for one in values(areas)
			@schedule at 0 one
		end
		for p in projects
			@schedule at p.start project(p.name, p.importance, p.plan, areas, log)
		end
		start_simulation()
	end
	return log
end

# ╔═╡ 2529aad9-6d74-4c8a-ae56-ff93e617773e
check_area(my_area, run_company, two_projects)

# ╔═╡ ae3e567e-d263-4953-a38f-d9801d539df1
show_area_test(my_area, run_company, two_projects)

# ╔═╡ 16d238cc-0ec6-454a-853f-dd90040ce231
show_projects(run_company(two_projects, (managers = 1, developers = Inf, testers = Inf)))

# ╔═╡ 74201d1f-9d81-4e71-9014-baced9090f2e
show_agreement(run_company, 1:5)

# ╔═╡ 17c48d30-9fc1-4477-8078-1bdff0c0ea3c
at_the_same_moment = let
	website, bank = two_projects
	log = run_company([website], (managers = 1, developers = Inf, testers = Inf))
	the_moment = log[1].ended
	run_company([website, (; bank..., start = the_moment)], (managers = 1, developers = Inf, testers = Inf))
end;

# ╔═╡ 03bc3f8b-77cd-4a22-b444-5a96e4dcef4d
show_projects(at_the_same_moment)

# ╔═╡ a5557521-0794-4a4d-a38a-a60c6d9c5958
"One request to an office. `before`, `inside` and `after` say how long something takes at these places."
@process one_request(office, name, importance, change, before, after) begin
	work(before)
	ask(office, name, importance, change)
	work(after)
end

# ╔═╡ f2c03e01-3a32-4518-a26f-adb60f3d72aa
"The two offices of part 6. With `inside`, each rule that moves somebody also calls the project, which takes that long."
function two_offices(; before = 0, inside = 0, after = 0)
	rules = make_policy((name, n) -> inside > 0 && work(inside))
	managers, developers = Inference(), Inference()
	@inference managers begin
		activate(rules)
		@posit staff(1, 0)
		@posit project(web, 1, 1, 1)
		@posit project(shop, 1, 1, 0)
	end
	@inference developers begin
		activate(rules)
		@posit staff(0, 3)
	end
	@simulation begin
		@schedule at 10 one_request(managers, :web, 1, -1, before, after)
		@schedule at 10.2 one_request(developers, :bank, 2, 2, before, after)
		start_simulation()
	end
	return managers, developers
end

# ╔═╡ 9df41414-569c-4422-aaa8-81d90eb0ca18
show_offices(two_offices)

# ╔═╡ 1d2a22c1-2b3c-4bc2-b021-9305d535caa8
show_offices(two_offices; inside = 0.5)

# ╔═╡ Cell order:
# ╟─5a467a4f-9ad1-4b5d-a11c-1ebd9a3b7a30
# ╟─49fa4c8e-0513-4f02-aef7-62eddbc0c452
# ╟─2505670b-eceb-49e0-be18-d05dfa09b82d
# ╠═f510b45d-918f-4d77-a516-521132974a84
# ╟─1dbade27-04d7-4558-88fa-b4240b2fa0c8
# ╟─faaaa24b-c3fd-4766-beab-78f358b7a916
# ╟─ed8af278-2fa1-40d5-bf62-308eff9aa4d5
# ╠═6939fff2-82dd-4a54-8c0e-afd64fc6ca98
# ╟─2e261438-9c9a-4956-b1ec-0f02dd3bf90d
# ╟─cd27dd13-1efc-4d72-81cb-84a4d6ef307a
# ╟─60ea309a-1de9-4bc6-844c-39ddadc1865a
# ╠═27155d39-5c76-49ee-b6b5-72d85e7adeb8
# ╟─29be8b09-0a25-4056-a766-86f291f84d30
# ╠═8a750e71-cacd-4359-9b31-b6cd06de8ec2
# ╟─4da35f04-07e1-476a-ad1d-8848e2a999f1
# ╟─6e9207ca-e2be-4d31-a83c-81e55810a1d3
# ╟─ac896af6-5899-449a-bac7-1d6b61de985c
# ╠═a9c16095-790f-4385-a6a4-4ef486b3d819
# ╟─2529aad9-6d74-4c8a-ae56-ff93e617773e
# ╟─ae3e567e-d263-4953-a38f-d9801d539df1
# ╟─d4962471-2732-442f-b6e7-a6c92519ca0b
# ╟─e419cc2d-21b3-4dbc-a2f8-946b5a003ad5
# ╠═16d238cc-0ec6-454a-853f-dd90040ce231
# ╟─25bdf6c6-5350-4704-a522-55d400df0ea1
# ╟─74201d1f-9d81-4e71-9014-baced9090f2e
# ╟─905bde70-150a-47d0-9481-d0f2f98fd8bb
# ╟─9df41414-569c-4422-aaa8-81d90eb0ca18
# ╟─9ae7f931-a6f4-4afd-9215-83e448558023
# ╟─1d2a22c1-2b3c-4bc2-b021-9305d535caa8
# ╟─c9f123ba-dfd9-42d3-8d3c-8c0386816ce0
# ╠═5ab8c46a-e2ef-44b4-a487-5c9a805ca88e
# ╟─bf42e9c9-b876-4abf-8bec-60ac20dda190
# ╟─cfbf16dd-fccc-4dd3-97d5-26e19b02397d
# ╟─a41b208d-e664-420b-acb4-297cf56264b5
# ╠═420a34e4-af2f-45e1-917b-6111d5863c63
# ╟─f6797e3c-df41-45ae-a361-e11fe613baae
# ╠═17c48d30-9fc1-4477-8078-1bdff0c0ea3c
# ╟─03bc3f8b-77cd-4a22-b444-5a96e4dcef4d
# ╟─8af97a4d-f010-444e-9389-1bf1ebb26f8b
# ╟─dc1043f8-6fe1-4edc-b99a-8e68f60cdd93
# ╠═2701b304-bedf-43b6-9a8a-c2ad8e646975
# ╠═b61b0df7-e2cb-489f-ba71-a5e5f6843f80
# ╠═aad48b28-d581-4e95-9631-e9caf9a4136a
# ╠═ebc5f403-52b8-4d09-a774-b227fcae9a0a
# ╠═5f4f3833-9f77-45d3-b132-98657ca8cd02
# ╠═a5557521-0794-4a4d-a38a-a60c6d9c5958
# ╠═f2c03e01-3a32-4518-a26f-adb60f3d72aa
# ╟─ba07642d-96a7-4c91-b355-6f5a5aca73a0
