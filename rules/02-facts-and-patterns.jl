### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Facts, patterns and first rules"
#> description = "Lesson 2 of Rules with Retiform: a shop that orders what is running low, with rules that add, change and remove facts"

using Markdown
using InteractiveUtils

# ╔═╡ 2a71d61e-2727-4b5c-b5e2-833b533ae113
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "02-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ 584eaaf6-66a9-4f00-8e2d-ef2c411063f9
md"""
# Facts, patterns and first rules

*Rules with Retiform, lesson 2 of 10. About an hour.*

A small shop sells fruit. When something is running low, it should be ordered. When goods arrive or are sold, the stock changes. **How do you write that as rules, and how do you make sure that they stop?**

In lesson 1, rules only added facts. In a shop, facts also change, and some of them are no longer true.

By the end you will be able to:

- write patterns that match just the facts that you want;
- join two facts through a variable that they share;
- add, change and remove facts;
- read a trace, and find out why a rule runs for ever.

**Before you start:** do lesson 1, or know what a fact, a rule and an engine are.
"""

# ╔═╡ afad7da3-ff8a-4c20-bbe6-84d40e23d949
TableOfContents(title = "Lesson 2")

# ╔═╡ c748127b-cb04-4b6d-bf5b-777166cbf966
md"""
## 1. Facts

This is the shop. `stock(apples, 3)` means that there are 3 apples, and `supplier(apples, olga)` that they come from Olga:
"""

# ╔═╡ a5b81a1d-8be8-452a-9896-0126df4acde4
shop = let
	rules = Ruleset()
	@facts (this_morning, rules) begin
		stock(apples, 3)
		stock(pears, 12)
		stock(plums, 0)
		stock(figs, 5)
		supplier(apples, olga)
		supplier(pears, otto)
		supplier(plums, olga)
		supplier(figs, otto)
	end
	rules
end;

# ╔═╡ 7acde232-ca6c-46d9-89d6-1ee0ec4c4f68
md"""
The word in front, `stock`, is the **predicate**. What is in the parentheses are its **arguments**: names, numbers or text in quotes.

It looks like a call of a function, but nothing is called, and nobody has to define `stock`. **You** decide what a fact means, and you have to keep to it. If the item comes first in one fact about `stock`, it has to come first in all of them.

## 2. Patterns

A pattern looks like a fact with holes in it. Here are six patterns, and the facts of the shop that each of them matches:
"""

# ╔═╡ d57f5f6b-37d9-46af-b838-467680d1962d
md"""
- A plain name or a number is a **constant**. It matches only itself.
- `_item` is a **variable**. It matches anything, and you can use its value later.
- `_` alone matches anything too, and forgets it.
- `_count < 5` is a variable with a **constraint**. It matches only if that is true.
- The last pattern matches nothing. The facts about `stock` have two arguments, and it has one.

Now try some. This rule does nothing with what it finds, and the line below shows the facts that it has matched. Change the pattern, and run the cell:
"""

# ╔═╡ 1819d45b-a1ff-4be8-8d76-83fd982d9c6c
my_try = let
	rules = Ruleset()
	@rule (try_it, rules) begin
		supplier(_item, olga)
	=>
		nothing
	end
	rules
end;

# ╔═╡ 182c90ff-f002-48eb-9a58-a1985e73e78c
md"""
### Exercise 1: who matches?

Which items does this pattern match? Decide first, and then try it above.

```julia
stock(_item, 3 <= _count < 12)
```

Write a list, such as `[:pears, :plums]`.
"""

# ╔═╡ 9646e460-ada7-49c1-8d50-dd28c747d99f
my_matches = missing

# ╔═╡ fa1304e5-99c0-41c8-be90-2433f7340846
check_matches(my_matches)

# ╔═╡ 01c95e3c-2cc8-40a8-b3b8-10f693a48afe
solution(md"""
```julia
my_matches = [:apples, :figs]
```

3 is included because of the `<=`, and 12 isn't because of the `<`.
""")

# ╔═╡ 5fff02f9-a00a-40c0-b3b7-226163bfc154
md"""
## 3. Rules that add facts

### Exercise 2: order what is running low

Write a rule: *if there are fewer than 5 of an item, order 10 of it.* An order is a fact such as `order(apples, 10)`. The form of a rule is the same as in lesson 1:

```julia
@rule (name_of_the_rule, rules) begin
	pattern
=>
	@posit fact
end
```

The facts of the shop aren't in this cell. The engine gets them together with your rule.
"""

