### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Why Rete is fast"
#> description = "Lesson 8 of Rules with Retiform: what a simple engine repeats, how a network remembers it, and how to measure the difference"

using Markdown
using InteractiveUtils

# ╔═╡ c4cd2706-c20b-494c-a845-348c8e5571fa
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "08-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ e40b2642-e40c-41c0-84f9-ea18811b8dd3
md"""
# Why Rete is fast

*Rules with Retiform, lesson 8 of 10. About an hour.*

In lesson 3, you built a small engine. It works, but with a family of 16 people, it already has to match patterns with facts hundreds of thousands of times. Retiform gives the same answers, and hardly does any work. **What does it know that our engine doesn't?**

By the end you will be able to:

- see what an engine repeats, and how it can remember it;
- read the network that Retiform makes from your rules;
- measure how long rules take, and make slow ones faster.

**Before you start:** do lesson 3. You need bindings, such as `Dict(:_person => :emma)`, and how a rule with two patterns is matched.
"""

# ╔═╡ 40c1880e-a0f2-4a77-a7ed-2ede486b3a51
TableOfContents(title = "Lesson 8")

# ╔═╡ ec86fbcb-f6c0-4500-a19d-06fd628af474
md"""
## 1. The same question, again and again

Here is the small engine again, with the two rules about ancestors. The people are in one long line, each the child of the next. A **try** is one pattern, compared with one fact. This time, we also count how many of the tries are **different**:
"""

# ╔═╡ 2c9f0687-ea16-4ca4-b495-808dc1c90f7b
show_repeats()

# ╔═╡ 6e2ea470-fd55-496c-9e01-e36773916265
md"""
With 16 people, almost every try has been made before, with the same pattern, the same fact and the same bindings. So it also had the same result. The engine has just forgotten it.

Why does it ask again? Because after each step, it starts from the beginning. But a step adds **one** fact. All the others are as they were.

### Exercise 1: one new fact

An engine has a rule with the single pattern `parent(_person, _parent)`, and it knows 100 facts. In one round, it has compared all of them with the pattern. Then **one** new fact arrives. How many tries does the next round take

- in our small engine?
- in an engine that remembers which of the old facts fit?
"""

# ╔═╡ e812fb91-faae-4b71-8885-0fc275e8c349
my_tries = (small = missing, memory = missing)

# ╔═╡ 3b1ad588-3468-466e-abff-6c45709c60f2
check_new_tries(my_tries)

# ╔═╡ 14977f86-8353-4c6e-9078-1b3dc0ed6093
solution(md"""
```julia
my_tries = (small = 101, memory = 1)
```
""")

# ╔═╡ d9a48322-fdf8-4518-a47f-e4b3e780de45
md"""
## 2. What to remember

For a rule with one pattern, it is easy: keep a list of the facts that fit, or rather of their bindings. If a new fact fits as well, add its bindings to the list.

With two patterns, we keep a list for each of them. This is rule 2, with the facts of a small family:

| Pattern | What fits |
|:--|:--|
| `ancestor(_parent, _ancestor)` | `_parent` = clara, `_ancestor` = ann |
| `parent(_person, _parent)` | `_person` = emma, `_parent` = clara |
| | `_person` = zoe, `_parent` = emma |

Now `ancestor(emma, clara)` arrives. It fits the first pattern, and gives `_parent` = emma, `_ancestor` = clara. Which facts about parents go with it? We don't have to look at any **fact** for that, but only at the second list. The last row has the same `_parent`. So Clara is an ancestor of Zoe.

To put two bindings together like that is called a **join**.

### Exercise 2: the join

Write a function that joins two bindings. If they agree on **all** variables that are in both, it returns a new `Dict` with everything that they know. If not, it returns `nothing`.

These may help: `keys(right)` are the variables in `right`, `haskey(left, v)` asks if `v` is in `left`, and `merge(left, right)` makes a new `Dict` from both.
"""

