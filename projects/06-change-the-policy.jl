### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Project: change the policy, and find out whether it helps"
#> description = "Lesson 6 of Why are software projects late?: a project in five steps, from an idea to three sentences for the head of a company"

using Markdown
using InteractiveUtils

# ╔═╡ 9bb4e2f5-9c9c-465a-bf8b-e68fe3e1069e
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom, Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "06-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 68323308-0bdf-429f-b70b-6cf38dc127fa
md"""
# Project: change the policy

*Why are software projects late?, lesson 6 of 6. An hour or two.*

The head of a software company writes to you:

> We have 20 managers, 100 developers and 50 testers, and our projects are late. My deputy says: "The worst thing is that we keep taking people away from projects. Let's stop that." You told me at lunch that you have another idea. I will change our policy **once**, and not every month. **What should I do?**

You have a model of such a company, and you know how it works. In this lesson, you use it. You go the whole way in five steps, from an idea to three sentences that somebody can act on.

**Before you start:** do lessons 3 to 5, and from the first course, *Simulation with EventLoom*, lesson 8, *One run is not an answer*. You need its intervals, and the trick with the pairs.
"""

# ╔═╡ 79a80e89-d7ea-40a6-812a-9d237c167324
TableOfContents(title = "Lesson 6")

# ╔═╡ 303d7888-8250-462c-8de8-e47c99d91ff5
md"""
## Step 1: an idea, and a question

This is the policy of today, from lesson 4:

- People who are free go to the most important project that is waiting. **Among equally important ones, the one that wants the most goes first.**
- If nobody is free, people are taken from a less important project.

Your idea is about the part in bold: **the one that wants the fewest should go first.** Why could that help? Try it by hand first.

### Exercise 1: two projects are waiting

Ten developers have just become free. Two projects are waiting for them, and both are equally important:

| Project | Wants | Takes, with these people |
|:--|--:|--:|
| `big` | 10 | 100 days |
| `small` | 2 | 20 days |

- **Largest first**: by how many days is `small` late?
- **Smallest first**: by how many days is `big` late? As long as `small` needs its two people, `big` works with the other eight.
"""

# ╔═╡ 26132f84-1950-41cc-b820-6cc86ae9ea9f
my_case = (largest_first = missing, smallest_first = missing)

# ╔═╡ 30eae935-70fb-400a-8cac-e7a031f1ec9d
check_case(my_case)

# ╔═╡ 421d8492-25f8-43b9-b05d-2c67f3d102ac
solution(md"""
```julia
my_case = (largest_first = 100, smallest_first = 4)
```

- **Largest first**: `big` has all ten for 100 days, and only then can `small` start.
- **Smallest first**: in 20 days, eight people do 160 of the 1,000 person-days of `big`. Then it gets all ten, and needs 840 / 10 = 84 more days. So it is done on day 104, and not 100.
""")

# ╔═╡ 60a9c51f-3aa9-43ff-9873-42ea1cb89985
md"""
That looks good. But it is one case, and you have chosen it yourself. In a real company, small projects keep coming, and the big one could wait again and again. So you need the model.

Before you run anything, write down the question, so that you can't change it later when you have seen the results:

> By how many days does the **mean delay** of a project change if the smallest goes first, in a company with the same people and the same projects? And do the **critical** projects lose anything?

And the same question for the idea of the deputy.

Also decide **now** how many companies you will look at. Here, it's 200. If you stop as soon as you like the result, chance has answered your question.

## Step 2: change one rule

### Exercise 2: the smallest first

This is the rule `give`, as it is today. Change it, so that among **equally important** projects, the one that wants the fewest people goes first. The importance still comes before everything else.
"""

# ╔═╡ 96eba515-6899-4ae2-89e6-bb479c650652
my_give = let
	rules = Ruleset()
	@rule (give, rules) begin
		_staff = staff(_given, _free > 0)
		_project = project(_name, _importance, _wants, _has < _wants)
		no(project(_, _importance_2,
			_wants_2:(_importance_2 > _importance ||
				(_importance_2 == _importance && _wants_2 > _wants)),
			_has_2 < _wants_2))
	=>
		n = min(_wants - _has, _free)
		@replace(_project, project(_name, _importance, _wants, $(_has + n)))
		@replace(_staff, staff($(_given + n), $(_free - n)))
	end
	rules