# ╔═╡ abb9c82e-dfc4-4644-b995-d5da3ba09e46
my_reorder = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ 1fe581c1-9208-400b-903a-eb9bfab1606b
check_reorder(my_reorder)

# ╔═╡ e1ebf8e4-5593-4473-971c-3e2f6707d64a
solution(md"""
```julia
	@rule (reorder, rules) begin
		stock(_item, _count < 5)
	=>
		@posit order(_item, 10)
	end
```

The rule runs once for each fact that matches: once for apples, and once for plums.
""")

# ╔═╡ 7c96e3f9-c684-4a4a-9aec-cf19d745cdec
md"""
With the facts of the shop, this is what your rule does:
"""

# ╔═╡ fd426179-5a70-47dc-9454-1e4beb9bc8b2
md"""
### Two facts that belong together

Somebody has to call the supplier. The order says what, and how many. But who it comes from is in **another** fact. So the rule needs two patterns:

| Fact | Pattern |
|:--|:--|
| `order(apples, 10)` | `order(_item, _amount)` |
| `supplier(apples, olga)` | `supplier(_item, _name)` |

`_item` is in both. So the engine takes only pairs of facts about the same item. That is a **join**. If you know databases, it is the same thing there.

### Exercise 3: call the supplier

Write a rule that adds a fact for each order, such as `call(olga, apples, 10)`: call Olga and ask for 10 apples.
"""

# ╔═╡ fb9237d6-c3f6-48fe-a173-99674f4cbf5d
my_call = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ ac32ed6e-aefc-443a-893a-4c0b307297d1
check_call(my_call)

# ╔═╡ b666a49e-e5a0-4531-a69c-c619f1e2309e
solution(md"""
```julia
	@rule (call_supplier, rules) begin
		order(_item, _amount)
		supplier(_item, _name)
	=>
		@posit call(_name, _item, _amount)
	end
```

It doesn't matter which pattern comes first.
""")

# ╔═╡ 6caee9aa-ba72-4fc7-a5e9-9d15a60da336
md"""
Nobody has told your two rules about each other. Here they are together, in the shop:
"""

# ╔═╡ f0d0c7f9-b41c-41a3-87ab-d1bc97a5ed34
md"""
### The siblings of lesson 1

Lesson 1 asked for a rule about siblings. Two people with the same parent are easy to find, but then everybody is also their own sibling, as both patterns can match the **same** fact. A constraint keeps that out. It can use variables from the patterns above it:

```julia
@rule (siblings, rules) begin
	parent(_one, _parent)
	parent(_other != _one, _parent)
=>
	@posit sibling(_one, _other)
end
```

Suppose that Clara has two children, Emma and Otto:
"""

# ╔═╡ 63a42126-255c-4327-ab41-98f9c557ab0b
md"""
Each pair comes twice, once from each side. For siblings, that is what we want.

## 4. Rules that change facts

The goods arrive. Now two things are no longer true: the order is done, and there are more apples than before.

A fact can't be changed. You **remove** it, and add another one. To remove a fact, the rule needs a name for it, which you give it with `=`:

```julia
@rule (receive, rules) begin
	_order = order(_item, _amount)
	_stock = stock(_item, _count)
=>
	retract(_order)
	@replace(_stock, stock(_item, $(_count + _amount)))
end
```

| In the action | What it does |
|:--|:--|
| `@posit fact` | adds a fact |
| `retract(_order)` | removes the fact that `_order` stands for |
| `@replace(_stock, fact)` | removes one fact and adds another: both at once |
| `$(…)` | works out some Julia, and puts the result into the fact |

`_order` is the whole fact, and `_amount` is only the number in it.

### Read a trace

The engine can write down everything it does, which is called a **trace**. You switch it on with `active_inference().trace = true`. This is the one for `reorder` and `receive`, with 3 apples and nothing else. (We have left out the values of the variables, as they make the lines long.)
"""