# ╔═╡ c561ae7e-cfca-4357-a386-46970774f4be
function my_join(left, right)
	return missing
end

# ╔═╡ 1076acb2-265f-460a-95de-92bd92a217db
check_join(my_join)

# ╔═╡ 6e1fa198-80ae-46e7-92cf-03ce76401343
solution(md"""
```julia
function my_join(left, right)
	for v in keys(right)
		if haskey(left, v) && left[v] != right[v]
			return nothing
		end
	end
	return merge(left, right)
end
```
""")

# ╔═╡ 9c93d0b9-35be-4944-a34a-ec11fec88bf2
md"""
The notebook has an engine with such lists, and it uses **your** `my_join`. Each new fact is compared with each pattern once, and after that, the engine only joins. This is the work that it takes, for the same families as above:
"""

# ╔═╡ 9a065377-a956-4b6d-a9b9-aa82b3a41582
show_work(my_join)

# ╔═╡ 73fa60a8-6aa7-4f29-a78e-f1b126067097
md"""
With a `my_join` that works, both engines find exactly the same ancestors. But with 16 people, the second one only matches 405 times and joins 1,935 pairs, instead of making 710,270 tries. Each fact is matched with each of the three patterns **once** in its life, however long the engine runs.

This is the idea of **Rete**. Charles Forgy invented it in the 1970s, and most rule engines still use it in one form or another.

## 3. A network

*Rete* is Latin for *net*. The lists are the knots of the net, and new facts run along its strings.

Here is a shop with three rules:

```julia
@rule (send, rules) begin
	order(_customer, _item)
	stock(_item, _count)
=>
	@posit send(_item, _customer)
end

@rule (sorry, rules) begin
	order(_customer, _item)
	no(stock(_item, _))
=>
	@posit sorry(_customer, _item)
end

@rule (hurry, rules) begin
	order(_customer, _item)
	friend(_customer)
=>
	@posit hurry(_customer, _item)
end
```

When you activate rules, Retiform makes a network from them. This is the one for these three:
"""

# ╔═╡ 2eaf4ad2-74ab-43ac-b9a4-be1939685f32
md"""
Read it from top to bottom:

- An **M** node is a pattern. It keeps the facts that *match* it.
- A **J** node is a *join*. It gets what was known so far from above, and the facts of its pattern from the left. It keeps the pairs that go together.
- `(no)` marks a join that only lets something through if there is **no** fact that goes with it.
- An **R** node is the end of a *rule*. What arrives there is ready to run.
- `J1` is the start. Nothing is known there yet.

### Exercise 3: what is shared

Which nodes do **all three** rules use? Write their names. One is there already.
"""

# ╔═╡ 0fd6d8cd-1bc9-407e-b3da-4e81bfec5ee8
my_shared = [:J1]

# ╔═╡ 99bf2b9b-b246-4f46-a3d8-ca8e8407cd6e
check_shared(my_shared)

# ╔═╡ 89eccfa7-ecb1-43cb-94c3-b1891d061070
solution(md"""
```julia
my_shared = [:J1, :J2, :M1]
```

All three rules start with `order(_customer, _item)`. So Retiform makes that part only once, and the orders are also kept only once.
""")

# ╔═╡ 80922c5c-671d-49aa-93e8-6303d613d2f9
md"""
That is a second way to save work. If 50 rules start with the same patterns, those patterns are matched once, and not 50 times. It only works from the top. If `hurry` asked for the friend first, and then for the order, it would need joins of its own.

### A fact on its way

This is the same network, with three orders, two items in stock, and one friend, Ann:
"""

# ╔═╡ 7df11a4f-4872-43c5-b2c6-03da0d65d9bc
md"""
**Predict first:** now Carl becomes a friend, too. Which nodes have something to do?
"""

