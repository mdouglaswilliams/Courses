### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "No, any and all"
#> description = "Lesson 4 of Rules with Retiform: rules about what is missing and about every fact of a kind, and what they mean when there are no facts at all"

using Markdown
using InteractiveUtils

# ╔═╡ 8cdf6cd9-4cec-49e8-a186-bae170e8a228
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "04-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ 583fea5d-f2ad-4296-bf18-52d2ed7d3d23
md"""
# "No", "any" and "all"

*Rules with Retiform, lesson 4 of 10. About an hour.*

So far, a rule could only ask for facts that **are** there. But people also say things like *nobody supplies kiwis*, or *all tasks are done*. **How does a rule ask for something that is missing, and when is that a good idea?**

By the end you will be able to:

- write rules about what is missing, and about every fact of a kind;
- say what "all" means when there is nothing at all;
- find the place where a rule runs too early, and repair it.

**Before you start:** do lessons 1 and 2. You need patterns, constraints, and the rule that orders what is running low. Lesson 3 helps, but you can do without it.
"""

# ╔═╡ 86525003-0c23-4ca9-8f00-f1bcd9754abc
TableOfContents(title = "Lesson 4")

# ╔═╡ f3072ae5-3bc0-4863-acff-a02c25e43da5
md"""
## 1. What is missing

Lesson 2 left a question open. This is the shop, with something new that nobody supplies:
"""

# ╔═╡ 43d17642-4f10-486b-9435-6410c86ab6c1
shop = let
	rules = Ruleset()
	@facts (this_morning, rules) begin
		stock(apples, 3)
		stock(pears, 12)
		stock(kiwis, 0)
		supplier(apples, olga)
		supplier(pears, otto)
	end
	rules
end;

# ╔═╡ 3ccc4e1e-30b4-44ec-9307-ab10a5e7c748
md"""
You can't match a fact that isn't there. But you can put a pattern into `no(…)`. That is true if **no fact** matches it:

```julia
@rule (find_problems, rules) begin
	stock(_item, _)
	no(supplier(_item, _))
=>
	@posit problem(_item)
end
```

Say it aloud: *if there is stock of an item, and no supplier of that item, then the item is a problem.*
"""

# ╔═╡ d21d5233-994d-4a84-9c0a-94bb8be2bfa7
md"""
"Because of" shows only one fact. What is missing has no number, so there is nothing to point to. And as there is no fact, `no(…)` also can't give you a value. It only says yes or no.

### Exercise 1: don't order twice

This is the rule of lesson 2. But now some goods are already on their way, as facts such as `order(plums, 20)`. Change the rule so that it orders only if there is no order for the item yet, whatever its amount.
"""

# ╔═╡ e9f6169c-923e-4f90-8046-966e980a02f7
my_reorder = let
	rules = Ruleset()
	@rule (reorder, rules) begin
		stock(_item, _count < 5)
	=>
		@posit order(_item, 10)
	end
	rules
end;

# ╔═╡ 3485df55-be86-408a-a0cc-79757e886ed5
check_reorder(my_reorder)

# ╔═╡ 29ec06f2-2930-46b1-b8d7-08d8595d9432
solution(md"""
```julia
	@rule (reorder, rules) begin
		stock(_item, _count < 5)
		no(order(_item, _))
	=>
		@posit order(_item, 10)
	end
```

After the rule has run, its own condition is false: now there is an order. That is another way to make sure that a rule doesn't go on for ever.
""")

# ╔═╡ ee066db4-2f6a-4de6-88f3-b2809a9d54d4
md"""
## 2. Same item, or any item?

In `no(supplier(_item, _))`, there are two kinds of holes, and they mean different things:

- `_item` already has a value from the pattern above. So this is about suppliers **of this item**.
- `_` can be anything. So this is about **all** suppliers of it.

A variable that is new inside `no(…)` can be anything too, but you can put a constraint on it. That gives you a neat way to find the greatest of something. *The item with the most is the one for which no other item has more.*

### Exercise 2: the most

Write a rule that adds `most(pears)` if nothing has a higher count than the pears. Inside `no(…)`, you can compare a new variable with one from above, such as `_other > _count`.
"""

# ╔═╡ b2cfcd70-54c7-477b-b589-2f049ae81db2
my_most = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ 1c692c76-f4ff-49cd-8b0d-3f3911435822
check_most(my_most)