# ╔═╡ fdf55cda-690b-4287-96bd-c69df61b9a5f
md"""
| Sign | Meaning |
|:--|:--|
| `>>>` | a fact is added. It gets a number, such as `f-1` |
| `<<<` | a fact is removed |
| `==>` | a rule has found facts that match, and is **ready** |
| `--- 1: … ---` | a rule runs |
| `<==` | it isn't ready any more, as it has run, or as one of its facts is gone |

Follow the apples. `reorder` is ready because of `f-1`, and runs. That adds `f-2`, and **now** `receive` has both of its facts. It removes them, and adds `f-3`. 13 apples are enough, so nobody is ready, and the engine stops.

Why didn't `reorder` run again and again, while there were still 3 apples? **A rule runs only once for the same facts.** To run again, it needs a new one.

### Exercise 4: be the engine

Plums are harder to get. The shop has none, and this time `reorder` orders only **3** at once. The rules are still `reorder`, for fewer than 5, and `receive`.

Which rules run, and in which order? Write all of them into the list.
"""

# ╔═╡ ac874c1e-c644-4e25-895a-a153e25ac4cb
my_trace = [:reorder]

# ╔═╡ ad7260b5-b005-445e-9344-f765b85cb502
check_trace(my_trace)

# ╔═╡ df981496-00aa-43fd-a080-d13d69be55ce
solution(md"""
```julia
my_trace = [:reorder, :receive, :reorder, :receive]
```

0 plums, then 3, then 6.
""")

# ╔═╡ 80dde888-10ba-45c5-b682-b08c2011d2de
md"""
The second time, `reorder` runs because of a **new** fact, `stock(plums, 3)`. So the rules go on until there are enough, and nobody has written a loop.

## 5. A rule that never stops

The last rule is about sales. `sold(apples, 2)` means that somebody has bought 2 apples:
"""

# ╔═╡ 14acbc4c-7988-475e-8bfe-3e07412927ff
my_sell = let
	rules = Ruleset()
	@rule (sell, rules) begin
		sold(_item, _amount)
		_stock = stock(_item, _count)
	=>
		@replace(_stock, stock(_item, $(_count - _amount)))
	end
	rules
end;

# ╔═╡ 73e119ce-2187-4f95-bbff-2ff260b7fcae
md"""
**Predict first:** there are 8 apples, and somebody buys 2. What will the stock be?

This is what your rule does, for six steps at most:
"""

# ╔═╡ 41abd7c5-62e0-492c-a058-2faa78f0e6a5
md"""
In the original rule, the shop soon has fewer than no apples, and it would go on for ever. Nothing is wrong with a single step. But look at what is there **after** it: the sale is still there, and the stock is a new fact. So the rule has a new pair of facts, and it runs again.

To find out what such a rule is doing, let the engine take only some steps, and look at those. That is what we did here:

```julia
start_inference(; iterations = 6)
```

### Exercise 5: make it stop

Change `my_sell` above, so that each sale counts once.
"""

# ╔═╡ e4e3de6f-770e-49f1-aa0a-f486d4c104be
check_sell(my_sell)

# ╔═╡ 564cda87-3720-4e9d-8479-bc39d83b6f8d
solution(md"""
```julia
	@rule (sell, rules) begin
		_sale = sold(_item, _amount)
		_stock = stock(_item, _count)
	=>
		retract(_sale)
		@replace(_stock, stock(_item, $(_count - _amount)))
	end
```

Ask of every rule that changes something: **does it still match when it has run?** If it does, it has to remove what it has dealt with, or make its own pattern false. `receive` removes the order. `reorder` and `receive` together bring the stock to 5 or more.
""")

# ╔═╡ 09a5c17d-322f-4366-b3c5-08b7c9efce7a
md"""
## 6. A day in the shop

Here are all of the rules together: `sell`, `reorder` and `receive`. In the morning, there are 6 apples and 12 pears. Then somebody buys 2 apples, and somebody else 3 pears:
"""

# ╔═╡ b60fd0a3-e771-47d2-a1fd-8c969b0f94d1
md"""
The sale of the apples wakes up `reorder`, and the order wakes up `receive`. The pears need none of that. No rule says "and then". Each of them only knows its own facts.

One wish is still open. What if nobody supplies an item? You can match a supplier that is there, but what would a pattern look like for one that **isn't** there? That needs something new, and lesson 4 has it.

## 7. Three common mistakes

**Adding the new value, and leaving the old one.** This `receive` has `@posit` instead of `@replace`. In the end, there are two facts about apples, and both can't be true:
"""

# ╔═╡ 44b45cc8-bea1-481e-ac3d-c67fcdb84472
md"""
The engine doesn't know that an item can only have one stock. Only you know that.

**Two facts that are equal.** One customer buys 2 apples, and then another one buys 2 as well. There were 8:
"""