# ╔═╡ 2959c672-6ce8-4126-bdbe-caa56ed7720a
md"""
The blue ones have something new: the pattern for friends, the join next to it, and the rule. The other two rules don't even notice. In our small engine, all three rules would have been matched again, with all the facts.

If a fact is **removed**, it goes the same way, and what was kept because of it disappears.

Retiform has one more trick. Its joins don't go through the whole list. The bindings are in an index, by the values of the variables that both sides have. So to find the orders of Carl, it looks under *Carl*, as in a phone book.

(You can get a picture of the network of your own rules. `graph_network("rules.dot")`, inside of `@inference`, writes a file for the free program Graphviz.)

## 4. Measure it

So much for counting. How much **time** does it save? In Julia, `@elapsed f()` runs `f()` and gives the seconds that it took. But be careful. This is the same function, called four times:
"""

# ╔═╡ 9955d83b-d4ef-47d4-86b3-a9203b287ee6
show_first_runs()

# ╔═╡ ebcdfa0c-1d26-44bc-9cf9-794def0df544
md"""
The first run is far slower, as Julia **compiles** a function when it is first used. And any run can be slow because your computer is busy with something else.

### Exercise 4: a fair clock

Write a function that runs `f` at least three times, and returns the time that says most about `f` itself.

(In Julia, `[@elapsed(f()) for k in 1:5]` is a list of five times. `minimum`, `maximum` and `sum` work on lists.)
"""

# ╔═╡ 98e9f7de-dc7b-4bbd-90d9-e168456bcbb7
function my_time(f)
	return missing
end

# ╔═╡ 4eea4768-9817-4aca-a250-8a6684997a82
check_time(my_time)

# ╔═╡ 70c39816-77c4-4a29-ae7e-1808450db466
solution(md"""
```julia
function my_time(f)
	return minimum(@elapsed(f()) for k in 1:5)
end
```
""")

# ╔═╡ bd5b8fa1-1581-4919-8c07-1b72ed84ff3c
md"""
Here are both engines with the same families. The notebook has just measured them. (If you are reading the web page, the times are from the computer that made it.)
"""

# ╔═╡ 0ac3dfce-7411-4331-9309-6712807a0472
show_times()

# ╔═╡ 7db63350-4670-4e06-9f27-6bd265979675
md"""
The most important thing isn't how much faster Retiform is, but that the difference **grows**. With 32 people, the small engine took almost half a minute on the computer that this lesson was written on. For Retiform, that is still nothing:
"""

# ╔═╡ 7f17d4fd-6139-46f3-857a-6bc2700fd326
show_retiform_times()

# ╔═╡ 3aa6041c-3c48-4005-be0a-65d40c91544d
md"""
With twice as many people, there are about four times as many facts about ancestors to find. That takes more time in any engine. But Retiform does little more than that.

(Not all of the difference is Rete. Our small engine was made to be read, and not to be fast. But no matter how well you write it, it would still repeat itself.)

## 5. The order of the patterns

The network follows the order in which **you** write the patterns. So you can also make a slow one.

There are 200 customers and 50 shops in five cities, and each customer has one favorite shop. This rule finds the customers whose favorite shop is in their own city:

```julia
@rule (near, rules) begin
	customer(_name, _city)
	shop(_shop, _city)
	favorite(_name, _shop)
=>
	@posit near(_name, _shop)
end
```

The first two patterns are joined by the city. In each city, there are 40 customers and 10 shops, which makes 400 pairs, and 2,000 for all five. The network finds and keeps every one of them, and the last pattern then throws nearly all of them away.

### Exercise 5: a better order

Put the three patterns into an order that keeps fewer matches. The rule must still find the same facts.
"""

# ╔═╡ 006630e0-91b0-426d-8d20-7c6959bb6175
my_near = let
	rules = Ruleset()
	@rule (near, rules) begin
		customer(_name, _city)
		shop(_shop, _city)
		favorite(_name, _shop)
	=>
		@posit near(_name, _shop)
	end
	rules
end;

# ╔═╡ 6f460c15-bb2a-4ece-acd8-6789b7445e9c
check_near(my_near)