end;

# ╔═╡ 4e34440d-fd2b-4100-afa0-b446e07055be
check_give(my_give)

# ╔═╡ ecffcab8-184d-40ce-ab3a-611b79175181
show_give(my_give)

# ╔═╡ 5d13205e-13ec-4161-b0b8-ae533cb59c13
solution(md"""
Change `_wants_2 > _wants` to `_wants_2 < _wants`:

```julia
(_importance_2 == _importance && _wants_2 < _wants)),
```

Now another project goes first if it wants **fewer**.
""")

# ╔═╡ 6d66910c-2673-4784-a85e-c2b6d077e602
md"""
The idea of the deputy is even easier: leave out the rule `take`. Who has people keeps them until the activity is done.

So there are three policies. Each of them is a list of rules, and the lesson has its own copies: `largest_first` (today), `smallest_first` (yours) and `nobody_taken` (the deputy's).

## Step 3: compare them fairly

One company can have a good year by chance. So take 200 companies, with 20 random projects each. And let all three policies have **the same** companies. This is today's policy:
"""

# ╔═╡ da57134b-f9a8-4bda-9b09-05382bc39b9e
md"""
The company is right: its projects are late. The mean is much larger than the delay of most projects, as a few enormous projects hold up everybody else. You know that from lesson 1. So be careful with this mean, as a few companies decide it.

Now the other two. When you have done exercise 2, you can also run your own rule: write `with_give(my_give)` instead of `smallest_first`. The numbers should stay the same.
"""

# ╔═╡ 2bc310af-6261-44c9-a72c-e142615b5d5c
md"""
### Exercise 3: the interval

`old` and `new` are lists, with the mean delay in each company. The first numbers in both belong to the same company, and so do the second ones, and so on. Return the 95% confidence interval of the mean **change**, as `(low, high)`. Below 0 means that the delay got shorter.

`average(list)` and `deviation(list)` are there, and the margin is 1.96 × deviation ÷ √n.
"""

# ╔═╡ fbd63dec-ff9a-4950-9c4e-6d6dfc62103f
function my_interval(old, new)
	return missing
end

# ╔═╡ 105a1290-2cb1-4d6e-a0de-87663b0cc1cc
check_interval(my_interval)

# ╔═╡ f1bf26ce-bac5-4fe9-b544-902e3af309fe
solution(md"""
```julia
function my_interval(old, new)
	change = new .- old
	margin = 1.96 * deviation(change) / sqrt(length(change))
	return (average(change) - margin, average(change) + margin)
end
```
""")

# ╔═╡ 74248cbf-c39d-406c-bf6d-8d4d06bc5730
md"""
When it's correct, you can try it on the real results, in a new cell: `my_interval(mean_delays(today), mean_delays(yours))`.

**Predict first:** how many companies do you need until you can say that your idea helps?
"""

# ╔═╡ ef072e3d-c366-419f-980e-e8c358a25a28
md"""
With the pairs, 50 companies are enough to say that the delay gets shorter. If you forget the pairs, not even all 200 are enough: the companies differ so much from each other that you don't see the policy any more.

But look at the mean as well. It jumps from −1,684 to −631 and back to −1,086, because a few companies with an enormous project decide it: ten of the 200 companies make up 70% of the whole change. So you can say *hundreds of days*, and you shouldn't say *1,086 days*.

## Step 4: read the results

This is the answer to the question of step 1, for both ideas. It shows the intervals for the change of the mean delay, in days, and how many companies are better or worse off. The last row is what you would know if you had stopped after 100 companies:
"""

# ╔═╡ ea957c9d-7fcb-45f3-981b-17dd02f02586
md"""
### Exercise 4: what do you know now?

Write `:better`, `:worse`, `:same` or `:cannot_tell` for the delays:

- `smallest_all`: all projects, with the smallest first;
- `smallest_critical`: the critical projects, with the smallest first;
- `nobody_critical`: the critical projects, if nobody is taken;
- `nobody_first_100`: all projects, if nobody is taken, and you only know the first 100 companies.
"""