# ╔═╡ d9bdfcde-8edb-47a6-9d8a-c629fe41a829
md"""
It should be 4. But a fact is either known or not, and it can't be known twice. The second `sold(apples, 2)` added nothing. If each one counts, give them something that is different, such as a number: `sold(1, apples, 2)` and `sold(2, apples, 2)`.

**A pattern that matches nothing.** Somebody writes `stok(_item, _count)`, or `stock(item, _count)` without the `_`, or `stock(_item)` without the count. There is no error, as the engine can't know which facts you will add one day. So if a rule never runs, write its pattern into the cell of part 2, and see what it matches.

## Summary

- A fact has a predicate and arguments. You decide what they mean.
- In a pattern, a plain name is a constant, `_x` is a variable, and `_` matches anything. `_x < 5` is a constraint.
- A variable in two patterns joins them: both facts must have the same value there.
- `@posit` adds a fact, `retract` removes one, and `@replace` does both. To remove a fact, give it a name: `_order = order(…)`.
- A rule runs once for the same facts. It runs again if one of them is new.
- If a rule still matches when it has run, it may never stop.
- A trace shows what happened, and because of which facts.

## If you want more

1. Change the rule about siblings so that each pair comes only once. (In Julia, `:emma < :otto` is true: names are compared as in a dictionary.)
2. What would happen if `reorder` ordered 0 instead of 10? Think about which facts are new, and then try it.
3. The shop orders `bananas`, which it has never had, so there is no fact about their stock. What does `receive` do when they arrive? How would you repair that?
4. Arguments can also have names, as in `stock(item=apples, count=3)`. The tutorial of Retiform shows how, under "Named fields".

**Next:** how does the engine find the facts that match, and how does it remember what has already run? In lesson 3, you look inside a small engine, and write a part of it yourself.
"""

# ╔═╡ 827973f2-21d6-44bd-9fe2-026bc51e67cd
# The lesson's own copies of the rules
reorder = let
	rules = Ruleset()
	@rule (reorder, rules) begin
		stock(_item, _count < 5)
	=>
		@posit order(_item, 10)
	end
	rules
end;

# ╔═╡ bf2ef407-7ea4-47e7-9de5-bb0de7aa2024
# The rule of exercise 3
call_supplier = let
	rules = Ruleset()
	@rule (call_supplier, rules) begin
		order(_item, _amount)
		supplier(_item, _name)
	=>
		@posit call(_name, _item, _amount)
	end
	rules
end;

# ╔═╡ 7831a9c0-b48c-4b1b-abb8-a02787f5b29f
# For exercise 4, an order of 3
reorder_three = let
	rules = Ruleset()
	@rule (reorder, rules) begin
		stock(_item, _count < 5)
	=>
		@posit order(_item, 3)
	end
	rules
end;

# ╔═╡ 6e006050-3b66-48f1-96a8-b4b6fe78ce3f
# Goods arrive
receive = let
	rules = Ruleset()
	@rule (receive, rules) begin
		_order = order(_item, _amount)
		_stock = stock(_item, _count)
	=>
		retract(_order)
		@replace(_stock, stock(_item, $(_count + _amount)))
	end
	rules
end;

# ╔═╡ 44922934-ab1f-4bd3-b4ca-930d5c6e4bf9
# The first common mistake
receive_with_posit = let
	rules = Ruleset()
	@rule (receive, rules) begin
		_order = order(_item, _amount)
		_stock = stock(_item, _count)
	=>
		retract(_order)
		@posit stock(_item, $(_count + _amount))
	end
	rules
end;

# ╔═╡ 31808209-623a-4e72-9019-f4ce12bd1530
# The rule of exercise 5, repaired
sell = let
	rules = Ruleset()
	@rule (sell, rules) begin
		_sale = sold(_item, _amount)
		_stock = stock(_item, _count)
	=>
		retract(_sale)
		@replace(_stock, stock(_item, $(_count - _amount)))
	end
	rules
end;

# ╔═╡ 9b03f114-5ad9-4da2-84e5-57a9faada787
# Two children of Clara
siblings = let
	rules = Ruleset()
	@facts (facts, rules) begin
		parent(emma, clara)
		parent(otto, clara)
	end
	@rule (siblings, rules) begin
		parent(_one, _parent)
		parent(_other != _one, _parent)
	=>
		@posit sibling(_one, _other)
	end
	rules
end;