# ╔═╡ 1e0c52d6-73aa-4684-b8c1-a2b90e14d85a
solution(md"""
```julia
@rule (near, rules) begin
	customer(_name, _city)
	favorite(_name, _shop)
	shop(_shop, _city)
=>
	@posit near(_name, _shop)
end
```

Each customer has one favorite shop, so there are never more than 200 matches. Other orders are as good: what matters is that `favorite` is among the first two.
""")

# ╔═╡ 5769eb09-4f95-40ea-bb15-82b8c4870041
md"""
Compare your rule with the one above:
"""

# ╔═╡ 91d7626a-3209-405b-a67b-54273ca1d9e5
md"""
So to make rules faster:

- Put patterns first that only a **few** facts fit.
- Let each pattern have a variable in common with those before it.
- If several rules are about the same thing, let them **start** with the same patterns.

## 6. What it costs

Nothing is free. Rete saves time, and pays with **memory**: every node keeps its matches. And if a fact changes, the matches have to be taken out of all nodes, and put in again. So if nearly all facts change in every step, there is little to remember.

In most programs, it is the other way round: there are many facts, and each step changes a few. For that, Rete was made.

## 7. Three common mistakes

**Patterns with nothing in common.** Somebody leaves out the city, and just wants each customer's favorite shop:

```julia
@rule (near, rules) begin
	customer(_name, _)
	shop(_shop, _)
	favorite(_name, _shop)
=>
	@posit near(_name, _shop)
end
```

The first two patterns have no variable in common. So every customer goes with every shop:
"""

# ╔═╡ 75b00220-fbe8-4e9e-b339-f51fa0df6e4a
md"""
The result is the same. If a rule is strangely slow, look for this first.

**A comparison instead of the same name.** These two patterns mean the same as `order(_customer, _item)` and `stock(_item, _count)`:

```julia
	order(_customer, _item)
	stock(_other == _item, _count)
```

But here, the engine can't know that it only has to look under one name. It compares each order with each item in stock:
"""

# ╔═╡ 68f9692f-3b69-4abb-8192-d88b2b785252
md"""
If two things have to be **equal**, give them the same name. Comparisons are for everything else, such as `<`.

**Making everything fast.** Here is the slow order of part 5 again, but with 10 customers and 5 shops:
"""

# ╔═╡ e46bf360-9ceb-408c-99f0-69ebf39aeae6
md"""
Nobody will ever notice the difference. Write rules so that they are easy to read. Measure them with as many facts as you will really have, and only then change what is slow.

## Summary

- A simple engine compares everything with everything after each step, and nearly always gets the same answers again.
- A Rete engine remembers which facts fit each pattern, and which of them go together. A new fact only has to be joined with that.
- Rules that start with the same patterns share a part of the network.
- To measure, run something several times, and take the shortest time.
- The order of the patterns decides how much the network has to keep.
- Use the same variable for things that have to be equal.

## If you want more

1. Write an engine with such lists yourself, for rules with one or two patterns. Start from your engine of lesson 3.
2. Change your `my_time` so that it runs `f` only once. By how much do the results change from one time to the next?
3. Look at the network of lesson 5's rules with `graph_network`. Which of them share something?

**Next:** so far, rules go from what they know to what follows from it, whether anybody wants to know it or not. In lesson 9, they start from a question, and work backward.
"""

# ╔═╡ 60283fe9-c916-4d76-b060-f9735a20d614
# The three rules of part 3
shop_rules = let
	rules = Ruleset()
	@rule (send, rules) begin
		order(_customer, _item)
		stock(_item, _count)
	=>
		@posit send(_item, _customer)
	end
	@rule (sorry, rules) begin
		order(_customer, _item)
		no(stock(_item, _))
	=>
		@posit sorry(_customer, _item)
	end
	@rule (hurry, rules) begin
		order(_customer, _item)
		friend(_customer)
	=>
		@posit hurry(_customer, _item)
	end
	rules
end;