# ╔═╡ 0831a36c-a90b-4e9c-abac-5f926ef12ddc
solution(md"""
```julia
	@rule (find_most, rules) begin
		stock(_item, _count)
		no(stock(_, _other > _count))
	=>
		@posit most(_item)
	end
```

If two items have the same count, and nothing has more, then both are found.
""")

# ╔═╡ d58a46d9-8da2-4dc7-aaeb-11b6ed5c2b5a
md"""
In your shop, your rule does this:
"""

# ╔═╡ 7e9518f0-4087-49ad-9e86-e48c3310874a
md"""
## 3. Is everything done?

Now to some builders. They have four projects, and the tasks of a project are `done`, `open` or `waiting`:
"""

# ╔═╡ 5cf0e16e-4158-47e0-8d42-3d72f6fd9fd9
site = let
	rules = Ruleset()
	@facts (this_week, rules) begin
		project(house)
		project(shop)
		project(bridge)
		project(garden)
		task(house, walls, done)
		task(house, door, done)
		task(shop, paint, done)
		task(shop, roof, open)
		task(bridge, plan, waiting)
	end
	rules
end;

# ╔═╡ e4f02975-4387-4f18-b176-45cfeb304b4d
md"""
A project is finished if **all** of its tasks are done. There is an `all(…)` in Retiform, and you will see it in a moment. But for a single project, you need to turn the sentence around:

> All of its tasks are done. = There is **no** task of it that **isn't** done.

Both say the same, and the second one is a pattern with `no`. To say *isn't done*, use a constraint. In a constraint, a name needs a colon, as it is ordinary Julia: `_state != :done`.

### Exercise 3: finished projects

Write a rule that adds `finished(house)` if the house is a project, and all of its tasks are done.
"""

# ╔═╡ 480f85dc-8fb9-4d68-afab-94147f20df8c
my_finished = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ 612503c3-8459-4064-a4aa-3b8f9ae4c38b
check_finished(my_finished)

# ╔═╡ 037baeba-7174-4cc2-ab63-296e65d00b91
solution(md"""
```julia
	@rule (find_finished, rules) begin
		project(_project)
		no(task(_project, _, _state != :done))
	=>
		@posit finished(_project)
	end
```

`no(task(_project, _, open))` isn't enough. The plan of the bridge is waiting, which isn't open, but isn't done either.
""")

# ╔═╡ abe98bca-515c-4b13-89d8-5b1387644158
md"""
The rule finds the house, as it should. But it also finds the **garden**. Nobody has even begun to plan the garden! Is that a mistake of the engine?

## 4. All of nothing

For this part, there is only one project, so a task is just `task(walls, done)`. Retiform has four words for questions about many facts at once. Here is what each of them says in two situations:
"""

# ╔═╡ 9458f8f2-f21f-4a59-8cca-f1799c175f91
md"""
- `no` and `any` are opposites. So are `all` and `notall`.
- `all(task(_, done))` looks at **every** fact about `task`, and asks if it matches the pattern.

### Exercise 4: no tasks

And what do they say if there are **no** tasks, not a single one? Write `true` or `false` for each:

- `no(task(_, open))`
- `any(task(_, open))`
- `all(task(_, done))`
"""

# ╔═╡ a23cc97e-cf66-4e66-b4eb-77c1e43be70c
my_empty = (no = missing, any = missing, all = missing)

# ╔═╡ 54b56841-6fa3-46ff-bad0-67fb6cc5f5dc
check_empty(my_empty)

# ╔═╡ 50a9b12f-490e-4b7e-836a-c00d64dd45a0
solution(md"""
```julia
my_empty = (no = true, any = false, all = true)
```

The last one surprises most people. But think of *all my yachts are in the harbor*. If you don't have a yacht, nobody can prove you wrong.
""")

# ╔═╡ 3679a5b4-8850-4913-84a0-a48bf1e5e8f8
md"""
This isn't peculiar to Retiform. In Julia, and in most languages, `all` of an empty list is `true`:
"""

# ╔═╡ 04275165-f5ed-46fa-8325-423dfe91451f
all(task -> task == :done, [])

# ╔═╡ 8dd4c1d5-a905-4ba6-b0b4-89455e627fbd
md"""
So the engine is right about the garden: there is no task in it that isn't done. But it isn't what **we** meant.

## 5. Too early

And it gets worse. The garden is announced as finished. The next day, its first task arrives, `task(garden, trees, open)`. This is what the engine knows in the end:
"""