# ╔═╡ a299062f-b0a3-4e91-af5e-e200e8756036
# Shops with other facts
three_apples = let
	rules = Ruleset()
	@facts (facts, rules) begin
		stock(apples, 3)
	end
	rules
end;

# ╔═╡ 923cc05f-1619-439e-8788-93384eb46eb4
trace_text(run_rules(three_apples, reorder, receive).trace)

# ╔═╡ 0f6b2bb1-ac60-4baf-ae01-ea0283359bdf
# An order that is on its way
one_order = let
	rules = Ruleset()
	@facts (facts, rules) begin
		order(apples, 10)
	end
	rules
end;

# ╔═╡ b0cb5d24-b169-4a2a-93ec-1a35c0a82761
# For exercise 4
no_plums = let
	rules = Ruleset()
	@facts (facts, rules) begin
		stock(plums, 0)
	end
	rules
end;

# ╔═╡ 682dd3f4-5572-4f68-8647-26dfed0c3b48
# For part 5
eight_apples = let
	rules = Ruleset()
	@facts (facts, rules) begin
		stock(apples, 8)
		sold(apples, 2)
	end
	rules
end;

# ╔═╡ 94d4e8b3-fbf3-4357-9a42-fb406e9d2d53
# Two customers buy the same
equal_sales = let
	rules = Ruleset()
	@facts (facts, rules) begin
		stock(apples, 8)
		sold(apples, 2)
		sold(apples, 2)
	end
	rules
end;

# ╔═╡ 02f3c3f6-e5c6-40bc-a715-13c804a89365
# For part 6
a_day = let
	rules = Ruleset()
	@facts (facts, rules) begin
		stock(apples, 6)
		stock(pears, 12)
		sold(apples, 2)
		sold(pears, 3)
	end
	rules
end;

# ╔═╡ 3fdff52b-7731-428a-9257-387f0586f45f
# The patterns of part 2, each as a ruleset of its own
patterns = ["stock(apples, _count)" => let
		rules = Ruleset()
		@rule (pattern, rules) begin
			stock(apples, _count)
		=>
			nothing
		end
		rules
	end,
	"stock(_item, 12)" => let
		rules = Ruleset()
		@rule (pattern, rules) begin
			stock(_item, 12)
		=>
			nothing
		end
		rules
	end,
	"supplier(_item, olga)" => let
		rules = Ruleset()
		@rule (pattern, rules) begin
			supplier(_item, olga)
		=>
			nothing
		end
		rules
	end,
	"supplier(_, _)" => let
		rules = Ruleset()
		@rule (pattern, rules) begin
			supplier(_, _)
		=>
			nothing
		end
		rules
	end,
	"stock(_item, _count < 5)" => let
		rules = Ruleset()
		@rule (pattern, rules) begin
			stock(_item, _count < 5)
		=>
			nothing
		end
		rules
	end,
	"stock(_item)" => let
		rules = Ruleset()
		@rule (pattern, rules) begin
			stock(_item)
		=>
			nothing
		end
		rules
	end];

# ╔═╡ b140d3d2-6d54-453b-8b78-47bcf5c3f847
"The facts of the shop that the patterns of some rules match, or nothing if the rules fail."
function matched(rules)
	rules isa Ruleset || return nothing
	try
		found = unique(f for step in run_rules(shop, rules; limit = 200).steps for f in step.because)
		facts = string.(shop.facts)
		return sort(found; by = f -> something(findfirst(==(f), facts), 99))
	catch
		return nothing
	end
end

# ╔═╡ 8ad187d1-8f4b-4a79-8cf5-6f96015cbb0c
"A table of some patterns, and of the facts that each one matches."
function show_patterns()
	code(f) = "`$(replace(f, ' ' => '\u00a0'))`"
	rows = ["| $(code(p)) | $(isempty(matched(r)) ? "nothing" : join(code.(matched(r)), " ")) |\n" for (p, r) in patterns]
	Markdown.parse("| Pattern | Facts that match |\n|:--|:--|\n" * join(rows))
end

# ╔═╡ 3cc28167-2528-417a-9119-5420664d93ca
show_patterns()

# ╔═╡ d904e723-0076-426e-965e-f690a7a05aa2
"The facts of the shop that the learner's pattern matches."
function show_matches(rules)
	found = matched(rules)
	isnothing(found) && return Markdown.parse("The rule stopped with an error. Look at the pattern again.")
	isempty(found) && return Markdown.parse("It matches **nothing**.")
	Markdown.parse("It matches **$(length(found))** of the $(length(shop.facts)) facts: " * join(("`$(replace(f, ' ' => '\u00a0'))`" for f in found), ", "))
