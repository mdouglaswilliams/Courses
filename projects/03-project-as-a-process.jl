### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "A project as a process"
#> description = "Lesson 3 of Why are software projects late?: a project that asks for people, works with those it gets, and hears when they change"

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

# ╔═╡ 9b20cc41-75e9-4451-866a-27fe1395090b
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	using PlutoUI: Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "03-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 27514f14-a138-4438-9eb6-fbac31928a25
md"""
# A project as a process

*Why are software projects late?, lesson 3 of 6. About an hour.*

An activity has work for four people, and will take 60 days. On day 20, two of them are sent to a more important project. On day 50, three others come. **When is it done? And how can a program know that, if nobody can tell it on day 0 who will leave?**

In lesson 1, this happened to many projects at once. In this lesson, you build one of them yourself, and check that it does the same as the model.

By the end you will be able to:

- describe a project as a process that asks for people, and waits;
- keep an account of the work that is left while the staff changes;
- check your own model against another one;
- say when more people make a project faster, and when they make it later.

**Before you start:** do lesson 2, and from the first course, *Simulation with EventLoom*, lessons 1, 3, 6 and 10. Above all, you need the ships of lesson 10, with `@send`, `@accept` and `@select`.
"""

# ╔═╡ 9b619d93-7bfb-4760-b819-a267275a5166
TableOfContents(title = "Lesson 3")

# ╔═╡ 6c9b637f-26b6-45c6-af37-19a39d407148
md"""
## 1. Five activities

The formulas of lesson 2 say how much work a whole project is. But not everybody can work on everything. So the model divides a project into five activities, one after the other, and each belongs to one of three **areas** of the company. This is an application of 10,000 lines. A month has 20 working days:
"""

# ╔═╡ 095eae52-e87d-4f4e-a79b-08fcbc14ff2a
show_plan()

# ╔═╡ f7295315-c574-40f4-84c5-79de44bba26c
md"""
How many people does the project ask for? Just enough to be done in the planned days, you might think. But people only come whole. And the company doesn't like to pay people who have nothing to do. So it has a rule:

> Ask for enough people to be done in time, rounded up. But if they would be busy less than **95%** of the time, ask for one fewer, until they are busy enough. (One person is always allowed.)

### Exercise 1: the planning

The planning is 32 person-days of work, and should take 23 days. How many managers does the project ask for? And how many days does the planning really take with them?
"""

# ╔═╡ fbea8d87-f4c7-47ea-9740-426e0f7d1cb6
my_planning = (people = missing, days = missing)

# ╔═╡ e434df2c-0395-44ff-a7f3-0660c170feb3
check_planning(my_planning)

# ╔═╡ c69a73a0-374b-45f5-9d04-56079ba0121e
solution(md"""
```julia
my_planning = (people = 1, days = 32)
```

To be on time, it would take 32 / 23 = 1.4 managers, so 2. They could do 46 person-days in that time, and would be busy for 32 of them, which is about 70%. That is too little. One manager is always busy, but needs 32 days.
""")

# ╔═╡ febdb6cc-03eb-4d62-a24a-e515e4083e7f
md"""
It goes like that in every activity of this project:
"""

# ╔═╡ 0ff18efd-3fbc-43f0-b22b-c3c9d5f007d0
show_people()

# ╔═╡ 958483a3-d676-4557-a054-8e277295e4e0
md"""
So now you know where the 51 days of lesson 1 come from. The project gets everybody it asks for. It just doesn't ask for enough.

## 2. When people come and go

Now take a single activity, with round numbers: 240 person-days of work.

- On day 0, four people start.
- On day 20, two of them leave.
- On day 50, three others join, so there are five.

### Exercise 2: by hand

On which day is it done? Go from one change to the next, as with the ships in the harbor.
"""

# ╔═╡ 9082083d-b7fb-4f76-887a-c1db6f5b9955
my_day = missing

# ╔═╡ 435ffcc5-6b35-4725-a935-17b38b304242
check_done(my_day)

# ╔═╡ f6d5650d-a7d0-41d0-9ab2-45e01f69003a
solution(md"""
| Day | What happens | Person-days left |
|--:|:--|--:|
| 0 | four people start | 240 |
| 20 | two leave, and two stay | 240 − 4 × 20 = 160 |
| 50 | three join, so there are five | 160 − 2 × 30 = 100 |
| 70 | done | 100 − 5 × 20 = 0 |

```julia
my_day = 70
```
""")