# ╔═╡ 561b6dda-340a-44a3-a8c9-64cea9c550d5
show_network(shop_rules)

# ╔═╡ efe67115-1dbb-4c86-947d-581faf8391cb
# Three orders, two items and a friend
orders = let
	rules = Ruleset()
	@facts (orders, rules) begin
		order(ann, apples)
		order(ben, pears)
		order(carl, figs)
		stock(apples, 30)
		stock(figs, 12)
		friend(ann)
	end
	rules
end;

# ╔═╡ dc54f318-fba1-4767-9c9e-892064eb4480
show_network(shop_rules, orders; counts = true)

# ╔═╡ a24289f2-5c31-4651-97e6-9b8550028529
show_network(shop_rules, orders; news = facts_only((:friend, :carl)), counts = true)

# ╔═╡ 0e248825-ef00-4f95-bf56-993beebee4a7
# The first order of part 5
near_slow = let
	rules = Ruleset()
	@rule (near, rules) begin
		customer(_name, _city)
		shop(_shop, _city)
		favorite(_name, _shop)
	=>
		@posit near(_name, _shop)
	end
	rules
end;

# ╔═╡ 0e5044cd-b6ac-4c3a-9797-61053ec92b95
show_orders("the first order" => near_slow, "yours" => my_near)

# ╔═╡ 116533b8-76dd-4afa-9648-678cb8202818
# A better one
near_fast = let
	rules = Ruleset()
	@rule (near, rules) begin
		customer(_name, _city)
		favorite(_name, _shop)
		shop(_shop, _city)
	=>
		@posit near(_name, _shop)
	end
	rules
end;

# ╔═╡ ff87571a-a8ec-4f8f-9c65-a5c394d1764c
show_orders("the first order" => near_slow, "the better order" => near_fast; customers = 10, shops = 5)

# ╔═╡ 096d2673-1f8a-44d2-ad72-40683d5fba71
# The first common mistake
near_cross = let
	rules = Ruleset()
	@rule (near, rules) begin
		customer(_name, _)
		shop(_shop, _)
		favorite(_name, _shop)
	=>
		@posit near(_name, _shop)
	end
	rules
end;

# ╔═╡ 7bf2fae3-a683-40c2-a194-522b4f8b6f05
# The same in a better order
near_chain = let
	rules = Ruleset()
	@rule (near, rules) begin
		customer(_name, _)
		favorite(_name, _shop)
		shop(_shop, _)
	=>
		@posit near(_name, _shop)
	end
	rules
end;

# ╔═╡ dd57f957-7535-4e69-a9e8-63f67d18d46f
show_orders("favorite last" => near_cross, "favorite in the middle" => near_chain)

# ╔═╡ d8a2d349-beff-4756-b557-ba4d9d950662
# Two patterns with the same name
send_same = let
	rules = Ruleset()
	@rule (send, rules) begin
		order(_customer, _item)
		stock(_item, _count)
	=>
		@posit send(_item, _customer)
	end
	rules
end;

# ╔═╡ b87f1d63-36a4-4e39-b657-7a3e68da166f
# The same with a comparison
send_compared = let
	rules = Ruleset()
	@rule (send, rules) begin
		order(_customer, _item)
		stock(_other == _item, _count)
	=>
		@posit send(_item, _customer)
	end
	rules
end;

# ╔═╡ 329f4d9b-b7aa-48c8-b44c-8344fbb11e24
show_same_name(send_same, send_compared)