# ╔═╡ 7b0e8bf9-c38a-4324-a854-b80415505af4
my_findings = (smallest_all = missing, smallest_critical = missing,
	nobody_critical = missing, nobody_first_100 = missing)

# ╔═╡ 243b59f2-2a19-4a73-b701-924720dcf290
check_findings(my_findings)

# ╔═╡ 3223fdb4-4f8d-4258-a685-4e400950eb78
solution(md"""
```julia
my_findings = (smallest_all = :better, smallest_critical = :same,
	nobody_critical = :worse, nobody_first_100 = :cannot_tell)
```
""")

# ╔═╡ dc0d4f7b-4b44-4b90-9c2d-13cd9bcafe98
md"""
With all 200 companies, the interval for the idea of the deputy is above 0, but only just. So over all projects, it is probably worse than today, and you shouldn't bet much on it. For the critical projects, there is no doubt.

The idea isn't silly. Today, half of the routine projects are more than 240 days late, and with the deputy's policy, it would be 128. But when a critical project comes, it finds everybody busy, and has to wait until somebody is done. Somebody has to tell the deputy both.

### Who pays for it?

Nobody works more with your policy. So if many projects are done earlier, somebody else should be later. Who?
"""

# ╔═╡ 88dbb3a0-8082-47be-b330-10e93d9c72ae
md"""
The largest projects pay. Of the largest 5%, about six out of ten are later now, half of these by less than 61 days. And yet their **mean** is shorter, as a few of them had waited for a still larger one. If you had only looked at the mean, you would have told them that they win.

Among the smaller half, hardly any project is later. Many aren't late at all, with either policy.

## Step 5: tell the head of the company

### Exercise 5: three sentences

Nobody reads your tables. Choose the **three** sentences that say what somebody has to know to decide, and that your results really support:

- **A**: In our model, the mean delay gets shorter by hundreds of days if the smallest of equally important projects goes first, and critical projects don't lose anything.
- **B**: With the new policy, every project is done earlier.
- **C**: The price is paid by the largest projects: most of them are done later than today.
- **D**: Next year, your company's projects will be done 1,086 days earlier on average.
- **E**: The model assumes that people can change projects without having to learn, and that the estimates are right. So try the new policy in one area first.
- **F**: It makes no difference if people are taken from projects or not.
- **G**: The new policy is better for every company.
"""

# ╔═╡ 9cb7ff64-7c5d-4291-9d80-35c6798fdb53
my_report = [missing, missing, missing]

# ╔═╡ 10db66da-457b-4b96-b85c-9f49fa5edd39
check_report(my_report)

# ╔═╡ 99b4f0b0-4ad7-479f-9df0-c6c91dd6700f
solution(md"""
```julia
my_report = [:A, :C, :E]
```
""")

# ╔═╡ 81b9a118-4239-44fa-b3e6-055c03fa7962
md"""
Now write your own three sentences, for somebody who has never heard of rules or processes. What changes? Who pays for it? What don't you know? The deputy should get an answer as well, and that one sentence can be the hardest.

## Three common mistakes

**Different companies for each policy.** You could run today's policy in 20 companies, and the new one in 20 others. But today's policy alone has a mean delay of 356 days in one group of 20 of our companies, and of 6,674 in another one. With such groups, you can show anything.

**Only looking at the mean.** The mean says that your idea is good. It doesn't say that the largest projects pay for it. They will find out, and they are the ones with the most people in the meeting. So say it first.

**Changing two things at once.** You could combine your idea with five more managers and a second new rule. If it gets better, you don't know why. Change one thing, measure it, and then the next.

## Summary

- Write down the question before you see the results: what changes, what you compare it with, and what you measure.
- Keep a policy in rules of its own. Then a new idea is one sign in one rule.
- Give all policies the same companies, and work with the differences.
- *No difference* and *I can't tell* aren't the same. Look at the width of the interval.
- Ask who pays. And say what the model leaves out.

## If you want more

1. Bring in learning, from lesson 3: whoever joins a project costs it some days of work. Which of the three policies suffers most?
2. Does your idea still help if the company has enough people? Try `run_companies(smallest_first; staff = (managers = 60, developers = 300, testers = 150))`, and the same for today's policy.
3. Write a rule `take` that moves only one person at a time, and run it. The delays stay the same. Why?
4. Try an idea of your own. You need one changed rule, one question, and 200 companies.

## The end of the course

*Why are software projects late?* You have seen several answers. The estimates are wrong, by more than people like to say. Projects ask for too few people. They wait for each other, and who waits is decided by a policy that hardly anybody has read. And a few enormous projects hold up all the others.

You have also built a model that shows all this, from the formulas to the rules, and you have used it to answer a question. It isn't the truth about any company. But you know what is in it, what isn't, and how to find out more. Most people who show you a number can't say that about theirs.
"""