end

# ╔═╡ 2df63243-b931-4ec2-9dc3-62cf68ac77c5
show_matches(my_try)

# ╔═╡ bb6028eb-e1de-4f80-be19-c9f0e2218268
"What the engine does with some rules, step by step."
function show_steps(rulesets...)
	all(r -> r isa Ruleset, rulesets) || return Markdown.parse("There are no rules to run yet.")
	result = try
		run_rules(rulesets...; limit = 200)
	catch
		return Markdown.parse("The rules stopped with an error. The box above says more.")
	end
	isempty(result.steps) && return Markdown.parse("No rule has run yet.")
	# Rules that don't stop: the first steps are enough
	steps_table(result.finished ? result.steps : result.steps[1:6])
end

# ╔═╡ ac9774b5-5fed-49aa-820e-4d6d701c8895
show_steps(shop, my_reorder)

# ╔═╡ 04a2b05f-d2b6-47f2-a066-dc5690895089
show_steps(shop, my_reorder, my_call)

# ╔═╡ 77afea99-8a79-47c4-a484-5842a7b5f81e
solution(show_steps(shop, reorder, call_supplier); summary = "Show what the two rules should do")

# ╔═╡ 9a74b6d6-f550-4e71-bb25-4ad2f44ba410
show_steps(siblings)

# ╔═╡ 0ea158c1-cb94-4610-93bf-f8db599d67fc
solution(show_steps(no_plums, reorder_three, receive); summary = "Show what the engine did")

# ╔═╡ 5534811e-2d53-4a58-88cb-1853faa18e92
show_steps(a_day, sell, reorder, receive)

# ╔═╡ 1bc4105a-39ca-4315-ba46-e2eced276fd8
"The first six steps of the rule about sales."
function show_sales(rules)
	rules isa Ruleset || return Markdown.parse("There are no rules to run yet.")
	try
		steps = run_rules(eight_apples, rules; limit = 6).steps
		isempty(steps) ? Markdown.parse("The rule doesn't run.") : steps_table(steps)
	catch
		Markdown.parse("The rule stopped with an error. The box below says more.")
	end
end

# ╔═╡ 6f17d27f-3244-4fe6-a3b7-4c7df06e8af2
show_sales(my_sell)

# ╔═╡ 910a143b-795b-433a-baee-39b1a1ec5bd8
"All facts about the stock at the end."
show_stock(rulesets...) = Markdown.parse("In the end: " * join(("`$f`" for f in sort(string.(run_rules(rulesets...).facts)) if startswith(f, "stock")), " and "))

# ╔═╡ 82b07b86-c358-4d5a-a0b7-a41ab81e0c22
show_stock(three_apples, one_order, receive_with_posit)

# ╔═╡ d924e895-7523-4888-9cda-cbc07e31b016
show_stock(equal_sales, sell)