# ╔═╡ c6add9eb-ca97-444e-a406-955eced89f38
md"""
The garden is finished, and has an open task. **A rule doesn't take back what it has said.** Its condition isn't true any more, but the fact that it has added stays there, until somebody removes it.

So with `no` and `all`, **when** a rule runs suddenly matters. In lesson 1, it didn't: what is there stays there, and more facts only lead to more conclusions. But what is **missing** now may still come.

### Exercise 5: wait for the first task

Repair the rule. A project without any tasks shouldn't be announced.
"""

# ╔═╡ 7042cb78-59b3-4b3e-8044-637bc73fde77
my_announce = let
	rules = Ruleset()
	@rule (announce, rules) begin
		project(_project)
		no(task(_project, _, _state != :done))
	=>
		@posit finished(_project)
	end
	rules
end;

# ╔═╡ 8a7d1ec9-a016-4c8f-9913-1003dcb61140
check_announce(my_announce)

# ╔═╡ e60ffd94-c89a-4495-bc9f-285f190da642
solution(md"""
```julia
	@rule (announce, rules) begin
		project(_project)
		any(task(_project, _, _))
		no(task(_project, _, _state != :done))
	=>
		@posit finished(_project)
	end
```

A plain pattern `task(_project, _, _)` instead of the `any` works too. But then the rule runs once for **each** task of the house. With `any`, it runs once, however many tasks there are.
""")

# ╔═╡ 9905c956-5b06-41ff-9af5-1d727ef5c839
md"""
With your rule, the next day looks like this:
"""

# ╔═╡ 05a5b1da-7889-4c33-ab16-f9b2a0ce0690
md"""
### When the facts come from another rule

The same thing happens within a single run. Here, a rule makes the suppliers from contracts. Kiwis have a contract, but when `find_problems` looks, the other rule hasn't run yet:
"""

# ╔═╡ 96fe9e35-ac98-4cb9-b5ac-4f7b29f7fc49
md"""
In the end, the kiwis have a supplier, and are still a problem. Every single step was right. There are three ways out:

1. **Ask for more**, so that the rule can't run too early. You did that in exercise 5.
2. **Let the other rule run first.** For that, rules have priorities. They come in lesson 6.
3. **Take it back.** One more rule removes what is no longer true:

```julia
@rule (solved, rules) begin
	_problem = problem(_item)
	supplier(_item, _)
=>
	retract(_problem)
end
```
"""

# ╔═╡ 4449f1b4-3e1d-4cf8-bbac-2a313bfd2667
md"""
The third one is often the best if news can come at any time.

## 6. Three common mistakes

**Writing `no` too early in the rule.** The patterns are read from top to bottom. Here, `no(…)` comes first, when `_item` has no value yet:

```julia
	no(supplier(_item, _))
	stock(_item, _)
```
"""

# ╔═╡ f6a9eb82-bfbb-489a-b6a7-9c47a082b370
md"""
It now asks if there is no supplier **at all**. There are two, so the rule never runs. Put `no` below the pattern that gives the variable its value.

**Thinking that `all` is about one project.** This looks as if it said "all tasks of this project are done":

```julia
	project(_project)
	all(task(_project, _, done))
```
"""

# ╔═╡ 430f7c3b-d7d4-429c-baf7-d3ca7420544e
md"""
But `all` looks at **every** fact about `task`. So this asks if all the tasks in the world belong to this project and are done. Turn it around, and use `no`.

**A spelling mistake inside `no`.** In lesson 2, a pattern with a mistake never matched, and the rule did nothing. Inside `no`, it is the other way round. `no(suplier(_item, _))` is **always** true:
"""

# ╔═╡ fc5efc96-819c-4214-9dab-8cb7843ae7ab
md"""
So if a rule with `no` runs too often, look at the spelling first.

## Summary

- `no(…)` is true if no fact matches the pattern, and `any(…)` if at least one does. `all(…)` is true if every fact with that predicate matches.
- They only answer yes or no. They don't give a value to a variable, and the rule runs once, however many facts there are.
- A variable from a pattern above keeps its value inside them. So the order of the patterns matters here.
- *All of its tasks are done* is *there is no task of it that isn't done*.
- Without any facts, `no` and `all` are true. Add an `any` if that isn't what you mean.
- A rule doesn't take back what it has added. What is missing now may come later.

## If you want more

1. In the family of lesson 1, who has no children? Write a rule with `no`. Who should come out?
2. Write a rule that finds the item with the second highest count. (`most` can help.)
3. What could be the use of `notall(task(_, done))`? Can you say the same with `any`?

**Next:** so far, facts have said what is true. In lesson 5, they say what you **want**: move this tower. Rules then turn a big goal into smaller ones, until they are easy.
"""