# ╔═╡ 705b1771-4661-4051-bc19-047980737dc0
md"""
## 3. An activity that listens

If a process says `work(60)`, it hears nothing for 60 days. So the activity can't *work* in that sense. It waits for whichever comes first: a message that its staff has changed, or the end of the work.

### Exercise 3: what happens when the staff changes?

The message `staff(new)` says how many people the activity has from now on. Three variables have to be right afterwards:

- `left`: the person-days that are left;
- `people`: how many people work on it;
- `since`: the day of the last change.

Write the three lines. Their order matters.
"""

# ╔═╡ eec0ebf8-f983-4d20-9ac1-a49aa9c34168
@process my_activity(person_days, done) begin
	left = person_days
	people = 0                                  # nobody yet
	since = current_time()
	while left > 0
		@select begin
			@accept boss staff(new) begin
				# Your turn
			end
			@else in left / people begin
				left = 0
			end
		end
	end
	push!(done, current_time())
end

# ╔═╡ b43b279a-6a3f-4b86-a381-de5aa8ff0a73
solution(md"""
Replace the comment with this:

```julia
				left -= people * (current_time() - since)
				people = new
				since = current_time()
```

First comes what the **old** people did since the last change. Only then may `people` and `since` change.
""")

# ╔═╡ 6d62f9b2-ba53-466e-8fb6-22d9710a8490
md"""
Look at the line `@else in left / people` again. At first, `people` is 0. In many languages, the program would stop here. In Julia, `240 / 0` is `Inf`, *infinity*. For once, that is exactly what we need: without people, the work is never done, and the activity waits for a message.

And nobody had to know on day 0 what would happen on day 20. The activity always has a day on which it **will** be done if nothing changes. When something changes, it works out a new one.

## 4. A whole project

A project does five such activities. Before each one, it asks an area for people. Here is the first new rule: it says how many **more** it needs than it has. If the next activity is in the same area, the people stay. If not, it gives them back. This is what it asks for in the end, from the last table:

| Activity | Developers needed |
|:--|--:|
| Architecture | 2 |
| Detailed design | 3 |
| Coding | 3 |
| System test | none, but testers |

### Exercise 4: what does it say?

Write the four numbers that the project sends to the **developers'** area: one before each of these three activities, and one after the coding. A number below 0 gives people back.
"""

# ╔═╡ 9479ee68-0de3-440e-8a82-047aa4e5b0b8
my_requests = [2, missing, missing, missing]

# ╔═╡ a4d64fd1-09ac-49be-a055-a8c5b6c52b53
check_requests(my_requests)

# ╔═╡ 50033204-ec0a-45b5-a39f-7ee43ed98205
solution(md"""
```julia
my_requests = [2, 1, 0, -3]
```
""")

# ╔═╡ d8dac04d-59c2-4bd5-8fc4-77d8b9d1c332
md"""
In the code, this is `activity.people - people`: what it needs, less what it has. You know the middle part, as it is your activity:
"""

# ╔═╡ 09c50a29-eb0a-4893-980e-36a0266e2f60
@process project(plan, areas, log) begin
	people = 0
	for (i, activity) in enumerate(plan)
		area = areas[activity.area]
		started = current_time()
		@send area request(activity.people - people)

		left = activity.work                        # exercise 3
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
		push!(log, (; activity.name, started, ended = current_time()))

		if i == length(plan) || plan[i + 1].area != activity.area
			@send area request(-people)             # give them back
			@accept caller staff(new) begin
				people = new
			end
		end
	end
end

# ╔═╡ 9f9de632-36fc-4348-947f-33c07d20e658
md"""
It needs somebody to talk to. This area is as simple as it can be. It has one project, and gives it what it wants, up to a limit:
"""

# ╔═╡ d660adfe-815a-434d-8197-ce01d9685e1b
@process simple_area(limit) begin
	given = 0
	while true
		client = nothing
		@accept caller request(change) begin
			client = caller
			given = min(given + change, limit)
		end
		@send client staff(given)
	end
end

# ╔═╡ f6c81497-90c9-4034-86da-57c98f957fce
md"""
The area answers in two steps. First it accepts the request, and lets the project go on. Then it sends a message of its own. If it sent its message inside the `@accept` block, each of them would wait for the other, as in lesson 10 of the first course.

Here is the project from part 1. There are as many people as it asks for:
"""

# ╔═╡ a1fa0551-50f5-421a-bc38-3218985f5e0c
md"""
There they are, the 51 days of lesson 1.

**Predict first:** how late is the project if the company has only **two** developers, and not three?
"""