# ╔═╡ Cell order:
# ╟─584eaaf6-66a9-4f00-8e2d-ef2c411063f9
# ╟─afad7da3-ff8a-4c20-bbe6-84d40e23d949
# ╟─c748127b-cb04-4b6d-bf5b-777166cbf966
# ╠═a5b81a1d-8be8-452a-9896-0126df4acde4
# ╟─7acde232-ca6c-46d9-89d6-1ee0ec4c4f68
# ╟─3cc28167-2528-417a-9119-5420664d93ca
# ╟─d57f5f6b-37d9-46af-b838-467680d1962d
# ╠═1819d45b-a1ff-4be8-8d76-83fd982d9c6c
# ╟─2df63243-b931-4ec2-9dc3-62cf68ac77c5
# ╟─182c90ff-f002-48eb-9a58-a1985e73e78c
# ╠═9646e460-ada7-49c1-8d50-dd28c747d99f
# ╟─fa1304e5-99c0-41c8-be90-2433f7340846
# ╟─01c95e3c-2cc8-40a8-b3b8-10f693a48afe
# ╟─5fff02f9-a00a-40c0-b3b7-226163bfc154
# ╠═abb9c82e-dfc4-4644-b995-d5da3ba09e46
# ╟─1fe581c1-9208-400b-903a-eb9bfab1606b
# ╟─e1ebf8e4-5593-4473-971c-3e2f6707d64a
# ╟─7c96e3f9-c684-4a4a-9aec-cf19d745cdec
# ╟─ac9774b5-5fed-49aa-820e-4d6d701c8895
# ╟─fd426179-5a70-47dc-9454-1e4beb9bc8b2
# ╠═fb9237d6-c3f6-48fe-a173-99674f4cbf5d
# ╟─ac32ed6e-aefc-443a-893a-4c0b307297d1
# ╟─b666a49e-e5a0-4531-a69c-c619f1e2309e
# ╟─6caee9aa-ba72-4fc7-a5e9-9d15a60da336
# ╟─04a2b05f-d2b6-47f2-a066-dc5690895089
# ╟─77afea99-8a79-47c4-a484-5842a7b5f81e
# ╟─f0d0c7f9-b41c-41a3-87ab-d1bc97a5ed34
# ╟─9a74b6d6-f550-4e71-bb25-4ad2f44ba410
# ╟─63a42126-255c-4327-ab41-98f9c557ab0b
# ╟─923cc05f-1619-439e-8788-93384eb46eb4
# ╟─fdf55cda-690b-4287-96bd-c69df61b9a5f
# ╠═ac874c1e-c644-4e25-895a-a153e25ac4cb
# ╟─ad7260b5-b005-445e-9344-f765b85cb502
# ╟─df981496-00aa-43fd-a080-d13d69be55ce
# ╟─0ea158c1-cb94-4610-93bf-f8db599d67fc
# ╟─80dde888-10ba-45c5-b682-b08c2011d2de
# ╠═14acbc4c-7988-475e-8bfe-3e07412927ff
# ╟─73e119ce-2187-4f95-bbff-2ff260b7fcae
# ╟─6f17d27f-3244-4fe6-a3b7-4c7df06e8af2
# ╟─41abd7c5-62e0-492c-a058-2faa78f0e6a5
# ╟─e4e3de6f-770e-49f1-aa0a-f486d4c104be
# ╟─564cda87-3720-4e9d-8479-bc39d83b6f8d
# ╟─09a5c17d-322f-4366-b3c5-08b7c9efce7a
# ╟─5534811e-2d53-4a58-88cb-1853faa18e92
# ╟─b60fd0a3-e771-47d2-a1fd-8c969b0f94d1
# ╟─82b07b86-c358-4d5a-a0b7-a41ab81e0c22
# ╟─44b45cc8-bea1-481e-ac3d-c67fcdb84472
# ╟─d924e895-7523-4888-9cda-cbc07e31b016
# ╟─d9bdfcde-8edb-47a6-9d8a-c629fe41a829
# ╟─2a71d61e-2727-4b5c-b5e2-833b533ae113
# ╟─827973f2-21d6-44bd-9fe2-026bc51e67cd
# ╟─bf2ef407-7ea4-47e7-9de5-bb0de7aa2024
# ╟─7831a9c0-b48c-4b1b-abb8-a02787f5b29f
# ╟─6e006050-3b66-48f1-96a8-b4b6fe78ce3f
# ╟─44922934-ab1f-4bd3-b4ca-930d5c6e4bf9
# ╟─31808209-623a-4e72-9019-f4ce12bd1530
# ╟─9b03f114-5ad9-4da2-84e5-57a9faada787
# ╟─a299062f-b0a3-4e91-af5e-e200e8756036
# ╟─0f6b2bb1-ac60-4baf-ae01-ea0283359bdf
# ╟─b0cb5d24-b169-4a2a-93ec-1a35c0a82761
# ╟─682dd3f4-5572-4f68-8647-26dfed0c3b48
# ╟─94d4e8b3-fbf3-4357-9a42-fb406e9d2d53
# ╟─02f3c3f6-e5c6-40bc-a715-13c804a89365
# ╟─3fdff52b-7731-428a-9257-387f0586f45f
# ╟─b140d3d2-6d54-453b-8b78-47bcf5c3f847
# ╟─8ad187d1-8f4b-4a79-8cf5-6f96015cbb0c
# ╟─d904e723-0076-426e-965e-f690a7a05aa2
# ╟─bb6028eb-e1de-4f80-be19-c9f0e2218268
# ╟─1bc4105a-39ca-4315-ba46-e2eced276fd8
# ╟─910a143b-795b-433a-baee-39b1a1ec5bd8