# ╔═╡ Cell order:
# ╟─e40b2642-e40c-41c0-84f9-ea18811b8dd3
# ╟─40c1880e-a0f2-4a77-a7ed-2ede486b3a51
# ╟─ec86fbcb-f6c0-4500-a19d-06fd628af474
# ╟─2c9f0687-ea16-4ca4-b495-808dc1c90f7b
# ╟─6e2ea470-fd55-496c-9e01-e36773916265
# ╠═e812fb91-faae-4b71-8885-0fc275e8c349
# ╟─3b1ad588-3468-466e-abff-6c45709c60f2
# ╟─14977f86-8353-4c6e-9078-1b3dc0ed6093
# ╟─d9a48322-fdf8-4518-a47f-e4b3e780de45
# ╠═c561ae7e-cfca-4357-a386-46970774f4be
# ╟─1076acb2-265f-460a-95de-92bd92a217db
# ╟─6e1fa198-80ae-46e7-92cf-03ce76401343
# ╟─9c93d0b9-35be-4944-a34a-ec11fec88bf2
# ╟─9a065377-a956-4b6d-a9b9-aa82b3a41582
# ╟─73fa60a8-6aa7-4f29-a78e-f1b126067097
# ╟─561b6dda-340a-44a3-a8c9-64cea9c550d5
# ╟─2eaf4ad2-74ab-43ac-b9a4-be1939685f32
# ╠═0fd6d8cd-1bc9-407e-b3da-4e81bfec5ee8
# ╟─99bf2b9b-b246-4f46-a3d8-ca8e8407cd6e
# ╟─89eccfa7-ecb1-43cb-94c3-b1891d061070
# ╟─80922c5c-671d-49aa-93e8-6303d613d2f9
# ╟─dc54f318-fba1-4767-9c9e-892064eb4480
# ╟─7df11a4f-4872-43c5-b2c6-03da0d65d9bc
# ╟─a24289f2-5c31-4651-97e6-9b8550028529
# ╟─2959c672-6ce8-4126-bdbe-caa56ed7720a
# ╟─9955d83b-d4ef-47d4-86b3-a9203b287ee6
# ╟─ebcdfa0c-1d26-44bc-9cf9-794def0df544
# ╠═98e9f7de-dc7b-4bbd-90d9-e168456bcbb7
# ╟─4eea4768-9817-4aca-a250-8a6684997a82
# ╟─70c39816-77c4-4a29-ae7e-1808450db466
# ╟─bd5b8fa1-1581-4919-8c07-1b72ed84ff3c
# ╟─0ac3dfce-7411-4331-9309-6712807a0472
# ╟─7db63350-4670-4e06-9f27-6bd265979675
# ╟─7f17d4fd-6139-46f3-857a-6bc2700fd326
# ╟─3aa6041c-3c48-4005-be0a-65d40c91544d
# ╠═006630e0-91b0-426d-8d20-7c6959bb6175
# ╟─6f460c15-bb2a-4ece-acd8-6789b7445e9c
# ╟─1e0c52d6-73aa-4684-b8c1-a2b90e14d85a
# ╟─5769eb09-4f95-40ea-bb15-82b8c4870041
# ╟─0e5044cd-b6ac-4c3a-9797-61053ec92b95
# ╟─91d7626a-3209-405b-a67b-54273ca1d9e5
# ╟─dd57f957-7535-4e69-a9e8-63f67d18d46f
# ╟─75b00220-fbe8-4e9e-b339-f51fa0df6e4a
# ╟─329f4d9b-b7aa-48c8-b44c-8344fbb11e24
# ╟─68f9692f-3b69-4abb-8192-d88b2b785252
# ╟─ff87571a-a8ec-4f8f-9c65-a5c394d1764c
# ╟─e46bf360-9ceb-408c-99f0-69ebf39aeae6
# ╟─c4cd2706-c20b-494c-a845-348c8e5571fa
# ╟─60283fe9-c916-4d76-b060-f9735a20d614
# ╟─efe67115-1dbb-4c86-947d-581faf8391cb
# ╟─0e248825-ef00-4f95-bf56-993beebee4a7
# ╟─116533b8-76dd-4afa-9648-678cb8202818
# ╟─096d2673-1f8a-44d2-ad72-40683d5fba71
# ╟─7bf2fae3-a683-40c2-a194-522b4f8b6f05
# ╟─d8a2d349-beff-4756-b557-ba4d9d950662
# ╟─b87f1d63-36a4-4e39-b657-7a3e68da166f