# ╔═╡ 396d1807-771a-4a70-ad8e-069a93b21f24
# The lesson's own copies of the rules
find_problems = let
	rules = Ruleset()
	@rule (find_problems, rules) begin
		stock(_item, _)
		no(supplier(_item, _))
	=>
		@posit problem(_item)
	end
	rules
end;

# ╔═╡ d85ed6cd-e94c-436c-a188-dce3db05c0ae
# The rule of exercise 3
find_finished = let
	rules = Ruleset()
	@rule (find_finished, rules) begin
		project(_project)
		no(task(_project, _, _state != :done))
	=>
		@posit finished(_project)
	end
	rules
end;

# ╔═╡ 7ceff5c3-b1f9-45c3-bee4-4a825df05ae8
# A shop with a contract
kiwis = let
	rules = Ruleset()
	@facts (facts, rules) begin
		stock(kiwis, 0)
		contract(kiwis, otto)
	end
	rules
end;

# ╔═╡ 192d08c6-e489-47f0-a184-ceb9bf7467ea
# Makes the suppliers
suppliers_from_contracts = let
	rules = Ruleset()
	@rule (make_suppliers, rules) begin
		contract(_item, _name)
	=>
		@posit supplier(_item, _name)
	end
	rules
end;

# ╔═╡ f53b534c-41ab-47be-8925-8e80bbf05711
# Takes a problem back
solved = let
	rules = Ruleset()
	@rule (solved, rules) begin
		_problem = problem(_item)
		supplier(_item, _)
	=>
		retract(_problem)
	end
	rules
end;

# ╔═╡ 13e0f24f-85e4-4553-b154-867ecb4dea59
# The first common mistake
no_comes_first = let
	rules = Ruleset()
	@rule (find_problems, rules) begin
		no(supplier(_item, _))
		stock(_item, _)
	=>
		@posit problem(_item)
	end
	rules
end;

# ╔═╡ c4ffc4da-3092-46a9-8a25-0506babfab03
# The second one
all_for_one = let
	rules = Ruleset()
	@rule (find_finished, rules) begin
		project(_project)
		all(task(_project, _, done))
	=>
		@posit finished(_project)
	end
	rules
end;

# ╔═╡ cd465318-c005-4ed2-b50d-a1a70e4a0b5f
# And the third one
misspelled = let
	rules = Ruleset()
	@rule (find_problems, rules) begin
		stock(_item, _)
		no(suplier(_item, _))
	=>
		@posit problem(_item)
	end
	rules
end;

# ╔═╡ 05fd1f69-9581-4c5b-a293-8e75ac677b62
# The four words of part 4, each as a rule of its own
words = ["no(task(_, open))" => let
		rules = Ruleset()
		@rule (word, rules) begin
			no(task(_, open))
		=>
			nothing
		end
		rules
	end,
	"any(task(_, open))" => let
		rules = Ruleset()
		@rule (word, rules) begin
			any(task(_, open))
		=>
			nothing
		end
		rules
	end,
	"all(task(_, done))" => let
		rules = Ruleset()
		@rule (word, rules) begin
			all(task(_, done))
		=>
			nothing
		end
		rules
	end,
	"notall(task(_, done))" => let
		rules = Ruleset()
		@rule (word, rules) begin
			notall(task(_, done))
		=>
			nothing
		end
		rules
	end];

# ╔═╡ 07d26e7b-a3fa-47d9-83b9-450cfcc32911
"What the engine does with some rules, step by step."
function show_steps(rulesets...)
	all(r -> r isa Ruleset, rulesets) || return Markdown.parse("There are no rules to run yet.")
	result = try
		run_rules(rulesets...; limit = 200)
	catch
		return Markdown.parse("The rules stopped with an error. The box above says more.")
	end
	isempty(result.steps) && return Markdown.parse("No rule has run.")
	# Rules that don't stop: the first steps are enough
	steps_table(result.finished ? result.steps : result.steps[1:6])
end

# ╔═╡ f52f5a43-050c-4557-a5e6-0b191b517eb3
show_steps(shop, find_problems)