# ╔═╡ 03d206b0-9bac-455f-8a59-20afb71a75d3
md"## The code behind this lesson"

# ╔═╡ d333e194-398b-4d65-8fab-1818c77363ed
"The mean of a list."
average(list) = sum(list) / length(list)

# ╔═╡ 53a83d19-26d7-4477-9bae-ebb42caf2e8a
"The standard deviation of a list."
deviation(list) = sqrt(sum((list .- average(list)) .^ 2) / (length(list) - 1))

# ╔═╡ 9cd7a618-cd7a-4261-9eee-bfa284864577
"An office with a policy, which is a list of rulesets."
function new_office(people, policy)
	office = Inference()
	@inference office begin
		foreach(activate, policy)
		@posit staff(0, $people)
	end
	return office
end

# ╔═╡ 77aa95d0-2ef6-4c1f-953f-2ff9b0e0a482
"Ask the rules of an office. Returns the projects whose people have changed."
function ask(office, name, importance, change)
	before = who_has(office)
	@inference office begin
		@posit request($name, $importance, $change)
		start_inference()
	end
	return changes(before, who_has(office))
end

# ╔═╡ fbd914e4-fc82-4570-86b9-7b50527654cd
"The area of lesson 5. What is new is that it gets its policy from outside."
@process area(people, policy) begin
	office = new_office(people, policy)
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

# ╔═╡ 10c07437-474a-4433-a805-c709d6af4211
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

# ╔═╡ 90ee7893-2b6d-4ab2-92df-964c8a92eab1
"Run a company, and return its projects, with the days that each of them was late."
function run_company(projects, staff, policy)
	log = []
	@simulation begin
		areas = Dict(string(name) => area(people, policy) for (name, people) in pairs(staff))
		for one in values(areas)
			@schedule at 0 one
		end
		for p in projects
			@schedule at p.start project(p.name, p.importance, p.plan, areas, log)
		end
		start_simulation()
	end
	late = Dict(p.name => 0.0 for p in projects)
	for l in log
		late[l.project] += l.ended - l.started - l.days
	end
	return [(; p.name, p.importance, work = sum(a.work for a in p.plan), late = late[p.name]) for p in projects]
end

# ╔═╡ 84d450cf-f0c2-4a31-b0eb-17c860646945
"Run many random companies with a policy. The same numbers give the same companies."
run_companies(policy; runs = 1:200, staff = (managers = 20, developers = 100, testers = 50)) =
	[run_company(random_company(run), staff, policy) for run in runs]

# ╔═╡ ce283709-9ebb-48ea-a0ba-73d395805637
today = run_companies(largest_first);

# ╔═╡ 4c868fd7-8103-46ea-9f25-34003979df00
show_today(today)

# ╔═╡ bde12bf7-b749-4eb4-b5c2-8e06b9204146
yours = run_companies(smallest_first);

# ╔═╡ 9b047407-e3e0-41d3-923a-bc8bbba0acfc
show_runs(today, yours)

# ╔═╡ db933a19-2836-4666-a858-8136160942d2
show_sizes(today, yours)