# ╔═╡ 2d96e4a0-7fcc-4abf-818f-cb9ae68dbbfb
md"""
The architecture needs no more than two, so nothing changes there. But the detailed design and the coding take one and a half times as long, and the delay doubles, to 104 days. One missing person is enough for that.

## 5. Is it the same as the model?

Our project gives 51 days, and so does the model. But one number can agree by chance. So try projects of other kinds and sizes, and with other limits. *Staff* is the number of developers that the company has, and *any* means as many as needed. The last two columns say how many days late they are: in our project, and in the model of lesson 1, where the areas decide with rules:
"""

# ╔═╡ fbaf9088-d0e1-4771-84e2-f6255bf68346
md"""
They agree everywhere. That doesn't show that the model is **right**. Both make the same assumptions, and both could be wrong in the same way. (Remember the 2.0 of lesson 2.) But it shows that you have understood what it does.

What is still missing is an area that decides between **several** projects. That is the next lesson.

## 6. What the model leaves out

In the model, somebody who joins on day 50 works like all the others from the first hour. In reality, newcomers have to learn what the project is about, and somebody has to explain it to them, who can't work meanwhile.

Let us put that in. Each newcomer costs the team some **days of work**. We simply add them to what is left.

### Exercise 5: learning

Write a function that returns the extra work, in person-days, when a team grows from `old` to `new` people, and each newcomer costs `days`. If the team gets smaller, nobody has to learn.
"""

# ╔═╡ 512b8161-1ea6-4ada-b75e-b8c5b7db9508
function my_learning(old, new, days)
	return missing
end

# ╔═╡ 4621dda5-60c4-41f1-8ed3-7f544521d702
check_learning(my_learning)

# ╔═╡ 4bc507eb-0e72-4416-8748-218af1378379
solution(md"""
```julia
function my_learning(old, new, days)
	return days * max(0, new - old)
end
```
""")

# ╔═╡ 032c6de4-c5f9-4f2a-a0e4-4b06f7ca46db
md"""
In the activity, that is one more line, `left += learning(people, new, days)`. Only those who are there from the beginning don't count, as their learning is part of the plan.

Now the activity of part 2, with 240 person-days and four people. It would be done on day 60. That is too late, and the company sends **four more people**, so the team is twice as large.

**Predict first:** each newcomer costs 20 days of work. Until which day does it help to send them?
"""

# ╔═╡ f2c47937-c013-44ed-ae80-ab179d55e131
md"Days of work that each newcomer costs: $(@bind cost Slider(0:5:40; default = 20, show_value = true))"

# ╔═╡ ad53100b-87c9-4909-8029-96ed259b2ca1
md"""
With 20 days, it helps until day 40. After that, the activity is done **later** than without them. Move the slider: with 30 days, it only helps until day 30.

There is a simple rule behind it. **More people help only if the activity would still go on for more days than a newcomer costs.** On day 40, there are 20 days to go, and a newcomer costs 20. It doesn't even matter how many people you send.

In 1975, Fred Brooks wrote: *"Adding manpower to a late software project makes it later."* He said himself that this is much too simple. But now you can say when it is true: when it is late enough. And that is just when people usually get sent.

Our model leaves this out. Whenever its rules move somebody from one project to another, it costs nothing. So in reality, moving people around would do **more** harm than lesson 1 shows.

## 7. Three common mistakes

**A process that doesn't listen.** This activity takes its people on day 0, and then it works:
"""

# ╔═╡ 0d46ba9d-c728-46ca-a94a-85d583990c06
@process deaf_activity(person_days, done) begin
	people = @accept boss staff(new) begin new end
	work(person_days / people)
	push!(done, current_time())
end