# ╔═╡ 3ef182f4-ae1e-4064-b52c-e2d0dfa6e84c
show_steps(shop, my_most)

# ╔═╡ ff717f85-6829-4b97-bf17-1c91e9e103a5
solution(show_steps(site, find_finished); summary = "Show what the rule finds")

# ╔═╡ d6f50e20-af36-4aab-99ef-4fd25939b85f
show_steps(kiwis, suppliers_from_contracts, find_problems)

# ╔═╡ 3023fd80-78c1-4d41-b893-68468381aa75
show_steps(kiwis, suppliers_from_contracts, find_problems, solved)

# ╔═╡ 979411e6-7cd4-4318-a88a-a3c2491ef3f6
"What each of the four words says when all tasks are done, when one is open, and when there are none."
function show_words(with_empty)
	situations = [facts_only((:task, :walls, :done), (:task, :door, :done)), facts_only((:task, :walls, :done), (:task, :door, :open)), facts_only()]
	answer(rules, facts) = isempty(run_rules(facts, rules).steps) ? "false" : "**true**"
	code(text) = "`$(replace(text, ' ' => '\u00a0'))`"
	n = with_empty ? 3 : 2
	rows = ["| $(code(word)) | $(join((answer(rules, facts) for facts in situations[1:n]), " | ")) |\n" for (word, rules) in words]
	Markdown.parse("| | walls and door are done | walls are done, door is open |" * (with_empty ? " no tasks |" : "") *
		"\n|:--|" * ":--|"^n * "\n" * join(rows))
end

# ╔═╡ 6d01c577-d604-465f-a4af-0b511c010a5b
show_words(false)

# ╔═╡ 18cce371-82fd-44e3-afdd-33afeb1d6af1
solution(show_words(true); summary = "Show the table with all three situations")

# ╔═╡ 7186bb1e-ae12-4e57-8520-72c511d2913e
"What is known about the garden when its first task arrives a day later."
function show_garden(rules)
	rules isa Ruleset || return Markdown.parse("There are no rules to run yet.")
	facts = try
		run_rules(site, rules; news = facts_only((:task, :garden, :trees, :open)), limit = 200).facts
	catch
		return Markdown.parse("The rule stopped with an error. The box above says more.")
	end
	about = [f for f in facts if :garden in f.arguments]
	Markdown.parse(join(("`$(replace(string(f), ' ' => '\u00a0'))`" for f in about), ", ", " and "))
end

# ╔═╡ 7a4129c1-f5ff-46c8-927e-b99a9aa0e63b
show_garden(find_finished)

# ╔═╡ 46a2cac9-0f0d-492e-bcf6-efc55ece1894
show_garden(my_announce)

# ╔═╡ 2cc010d3-1a02-422c-b23c-a9d1a6aff136
"How often a rule runs."
function show_count(facts, rules)
	steps = run_rules(facts, rules).steps
	isempty(steps) && return Markdown.parse("The rule runs **0** times.")
	Markdown.parse("The rule runs **$(length(steps))** times, and adds " * join(("`$(only(s.so))`" for s in steps), ", ", " and ") * ".")
end

# ╔═╡ 773f8b8b-7a22-4871-ad21-b68bd0490767
show_count(shop, no_comes_first)

# ╔═╡ 70ecb43c-4a98-46d7-8b65-5905582fd0f6
show_count(site, all_for_one)

# ╔═╡ 99720564-d07d-4e9c-9238-600f7601611e
show_count(shop, misspelled)

