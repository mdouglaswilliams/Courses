### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "A staffing policy as rules"
#> description = "Lesson 4 of Why are software projects late?: who gets the people, and from whom they are taken, written as five short rules that you can test"

using Markdown
using InteractiveUtils

# ╔═╡ 0b15c75a-7129-4702-9756-18f5beab0908
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "..", "rules", "watch.jl"))
	include(joinpath(@__DIR__, "04-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ 67bc9e3d-4032-4d26-85d5-f6986030862d
md"""
# A staffing policy as rules

*Why are software projects late?, lesson 4 of 6. About an hour.*

An area has three developers, and all of them work on a website. Now the bank calls: its project is critical, and needs two developers today. **Who gets them? And who decides what happens to the website?**

Every company has a policy for that, even if nobody has written it down. The model of this course has one, and it consists of a few short rules. In this lesson, you read them, complete them, and find a decision in them that nobody has made.

By the end you will be able to:

- read a policy as a list of rules, and follow a request through them;
- write the rule that gives people back;
- find the cases that a policy doesn't decide;
- test rules with hundreds of random requests, without a simulation.

**Before you start:** do lesson 3, and from the second course, *Rules with Retiform*, lessons 1, 2, 4 and 6. Above all, you need `@replace` and `no(…)`.
"""

# ╔═╡ e58d62ad-ab31-42af-b5b6-46d121713cea
TableOfContents(title = "Lesson 4")

# ╔═╡ 6206333e-d083-425b-90dc-1142e7f9e845
md"""
## 1. Requests

In lesson 3, a project sent `request(change)` to an area: 2 more, or 3 fewer. There was only one project, so the area always said yes. Now there are several, and the area has to keep accounts. It does that with three kinds of facts:

| Fact | Meaning |
|:--|:--|
| `staff(3, 1)` | 3 people are given to projects, and 1 is free |
| `project(web, 0, 2, 2)` | the project `web` has importance 0, **wants** 2 people, and **has** 2 |
| `request(web, 0, 2)` | `web`, with importance 0, asks for 2 more people |

The importance is 0 for *routine*, 1 for *important* and 2 for *critical*.

Three rules look after the requests. They only write down what each project wants, and don't give anybody anything yet:
"""

# ╔═╡ 2466104b-34d2-48cc-81cd-c735495578ef
requests = let
	rules = Ruleset()
	@rule (new_project, rules) begin
		_request = request(_name, _importance, _change)
		no(project(_name, __))
	=>
		retract(_request)
		@posit project(_name, _importance, _change, 0)
	end
	@rule (known_project, rules) begin
		_request = request(_name, _, _change)
		_project = project(_name, _importance, _, _has)
	=>
		retract(_request)
		@replace(_project, project(_name, _importance, $(_has + _change), _has))
	end
	@rule (finished, rules) begin
		_project = project(_, _, 0, 0)
	=>
		retract(_project)
	end
	rules
end;

# ╔═╡ 354643d0-e759-4e2b-87a7-8bfa6095bafc
md"""
- `__` means *any number of arguments*, so `no(project(_name, __))` is true if there is no fact about this project.
- Each request is removed when it has been read. If it stayed, `known_project` would read it again and again.

An area with 3 developers, and a first request:
"""

# ╔═╡ 5833ac3c-fe69-4ad6-b927-d8affe523e77
steps_table(run_rules(facts_only((:staff, 0, 3), (:request, :web, 0, 2)), requests).steps)

# ╔═╡ e4330d85-9378-40ae-a0ee-5ff16b8ae437
md"""
## 2. Who gets the people who are free?

This is the first part of the policy:

> People who are free go to the most important project that is waiting. If several are equally important, it's the one that wants the most people.

*Waiting* means that it has fewer people than it wants. *The most important one* is the one for which there is **no** other that should go first. You know this from lesson 4 of the second course:
"""

# ╔═╡ 1840c336-3182-44fa-bd71-cd845322db56
give = let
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

# ╔═╡ 280882f2-0c55-44f5-8caa-f9863b791759
md"""
Read it from top to bottom:

- Somebody is free.
- A project is waiting.
- There is **no** other project that is also waiting, and is more important, or is equally important and wants more. (`_wants_2:(…)` is a longer condition on a variable. `||` means *or*, and `&&` means *and*.)
- Then the project gets as many as it needs, or as many as there are.

### Exercise 1: three projects are waiting

Four developers are free. Who gets how many?

| Project | Importance | Wants | Has |
|:--|--:|--:|--:|
| `web` | 0 | 5 | 0 |
| `shop` | 1 | 1 | 0 |
| `bank` | 1 | 2 | 0 |
"""

# ╔═╡ c3518ef4-cdf4-4632-a084-c2b6c2ed85c1
my_given = (web = missing, shop = missing, bank = missing)

# ╔═╡ ede73fa7-3980-4d6a-bb9f-38fe9cde9b2e
check_given(my_given)

# ╔═╡ a48ef1a3-b75a-41c0-8558-a82823ee9ed1
solution(md"""
```julia
my_given = (web = 1, shop = 1, bank = 2)
```

1. The bank and the shop are more important than `web`, and the bank wants more than the shop. So the bank gets 2.
2. Now the bank isn't waiting any more, and the shop is next. It gets 1.
3. One developer is left, for `web`.
""")

# ╔═╡ 2a1b520d-b7de-4ad2-8ed7-ec89e5dc6ab5
md"""
The rule only ever does **one** step. Nobody has written a loop over the projects. The engine runs the rule until it isn't ready any more.

## 3. Who has to give people up?

Back to the bank. It is critical, and nobody is free. The second part of the policy:

> If nobody is free, a waiting project gets people from a less important one. They are taken from the least important project. If several are equally unimportant, it's the one that wants the most people.
"""

# ╔═╡ bdd458f2-0878-4f44-8751-741eeaa01250
take = let
	rules = Ruleset()
	@rule (take, rules) begin
		staff(_, 0)
		_to = project(_name, _importance, _wants, _has < _wants)
		_from = project(_name_2, _importance_2 < _importance, _wants_2, _has_2 > 0)
		no(project(_, _importance_3,
			_wants_3:(_importance_3 < _importance_2 ||
				(_importance_3 == _importance_2 && _wants_3 > _wants_2)),
			_has_3 > 0))
	=>
		n = min(_wants - _has, _has_2)
		@replace(_to, project(_name, _importance, _wants, $(_has + n)))
		@replace(_from, project(_name_2, _importance_2, _wants_2, $(_has_2 - n)))
	end
	rules
end;

# ╔═╡ 22cad087-9439-42e5-b4b6-453fd4d4d1aa
md"""
This is the case from the beginning. **Predict first:** what is left for the website?
"""

# ╔═╡ f091a0e3-89d0-4cee-a568-63bc5ca51772
the_bank_calls = run_rules(facts_only((:staff, 3, 0), (:project, :web, 0, 3, 3), (:request, :bank, 2, 2)),
	requests, give, take);

# ╔═╡ 274f3ff2-8536-427a-8400-074dcecef4e5
steps_table(the_bank_calls.steps)

# ╔═╡ 4b116359-7763-4827-8ece-d816cbedaed7
show_area(the_bank_calls)

# ╔═╡ 07220280-c9bb-4102-a376-9e0dfff68f6a
md"""
The website goes on with one developer. It still **wants** 3, so it is waiting now. That is how a routine project gets late, although nobody has done anything wrong.

### Exercise 2: when one isn't enough

An area has 5 developers, and all of them work. Then the bank asks for **4**. Who has how many in the end?

| Project | Importance | Wants | Has |
|:--|--:|--:|--:|
| `web` | 0 | 3 | 3 |
| `shop` | 0 | 2 | 2 |
| `bank` | 2 | 4 | 0 |
"""

# ╔═╡ 03f67147-3193-4114-96d6-21b63c0d2198
my_after = (web = missing, shop = missing, bank = missing)

# ╔═╡ 4f92dcba-7f39-4199-a246-967914594f44
check_after(my_after)

# ╔═╡ 85e54bae-86b6-4f1e-a906-906a8b893a9e
solution(md"""
```julia
my_after = (web = 0, shop = 1, bank = 4)
```

Both others are routine, and `web` wants more. So it gives first, and it loses everybody. The bank still needs one, which comes from the shop.
""")

# ╔═╡ 656d7f06-6e25-4058-b469-b45ae1e2ec29
md"""
That is a hard policy. It doesn't take one here and one there, but stops a whole project first. Is that good? One project that waits may be better than two that are slow. You have seen the same with the ships in the harbor. Or it may not: if you ask `web`, you get another answer.

## 4. Giving back

When a project is done with an activity, it sends a request with a number below 0. `known_project` writes down that it wants less. But it still **has** the people, and somebody has to take them back.

### Exercise 3: the missing rule

Write the rule `release`. If a project has more people than it wants, the others become free.

It needs two patterns, one for the staff and one for the project, and it has to replace both facts. You can copy most of it from `give`, but it doesn't need a `no(…)`.
"""

# ╔═╡ 41c63bca-de76-45b6-aca9-52dd88958789
my_release = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ 07b206bf-34b3-45a7-9843-cc2edc4ba38a
check_release(my_release, requests, give, take)

# ╔═╡ 16ef5c74-dbda-4b00-b6f0-40b5a4c99dec
solution(md"""
```julia
my_release = let
	rules = Ruleset()
	@rule (release, rules) begin
		_staff = staff(_given, _free)
		_project = project(_name, _importance, _wants, _has > _wants)
	=>
		n = _has - _wants
		@replace(_project, project(_name, _importance, _wants, _wants))
		@replace(_staff, staff($(_given - n), $(_free + n)))
	end
	rules
end;
```
""")

# ╔═╡ f448b427-5f8b-4c4e-b34c-0d6e7c7ba402
md"""
Now the policy is complete. Here the bank is done, and gives its two developers back, while `web` has one and is waiting for two more:
"""

# ╔═╡ 2ae3a33b-1226-4711-90d3-237d89e1a19d
show_release(my_release, requests, give, take)

# ╔═╡ 1d232859-31e7-4ec8-a8c7-036da222a4e0
md"""
Look at what follows from what. The bank's message makes `release` ready. That makes two people free, which makes `give` ready. And none of the rules mentions another one. They only know the facts.

From here on, the lesson uses its own copy of `release`, so that it works even if yours isn't ready yet:
"""

# ╔═╡ b8c5c6f6-8334-454c-9560-64d8d974b882
policy = (requests, give, take, release);

# ╔═╡ b869cc60-db0b-4f09-b867-db92d183fb01
md"""
## 5. What the policy doesn't say

### Exercise 4: two equal projects

Two projects are both important (1). Who gets the developers? Write `:first` or `:second`, or `:nobody_knows` if the policy doesn't decide it.

- **one**: The first project has all three developers. The second one comes, and wants three.
- **two**: Both are waiting. The first one wants two, and the second one three. Then two developers become free.
- **three**: Both are waiting, and both want two. Then two developers become free.
"""

# ╔═╡ 6b5a212d-2d2d-4414-af48-4d992546c4c0
my_who = (one = missing, two = missing, three = missing)

# ╔═╡ 24b745de-646f-4b56-bead-1977e55b4108
check_who(my_who)

# ╔═╡ 6d7425f1-f69c-4b47-a212-d2a00dbddc27
solution(md"""
```julia
my_who = (one = :first, two = :second, three = :nobody_knows)
```

- **one**: `take` only takes from a project that is **less** important. So whoever has them keeps them.
- **two**: They are equally important, and the second one wants more.
- **three**: Nothing is different, so `give` is ready for both of them.
""")

# ╔═╡ 119f872e-72be-467a-a2eb-9076eb3a0c25
md"""
If two rules are ready, or one rule is ready twice, the engine has a **strategy** to choose. You know it from lesson 6 of the second course. In case three, `web` comes first and `shop` last:
"""

# ╔═╡ bf66e29e-06f8-46d3-887a-23dbd1af064e
show_tie(give)

# ╔═╡ dc11f73b-3ad5-492f-8f92-b2e33125cc6d
md"""
The usual strategy takes what is newest. So whoever came **last** is served first! Nobody would stand in a queue like that. But nobody has decided it either. It follows from a setting of the engine.

Is that only so in our small example? Here the area has one manager, and four equal projects, A, B, C and D, ask for that manager in this order. It's the model of lesson 1 that decides, with its own rules. They get the manager in this order:
"""

# ╔═╡ d8337ece-a87d-45a6-8acd-a9c542fb3e10
show_model_tie()

# ╔═╡ 283317ee-2c82-40b8-8213-c52a938181e2
md"""
A is the first, as nobody else was there. But then it goes backwards, and B, which has waited the longest, is the last. In the model, more than a third of all projects ask for just one manager, and there are only three levels of importance. So equal projects aren't rare at all.

Is that a mistake in the model? You can't tell from the rules, as they say nothing about it. And that is the point: **a case that the policy doesn't decide is decided all the same.** When you find one, ask those whose policy it is.

They will ask you back: does it matter? So we have measured it. We gave the model of lesson 1 one more condition, *the oldest first*, and compared the two policies for the same random projects: 100 runs, with 50 projects each, 1,000 developers and 500 testers.

**Predict first:** by how much does the mean delay change if there are only 20 managers?

| Managers | Mean delay, newest first | Mean delay, oldest first | Projects with another delay |
|--:|--:|--:|--:|
| 40 | 702 days | 702 days | 5% |
| 20 | 1,325 days | 1,325 days | 21% |

The mean hardly changes at all. If one project waits less, another one waits more. And it only matters when two equal projects wait at the same moment, which is rare as long as there are enough managers.

But ask a single project, and you get another answer. With 20 managers, 20 of the 5,000 projects were done more than 240 working days earlier or later, which is a year. So *does it matter?* is two questions: does it change the result, and does it change something for **somebody**?

## 6. Testing a policy

You have tried a handful of cases by hand. But there are many more, and the mistakes hide in the strange ones. So let the computer think of them. There is only one difficulty: how does it know what is right?

It doesn't need to know **who** should get the people. It is enough to write down what the policy promises, **whatever** happens. For example:

- Nobody gets lost: those who are given and those who are free are always six.
- No project has more people than it wants.
- Nobody is free while a project waits.

### Exercise 5: the fourth promise

The most important one is missing:

- No project waits while a **less important** one has people.

Write a function that returns `true` if this promise is **broken**. It gets a list of projects, and each of them has `importance`, `wants` and `has`, so `a.has` is the number of people of project `a`.

This one tells you whether two projects are equally important:

```julia
any(a.importance == b.importance && a.name != b.name for a in projects, b in projects)
```

`any(… for a in projects, b in projects)` goes through all pairs, and is `true` if the condition is true for at least one of them.
"""

# ╔═╡ ddf48cae-2e8e-4d16-ae17-e54f4d3ab7bc
function my_unfair(projects)
	return missing
end

# ╔═╡ a50b31b5-7abb-47f8-8a85-b6079ec65fc2
check_unfair(my_unfair)

# ╔═╡ 970d98b6-d222-4a05-9ae9-35d5db3496e3
solution(md"""
```julia
function my_unfair(projects)
	return any(a.has < a.wants && b.importance < a.importance && b.has > 0
	           for a in projects, b in projects)
end
```

Here `a` is the one that waits, and `b` is less important, and has somebody to give.
""")

# ╔═╡ 2c808150-e235-484a-9146-bb0cd36a2656
md"""
Now the area has six people, and five projects, which come, change what they want, and go, all by chance. That makes 15 requests in a run, and after each one, the four promises are checked.

**Predict first:** which promises are broken if you leave out the rule `take`? And if you leave out `release`?
"""

# ╔═╡ e3f563b7-03d0-4adc-b6d5-2e6a6af1965c
show_promises("All the rules" => policy,
              "Without `take`" => (requests, give, release),
              "Without `release`" => (requests, give, take))

# ╔═╡ 26c51999-f760-4f24-b27a-adbc77411709
md"""
The whole policy keeps its promises in every run. And each of the others breaks just the promise that you would expect. That matters too: a test that never fails doesn't tell you anything.

And is it the policy of the **model**? The model has its own rules, with other names. So let both of them answer the same requests:
"""

# ╔═╡ 0c81e324-73a5-460e-8456-1188715eda9c
show_agreement(policy)

# ╔═╡ 95030722-103b-4f76-bc87-9e03405aca3f
md"""
Notice what you did **not** need for all this: a simulation. There was no clock, and nobody worked. That is the best thing about keeping the policy in rules of its own. You can test it alone, and if something goes wrong later, you know where not to look.

## 7. Three common mistakes

**Forgetting who is waiting.** In `give`, the last line of `no(…)` is `_has_2 < _wants_2`. Here it is missing:
"""

# ╔═╡ 02fbc97f-231e-434c-be68-a0ba107866c9
blocked = let
	rules = Ruleset()
	@rule (give, rules) begin
		_staff = staff(_given, _free > 0)
		_project = project(_name, _importance, _wants, _has < _wants)
		no(project(_, _importance_2,
			_wants_2:(_importance_2 > _importance ||
				(_importance_2 == _importance && _wants_2 > _wants)), _))
	=>
		n = min(_wants - _has, _free)
		@replace(_project, project(_name, _importance, _wants, $(_has + n)))
		@replace(_staff, staff($(_given + n), $(_free - n)))
	end
	rules
end;

# ╔═╡ 50757de9-5c70-4e19-a485-1d878796f4df
show_area(run_rules(facts_only((:staff, 2, 2), (:project, :bank, 2, 2, 2), (:project, :web, 0, 1, 0)), blocked))

# ╔═╡ 32209576-6aa8-4f11-a666-f97e2e5101ed
md"""
Two people are free, and `web` is waiting, but it gets nobody. The bank is more important, and blocks it, although the bank has all it wants. The third promise would have told you.

**Taking from equals.** If `take` had `<=` and not `<`, two equally important projects could take the same people from each other. First one takes them, then it's the other one that waits, and takes them back, and so on. The engine never stops. Here are the first steps:
"""

# ╔═╡ f0e67494-6b97-4c38-a0f9-8bb372fda1b5
md"""
**Changing only one of two facts.** A person who changes places is in two facts: what the project has, and what the area has given. If a rule changes only one of them, people appear from nowhere, or get lost. The first promise finds that.

## Summary

- A policy is a list of short rules. Each one says when it applies, and does one step. What happens in the end follows from all of them together.
- *The most important one* is the one for which there is no other that is more important.
- Here, people go to the most important project. They are taken from the least important one, and among equals from the largest.
- If a policy doesn't decide a case, the engine does. Look for such cases, and ask.
- Write down what must be true whatever happens, and try it with many random requests. Check that the test fails for a policy that is wrong.

## If you want more

1. Serve whoever came first, as we did in part 5. The engine has to know who that is, so give each project a number when it is new, and use it in the `no(…)` of `give`.
2. Write another `take`, which takes only **one** person at a time, and from the project that **has** the most. Does it still keep all four promises? Who is better off now?
3. The website can wait for ever if important projects keep coming. Write down a promise that forbids it. What would the area have to know that it doesn't know now?

**Next:** the area can decide now, but the projects don't know about it yet. In lesson 5, you join the two engines: a project sends its request, the rules decide, and everybody whose staff has changed gets a message. That sounds simple, but there is a trap: what if time goes on while the rules are still thinking?
"""

# ╔═╡ 71a56c2e-36b7-4b15-89f1-219f27e4012d
md"## The code behind this lesson"

# ╔═╡ 09a8f956-57c6-404c-a19c-78c9249bdad0
"The second mistake: a rule that also takes people from projects that are equally important."
take_from_equals = let
	rules = Ruleset()
	@rule (take, rules) begin
		staff(_, 0)
		_to = project(_name, _importance, _wants, _has < _wants)
		_from = project(_name_2:(_name_2 != _name), _importance_2 <= _importance, _wants_2, _has_2 > 0)
	=>
		n = min(_wants - _has, _has_2)
		@replace(_to, project(_name, _importance, _wants, $(_has + n)))
		@replace(_from, project(_name_2, _importance_2, _wants_2, $(_has_2 - n)))
	end
	rules
end;

# ╔═╡ 7e6439e3-685b-47ae-a806-02a37fe57cf8
steps_table(run_rules(facts_only((:staff, 2, 0), (:project, :web, 1, 2, 2), (:project, :shop, 1, 2, 0)), take_from_equals; limit = 4).steps)

# ╔═╡ Cell order:
# ╟─67bc9e3d-4032-4d26-85d5-f6986030862d
# ╟─e58d62ad-ab31-42af-b5b6-46d121713cea
# ╟─6206333e-d083-425b-90dc-1142e7f9e845
# ╠═2466104b-34d2-48cc-81cd-c735495578ef
# ╟─354643d0-e759-4e2b-87a7-8bfa6095bafc
# ╠═5833ac3c-fe69-4ad6-b927-d8affe523e77
# ╟─e4330d85-9378-40ae-a0ee-5ff16b8ae437
# ╠═1840c336-3182-44fa-bd71-cd845322db56
# ╟─280882f2-0c55-44f5-8caa-f9863b791759
# ╠═c3518ef4-cdf4-4632-a084-c2b6c2ed85c1
# ╟─ede73fa7-3980-4d6a-bb9f-38fe9cde9b2e
# ╟─a48ef1a3-b75a-41c0-8558-a82823ee9ed1
# ╟─2a1b520d-b7de-4ad2-8ed7-ec89e5dc6ab5
# ╠═bdd458f2-0878-4f44-8751-741eeaa01250
# ╟─22cad087-9439-42e5-b4b6-453fd4d4d1aa
# ╠═f091a0e3-89d0-4cee-a568-63bc5ca51772
# ╟─274f3ff2-8536-427a-8400-074dcecef4e5
# ╟─4b116359-7763-4827-8ece-d816cbedaed7
# ╟─07220280-c9bb-4102-a376-9e0dfff68f6a
# ╠═03f67147-3193-4114-96d6-21b63c0d2198
# ╟─4f92dcba-7f39-4199-a246-967914594f44
# ╟─85e54bae-86b6-4f1e-a906-906a8b893a9e
# ╟─656d7f06-6e25-4058-b469-b45ae1e2ec29
# ╠═41c63bca-de76-45b6-aca9-52dd88958789
# ╟─07b206bf-34b3-45a7-9843-cc2edc4ba38a
# ╟─16ef5c74-dbda-4b00-b6f0-40b5a4c99dec
# ╟─f448b427-5f8b-4c4e-b34c-0d6e7c7ba402
# ╟─2ae3a33b-1226-4711-90d3-237d89e1a19d
# ╟─1d232859-31e7-4ec8-a8c7-036da222a4e0
# ╠═b8c5c6f6-8334-454c-9560-64d8d974b882
# ╟─b869cc60-db0b-4f09-b867-db92d183fb01
# ╠═6b5a212d-2d2d-4414-af48-4d992546c4c0
# ╟─24b745de-646f-4b56-bead-1977e55b4108
# ╟─6d7425f1-f69c-4b47-a212-d2a00dbddc27
# ╟─119f872e-72be-467a-a2eb-9076eb3a0c25
# ╟─bf66e29e-06f8-46d3-887a-23dbd1af064e
# ╟─dc11f73b-3ad5-492f-8f92-b2e33125cc6d
# ╟─d8337ece-a87d-45a6-8acd-a9c542fb3e10
# ╟─283317ee-2c82-40b8-8213-c52a938181e2
# ╠═ddf48cae-2e8e-4d16-ae17-e54f4d3ab7bc
# ╟─a50b31b5-7abb-47f8-8a85-b6079ec65fc2
# ╟─970d98b6-d222-4a05-9ae9-35d5db3496e3
# ╟─2c808150-e235-484a-9146-bb0cd36a2656
# ╠═e3f563b7-03d0-4adc-b6d5-2e6a6af1965c
# ╟─26c51999-f760-4f24-b27a-adbc77411709
# ╟─0c81e324-73a5-460e-8456-1188715eda9c
# ╟─95030722-103b-4f76-bc87-9e03405aca3f
# ╠═02fbc97f-231e-434c-be68-a0ba107866c9
# ╠═50757de9-5c70-4e19-a485-1d878796f4df
# ╟─32209576-6aa8-4f11-a666-f97e2e5101ed
# ╟─7e6439e3-685b-47ae-a806-02a37fe57cf8
# ╟─f0e67494-6b97-4c38-a0f9-8bb372fda1b5
# ╟─71a56c2e-36b7-4b15-89f1-219f27e4012d
# ╠═09a8f956-57c6-404c-a19c-78c9249bdad0
# ╟─0b15c75a-7129-4702-9756-18f5beab0908