# ╔═╡ 77c99b24-3473-4814-8a3c-0ea847cf9945
md"""
Try it with `run_activity(deaf_activity, 240, [0 => 4, 20 => 2])` in a new cell. The boss sends the message on day 20, and waits for somebody to listen. But the activity goes on as if it still had four people, and ends on day 60. Then the run stops with the error that it *has terminated, so it can't accept staff*.

Here you were lucky. If the activity listened again later, it would hear the message too late, and there would be no error at all, only a wrong result. That is why you worked out an example by hand first.

**The number, or the difference?** The project asks for a **change**, such as 1 more. The area answers with the **number** that it has from now on, such as 3. Both are fine, but you have to know which one a message means. If the project asked for 3 when it has 2, it would end up with 5.

**Planning the end.** It is tempting to work out the last day at the beginning, and to put it into a list. But it is right only until something changes. Keep the work that is left, and work out the day again each time.

## Summary

- A project is a process. It asks for people, works with those it gets, and gives them back.
- Describe the work, and not the time. The days left are the work left, divided by the people.
- When the staff changes, first count what the old people did. Then take the new number.
- A project can be late because it asks for too few people, or because it doesn't get them.
- If you build a model again and get the same results, you have understood it. That doesn't make it right.
- Newcomers help only if the work goes on for longer than they cost.

## If you want more

1. In the plan, `people` comes from the rule of 95%. Make a plan with one more person in each activity: `[(; a..., people = a.people + 1) for a in activity_plan(10)]`. How late is the project now? What does the company pay for that?
2. When somebody leaves, what they know is gone too. Change `my_learning` so that this costs something as well. What does it change for a team from which two people are borrowed for 10 days?
3. In a larger team, people also have to talk to each other. Let everybody lose 2% of their time for each other person in the team. What is the best size of a team for 240 person-days?

**Source:** F. P. Brooks, *The Mythical Man-Month*, Addison-Wesley, 1975.

**Next:** our area has one project, and says yes until nobody is left. A real one has many, and somebody has to decide who gets the people, and from whom they are taken. In lesson 4, you read such a policy as a list of rules. From the second course, *Rules with Retiform*, do lessons 1, 2, 4 and 6 before you go on.
"""

# ╔═╡ 14093e85-5ec0-47a4-8e37-4bd2f7ee22d2
md"## The code behind this lesson"

# ╔═╡ b71e5aeb-87e6-4016-93ee-d149419db2a8
"Tells an activity how many people it has. `plan` is a list of pairs, `day => people`."
@process boss(activity, plan, done) begin
	for (day, people) in plan
		work(day - current_time())
		isempty(done) || break                      # nobody is listening any more
		@send activity staff(people)
	end
end

# ╔═╡ 7353a1c6-988c-4560-97fe-4725e4bdd396
"The day on which an activity is done, or `NaN` if it never is."
function run_activity(activity, person_days, plan)
	done = Float64[]
	@simulation begin
		the_activity = activity(person_days, done)
		@schedule at 0 the_activity
		@schedule at 0 boss(the_activity, plan, done)
		start_simulation()
	end
	return isempty(done) ? NaN : done[1]
end

# ╔═╡ 10214360-2303-4161-b9a2-56fc815cffd6
check_activity(my_activity, run_activity)

# ╔═╡ 024c8b49-9894-4c1e-9dbe-57b3f9cbe1f5
show_activity(my_activity, run_activity)

# ╔═╡ 2c436f18-161b-4367-bbe9-38b532a4ee08
"The days on which each activity of a project starts and ends."
function run_project(plan; developers = Inf)
	log = []
	@simulation begin
		areas = Dict("managers" => simple_area(Inf), "developers" => simple_area(developers), "testers" => simple_area(Inf))
		for area in values(areas)
			@schedule at 0 area
		end
		@schedule at 0 project(plan, areas, log)
		start_simulation()
	end
	return log
end

# ╔═╡ dc4a0618-3272-46ba-9168-106c96a9fb98
show_log(run_project(activity_plan(10)), activity_plan(10))

# ╔═╡ 9b04c198-642e-4e98-bc0c-d1e577e01a5b
show_log(run_project(activity_plan(10); developers = 2), activity_plan(10))

# ╔═╡ a920c74e-e5d1-4392-9967-04dce5afb5ee
"How many days late a project is, over all of its activities."
function our_late(thousands, type, developers)
	plan = activity_plan(thousands, type)
	log = run_project(plan; developers)
	return sum(l.ended - l.started - a.days for (l, a) in zip(log, plan))
end

# ╔═╡ 4a5afe01-307d-492d-a764-32056340eca7
show_agreement(our_late)

# ╔═╡ 9e1d9b5f-99e5-46dd-9ad4-86abfab09521
@process learning_activity(person_days, done, learning, cost) begin
	left = person_days
	people = 0
	since = current_time()
	while left > 0
		@select begin
			@accept boss staff(new) begin
				left -= people * (current_time() - since)
				if people > 0                       # those who start it are no newcomers
					left += learning(people, new, cost)
				end
				people = new
				since = current_time()
			end
			@else in left / people begin
				left = 0
			end
		end
	end
	push!(done, current_time())
end