# ╔═╡ 0db247a9-98e2-4543-b184-600de10797e2
the_deputys = run_companies(nobody_taken);

# ╔═╡ 9e2d658d-8e7e-48ac-a055-0746294ca8e3
show_policies(today, "Smallest first" => yours, "Nobody is taken" => the_deputys,
	"Nobody is taken, only the first 100 companies" => some_of(the_deputys, 100))

# ╔═╡ Cell order:
# ╟─68323308-0bdf-429f-b70b-6cf38dc127fa
# ╟─79a80e89-d7ea-40a6-812a-9d237c167324
# ╟─303d7888-8250-462c-8de8-e47c99d91ff5
# ╠═26132f84-1950-41cc-b820-6cc86ae9ea9f
# ╟─30eae935-70fb-400a-8cac-e7a031f1ec9d
# ╟─421d8492-25f8-43b9-b05d-2c67f3d102ac
# ╟─60a9c51f-3aa9-43ff-9873-42ea1cb89985
# ╠═96eba515-6899-4ae2-89e6-bb479c650652
# ╟─4e34440d-fd2b-4100-afa0-b446e07055be
# ╟─ecffcab8-184d-40ce-ab3a-611b79175181
# ╟─5d13205e-13ec-4161-b0b8-ae533cb59c13
# ╟─6d66910c-2673-4784-a85e-c2b6d077e602
# ╠═ce283709-9ebb-48ea-a0ba-73d395805637
# ╟─4c868fd7-8103-46ea-9f25-34003979df00
# ╟─da57134b-f9a8-4bda-9b09-05382bc39b9e
# ╠═bde12bf7-b749-4eb4-b5c2-8e06b9204146
# ╠═0db247a9-98e2-4543-b184-600de10797e2
# ╟─2bc310af-6261-44c9-a72c-e142615b5d5c
# ╠═fbd63dec-ff9a-4950-9c4e-6d6dfc62103f
# ╟─105a1290-2cb1-4d6e-a0de-87663b0cc1cc
# ╟─f1bf26ce-bac5-4fe9-b544-902e3af309fe
# ╟─74248cbf-c39d-406c-bf6d-8d4d06bc5730
# ╟─9b047407-e3e0-41d3-923a-bc8bbba0acfc
# ╟─ef072e3d-c366-419f-980e-e8c358a25a28
# ╟─9e2d658d-8e7e-48ac-a055-0746294ca8e3
# ╟─ea957c9d-7fcb-45f3-981b-17dd02f02586
# ╠═7b0e8bf9-c38a-4324-a854-b80415505af4
# ╟─243b59f2-2a19-4a73-b701-924720dcf290
# ╟─3223fdb4-4f8d-4258-a685-4e400950eb78
# ╟─dc0d4f7b-4b44-4b90-9c2d-13cd9bcafe98
# ╟─db933a19-2836-4666-a858-8136160942d2
# ╟─88dbb3a0-8082-47be-b330-10e93d9c72ae
# ╠═9cb7ff64-7c5d-4291-9d80-35c6798fdb53
# ╟─10db66da-457b-4b96-b85c-9f49fa5edd39
# ╟─99b4f0b0-4ad7-479f-9df0-c6c91dd6700f
# ╟─81b9a118-4239-44fa-b3e6-055c03fa7962
# ╟─03d206b0-9bac-455f-8a59-20afb71a75d3
# ╠═d333e194-398b-4d65-8fab-1818c77363ed
# ╠═53a83d19-26d7-4477-9bae-ebb42caf2e8a
# ╠═9cd7a618-cd7a-4261-9eee-bfa284864577
# ╠═77aa95d0-2ef6-4c1f-953f-2ff9b0e0a482
# ╠═fbd914e4-fc82-4570-86b9-7b50527654cd
# ╠═10c07437-474a-4433-a805-c709d6af4211
# ╠═90ee7893-2b6d-4ab2-92df-964c8a92eab1
# ╠═84d450cf-f0c2-4a31-b0eb-17c860646945
# ╟─9bb4e2f5-9c9c-465a-bf8b-e68fe3e1069e