# ╔═╡ Cell order:
# ╟─583fea5d-f2ad-4296-bf18-52d2ed7d3d23
# ╟─86525003-0c23-4ca9-8f00-f1bcd9754abc
# ╟─f3072ae5-3bc0-4863-acff-a02c25e43da5
# ╠═43d17642-4f10-486b-9435-6410c86ab6c1
# ╟─3ccc4e1e-30b4-44ec-9307-ab10a5e7c748
# ╟─f52f5a43-050c-4557-a5e6-0b191b517eb3
# ╟─d21d5233-994d-4a84-9c0a-94bb8be2bfa7
# ╠═e9f6169c-923e-4f90-8046-966e980a02f7
# ╟─3485df55-be86-408a-a0cc-79757e886ed5
# ╟─29ec06f2-2930-46b1-b8d7-08d8595d9432
# ╟─ee066db4-2f6a-4de6-88f3-b2809a9d54d4
# ╠═b2cfcd70-54c7-477b-b589-2f049ae81db2
# ╟─1c692c76-f4ff-49cd-8b0d-3f3911435822
# ╟─0831a36c-a90b-4e9c-abac-5f926ef12ddc
# ╟─d58a46d9-8da2-4dc7-aaeb-11b6ed5c2b5a
# ╟─3ef182f4-ae1e-4064-b52c-e2d0dfa6e84c
# ╟─7e9518f0-4087-49ad-9e86-e48c3310874a
# ╠═5cf0e16e-4158-47e0-8d42-3d72f6fd9fd9
# ╟─e4f02975-4387-4f18-b176-45cfeb304b4d
# ╠═480f85dc-8fb9-4d68-afab-94147f20df8c
# ╟─612503c3-8459-4064-a4aa-3b8f9ae4c38b
# ╟─037baeba-7174-4cc2-ab63-296e65d00b91
# ╟─ff717f85-6829-4b97-bf17-1c91e9e103a5
# ╟─abe98bca-515c-4b13-89d8-5b1387644158
# ╟─6d01c577-d604-465f-a4af-0b511c010a5b
# ╟─9458f8f2-f21f-4a59-8cca-f1799c175f91
# ╠═a23cc97e-cf66-4e66-b4eb-77c1e43be70c
# ╟─54b56841-6fa3-46ff-bad0-67fb6cc5f5dc
# ╟─50a9b12f-490e-4b7e-836a-c00d64dd45a0
# ╟─18cce371-82fd-44e3-afdd-33afeb1d6af1
# ╟─3679a5b4-8850-4913-84a0-a48bf1e5e8f8
# ╠═04275165-f5ed-46fa-8325-423dfe91451f
# ╟─8dd4c1d5-a905-4ba6-b0b4-89455e627fbd
# ╟─7a4129c1-f5ff-46c8-927e-b99a9aa0e63b
# ╟─c6add9eb-ca97-444e-a406-955eced89f38
# ╠═7042cb78-59b3-4b3e-8044-637bc73fde77
# ╟─8a7d1ec9-a016-4c8f-9913-1003dcb61140
# ╟─e60ffd94-c89a-4495-bc9f-285f190da642
# ╟─9905c956-5b06-41ff-9af5-1d727ef5c839
# ╟─46a2cac9-0f0d-492e-bcf6-efc55ece1894
# ╟─05a5b1da-7889-4c33-ab16-f9b2a0ce0690
# ╟─d6f50e20-af36-4aab-99ef-4fd25939b85f
# ╟─96fe9e35-ac98-4cb9-b5ac-4f7b29f7fc49
# ╟─3023fd80-78c1-4d41-b893-68468381aa75
# ╟─4449f1b4-3e1d-4cf8-bbac-2a313bfd2667
# ╟─773f8b8b-7a22-4871-ad21-b68bd0490767
# ╟─f6a9eb82-bfbb-489a-b6a7-9c47a082b370
# ╟─70ecb43c-4a98-46d7-8b65-5905582fd0f6
# ╟─430f7c3b-d7d4-429c-baf7-d3ca7420544e
# ╟─99720564-d07d-4e9c-9238-600f7601611e
# ╟─fc5efc96-819c-4214-9dab-8cb7843ae7ab
# ╟─8cdf6cd9-4cec-49e8-a186-bae170e8a228
# ╟─396d1807-771a-4a70-ad8e-069a93b21f24
# ╟─d85ed6cd-e94c-436c-a188-dce3db05c0ae
# ╟─7ceff5c3-b1f9-45c3-bee4-4a825df05ae8
# ╟─192d08c6-e489-47f0-a184-ceb9bf7467ea
# ╟─f53b534c-41ab-47be-8925-8e80bbf05711
# ╟─13e0f24f-85e4-4553-b154-867ecb4dea59
# ╟─c4ffc4da-3092-46a9-8a25-0506babfab03
# ╟─cd465318-c005-4ed2-b50d-a1a70e4a0b5f
# ╟─05fd1f69-9581-4c5b-a293-8e75ac677b62
# ╟─07d26e7b-a3fa-47d9-83b9-450cfcc32911
# ╟─979411e6-7cd4-4318-a88a-a3c2491ef3f6
# ╟─7186bb1e-ae12-4e57-8520-72c511d2913e
# ╟─2cc010d3-1a02-422c-b23c-a9d1a6aff136