# ╔═╡ e4b6f2b1-2fc7-4290-b514-2ce4b5e4fac6
"The day on which an activity is done if newcomers have to learn."
run_learning(learning, person_days, plan, cost) =
	run_activity((work, done) -> learning_activity(work, done, learning, cost), person_days, plan)

# ╔═╡ e22484fc-78e8-4859-a9e3-88e8a7b84963
show_joining(run_learning, cost)

# ╔═╡ Cell order:
# ╟─27514f14-a138-4438-9eb6-fbac31928a25
# ╟─9b619d93-7bfb-4760-b819-a267275a5166
# ╟─6c9b637f-26b6-45c6-af37-19a39d407148
# ╟─095eae52-e87d-4f4e-a79b-08fcbc14ff2a
# ╟─f7295315-c574-40f4-84c5-79de44bba26c
# ╠═fbea8d87-f4c7-47ea-9740-426e0f7d1cb6
# ╟─e434df2c-0395-44ff-a7f3-0660c170feb3
# ╟─c69a73a0-374b-45f5-9d04-56079ba0121e
# ╟─febdb6cc-03eb-4d62-a24a-e515e4083e7f
# ╟─0ff18efd-3fbc-43f0-b22b-c3c9d5f007d0
# ╟─958483a3-d676-4557-a054-8e277295e4e0
# ╠═9082083d-b7fb-4f76-887a-c1db6f5b9955
# ╟─435ffcc5-6b35-4725-a935-17b38b304242
# ╟─f6d5650d-a7d0-41d0-9ab2-45e01f69003a
# ╟─705b1771-4661-4051-bc19-047980737dc0
# ╠═eec0ebf8-f983-4d20-9ac1-a49aa9c34168
# ╟─10214360-2303-4161-b9a2-56fc815cffd6
# ╟─024c8b49-9894-4c1e-9dbe-57b3f9cbe1f5
# ╟─b43b279a-6a3f-4b86-a381-de5aa8ff0a73
# ╟─6d62f9b2-ba53-466e-8fb6-22d9710a8490
# ╠═9479ee68-0de3-440e-8a82-047aa4e5b0b8
# ╟─a4d64fd1-09ac-49be-a055-a8c5b6c52b53
# ╟─50033204-ec0a-45b5-a39f-7ee43ed98205
# ╟─d8dac04d-59c2-4bd5-8fc4-77d8b9d1c332
# ╠═09c50a29-eb0a-4893-980e-36a0266e2f60
# ╟─9f9de632-36fc-4348-947f-33c07d20e658
# ╠═d660adfe-815a-434d-8197-ce01d9685e1b
# ╟─f6c81497-90c9-4034-86da-57c98f957fce
# ╠═dc4a0618-3272-46ba-9168-106c96a9fb98
# ╟─a1fa0551-50f5-421a-bc38-3218985f5e0c
# ╠═9b04c198-642e-4e98-bc0c-d1e577e01a5b
# ╟─2d96e4a0-7fcc-4abf-818f-cb9ae68dbbfb
# ╟─4a5afe01-307d-492d-a764-32056340eca7
# ╟─fbaf9088-d0e1-4771-84e2-f6255bf68346
# ╠═512b8161-1ea6-4ada-b75e-b8c5b7db9508
# ╟─4621dda5-60c4-41f1-8ed3-7f544521d702
# ╟─4bc507eb-0e72-4416-8748-218af1378379
# ╟─032c6de4-c5f9-4f2a-a0e4-4b06f7ca46db
# ╟─f2c47937-c013-44ed-ae80-ab179d55e131
# ╟─e22484fc-78e8-4859-a9e3-88e8a7b84963
# ╟─ad53100b-87c9-4909-8029-96ed259b2ca1
# ╠═0d46ba9d-c728-46ca-a94a-85d583990c06
# ╟─77c99b24-3473-4814-8a3c-0ea847cf9945
# ╟─14093e85-5ec0-47a4-8e37-4bd2f7ee22d2
# ╠═b71e5aeb-87e6-4016-93ee-d149419db2a8
# ╠═7353a1c6-988c-4560-97fe-4725e4bdd396
# ╠═2c436f18-161b-4367-bbe9-38b532a4ee08
# ╠═a920c74e-e5d1-4392-9967-04dce5afb5ee
# ╠═9e1d9b5f-99e5-46dd-9ad4-86abfab09521
# ╠═e4b6f2b1-2fc7-4290-b514-2ce4b5e4fac6
# ╟─9b20cc41-75e9-4451-866a-27fe1395090b
