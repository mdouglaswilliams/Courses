### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Classes of facts"
#> description = "Lesson 7 of Rules with Retiform: one rule for many kinds of facts, with classes and named fields"

using Markdown
using InteractiveUtils

# ╔═╡ c991ed80-0508-4c5d-aab1-96c4ef519ef6
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "07-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ ce4ce5be-8c23-407c-be82-add78634e973
md"""
# Classes of facts

*Rules with Retiform, lesson 7 of 10. About an hour.*

A mother is a parent, and so is a father. A book is something that a shop sells, and so is a game. You know that, but the engine doesn't. So you write the same rule for mothers and for fathers, for books and for games. **How can one rule speak about many kinds of things?**

By the end you will be able to:

- say that one kind of fact is also another, with `@class`;
- write facts whose values have names, and rules that only look at those they need;
- know what classes don't do, even if they do it in other languages.

**Before you start:** do lessons 1, 2 and 6. You need patterns, constraints, and what a priority does.
"""

# ╔═╡ 82df3ad1-8959-4161-9a54-6b6adeeb5255
TableOfContents(title = "Lesson 7")

# ╔═╡ 75c48f36-d000-4d08-bce8-d1bc68b4a51e
md"""
## 1. The same rule, again and again

This is the family of lesson 1. But now the facts say more: who is the mother, and who is the father.

```julia
@facts (people, rules) begin
	mother(emma, clara)
	father(emma, david)
	mother(clara, ann)
	father(clara, carl)
	father(david, ben)
	mother(ann, fay)
	father(ben, gus)
end
```

We want all ancestors of Emma again. The two rules of lesson 1 used `parent`, and there is no such fact any more. So we need two rules for mothers:

```julia
@rule (mothers_are_ancestors, rules) begin
	mother(_person, _mother)
=>
	@posit ancestor(_person, _mother)
end

@rule (ancestors_of_mothers, rules) begin
	mother(_person, _mother)
	ancestor(_mother, _ancestor)
=>
	@posit ancestor(_person, _ancestor)
end
```

And then the same two rules for fathers. And if there is a third kind of parent one day, two more. Every one of them says the same thing, and if it is wrong, you have to repair it everywhere.

## 2. A mother is a parent

Instead, tell the engine what you know:

```julia
@class rules parent (ancestor)
@class rules mother (parent)
@class rules father (parent)
```

Read the first line as *a parent is an ancestor*, and the second as *a mother is a parent*. The general kind is in parentheses. It's called the **superclass**. In a picture, the general kinds are at the top:
"""

# ╔═╡ 37b75417-1ede-4cc6-9bdb-328377924cf5
show_classes()

# ╔═╡ 374dc3d5-5018-46ab-8249-88db0bf94fce
md"""
From then on, a fact matches the patterns of its own kind, **and** of all kinds above it.

### Exercise 1: what does it match?

The fact is `mother(emma, clara)`. Which of these patterns match it: `mother(_x, _y)`, `father(_x, _y)`, `parent(_x, _y)`, `ancestor(_x, _y)`? Write their names. One is there already.
"""

# ╔═╡ 97207951-655c-4dbf-92c8-449506d64f5f
my_matches = [:mother]

# ╔═╡ 2eaf7efa-edc2-4e06-bce0-d5965ecb098d
check_matches(my_matches)

# ╔═╡ 442a62e0-5426-4dd4-938f-1ac0b28360d0
solution(md"""
```julia
my_matches = [:mother, :parent, :ancestor]
```

From `mother`, go up in the picture: first to `parent`, and then to `ancestor`. `father` isn't on the way.
""")

# ╔═╡ b051df1f-6f90-45f7-8aab-c6c6ad21be41
md"""
It only works upwards. Each mother is a parent, but not each parent is a mother. So a fact `parent(emma, clara)` wouldn't match the pattern `mother(_x, _y)`.

## 3. One rule is enough

### Exercise 2: the ancestors, with classes

Write the three classes, and **one** rule that finds all ancestors. Think about what the engine knows already, before any rule has run.
"""

# ╔═╡ 6cf94c8f-ccf4-4a1c-b3bb-39b097d1bd23
my_ancestors = let
	rules = Ruleset()
	# Your turn: three classes, and one rule
	rules
end;

# ╔═╡ 02075b22-c3cd-48b3-aac5-40b113feb9e5
check_ancestors(my_ancestors)

# ╔═╡ 794c2a88-b689-46ba-8cfc-b81f0066c2a9
solution(md"""
```julia
@class rules parent (ancestor)
@class rules mother (parent)
@class rules father (parent)
@rule (find_ancestor, rules) begin
	parent(_person, _parent)
	ancestor(_parent, _ancestor)
=>
	@posit ancestor(_person, _ancestor)
end
```

The first rule of lesson 1 said that parents are ancestors. That is a class now, so no rule has to say it. What is left is the step from one generation to the next.
""")

# ╔═╡ 04289f0b-b9e6-42af-9f43-7595363129a3
md"""
Here is what the lesson's own rule does. Look at the facts that it uses:
"""

# ╔═╡ c6e0d9a8-b04f-41c2-88aa-87a66b586739
md"""
The patterns say `parent` and `ancestor`, and the engine puts in mothers and fathers. The facts themselves don't change: `mother(emma, clara)` stays what it is, and there is no second fact `parent(emma, clara)`.

Classes work in every kind of pattern, also in `no`. So this rule finds the oldest people that we know, whoever their children are:

```julia
@rule (oldest, rules) begin
	parent(_, _person)
	no(parent(_person, _))
=>
	@posit oldest(_person)
end
```
"""

# ╔═╡ a2f3f64a-75cb-45d3-8356-d2d4a3f24ae7
md"""
## 4. A new kind, and no new rule

Emma adopts Zoe. For that, somebody adds the fact `adopter(zoe, emma)`. At the moment, no rule knows what an adopter is.

### Exercise 3: adopters

An adopter counts as a parent. Make that true, **without a new rule**. Write it in a ruleset of its own. You can activate several of them together, and then the engine knows what all of them say.
"""

# ╔═╡ 0b6adcb1-ef40-4d57-9a1b-b6a56fff8fc0
my_adoption = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ e8b259ca-9188-4dc5-8b84-2bab3da72fc0
check_adoption(my_adoption)

# ╔═╡ f78011e0-9bc1-48a9-9513-d712e8fb7336
solution(md"""
```julia
@class rules adopter (parent)
```

It has to be `parent`, and not `ancestor`. Our rule goes from a person to the **parent**, and from there to the parent's ancestors.
""")

# ╔═╡ 087e91c0-83a3-4778-bfcf-c7d5d2b8cd51
md"""
With your ruleset, these are Zoe's ancestors:
"""

# ╔═╡ 0e7df5ea-2186-46ce-8eb3-9e9f028a2e01
show_zoe(my_adoption)

# ╔═╡ c4afebf6-f13a-4490-aad0-18eda79ce31a
md"""
That is the best thing about classes. Somebody wrote the rule long before there were adopters, and it works for them, too.

## 5. Values with names

Now to a shop. It sells books and games, and both are items:

```julia
@class rules book (item)
@class rules game (item)
@class rules ebook (book)
```

But for a book, we want to know how many pages it has, and for a game, how many people can play. So the facts have different values. With values in a fixed order, as until now, no single pattern would fit all of them.

The way out is to give the values **names**. Such a value is called a **field**:

```julia
@facts (shop, rules) begin
	book(title=atlas, price=60, pages=300)
	book(title=poems, price=12, pages=90)
	game(title=chess, price=80, players=2)
	ebook(title=manual, price=25, megabytes=4)
end
```

A pattern names only the fields that it needs. `item(title=_title, price=_price)` matches all four facts: each of them is an item, and has a title and a price. It doesn't care about pages and players, or about the order of the fields.

### Exercise 4: valuable items

Write one rule: for each item that costs **more than 50**, it adds the fact `insure(…)` with the title. The classes are in the ruleset `kinds` already, so you don't need to repeat them. A constraint goes where the value is, as in `age=_age >= 18`.
"""

# ╔═╡ 6dcd9a29-2b68-4082-b7b6-465b7450111d
my_insurance = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ 31d9f73e-b316-434b-bd5a-0c4a5a8cdaa2
check_insurance(my_insurance)

# ╔═╡ f45396ee-a011-4250-9e27-cfb081d1ec66
solution(md"""
```julia
@rule (insure, rules) begin
	item(title=_title, price=_price > 50)
=>
	@posit insure(_title)
end
```
""")

# ╔═╡ 70c68bb9-5e26-43f9-bba6-f7a204a115bf
md"""
With the four facts of the shop, your rule finds:
"""

# ╔═╡ 0e042b5d-b0a9-4ab3-a8ec-92732117a7aa
md"""
There is also a new way to change a fact. `@modify` replaces a fact by a copy with other values in some fields. This rule makes an item 5 cheaper, if there is a fact such as `sale(chess)`:

```julia
@rule (sale, rules) begin
	_sale = sale(_title)
	_item = item(title=_title, price=_price)
=>
	retract(_sale)
	@modify(_item, price=$(_price - 5))
end
```

**Predict first:** chess is a `game`, but the rule only speaks of an `item`. What will the new fact be?
"""

# ╔═╡ b3719ccd-bdae-4413-acdd-4b646e91752a
md"""
It is still a game, and still for 2 players. The rule doesn't know anything about players, and it doesn't have to.

Why does the rule retract `sale`? Without that, the cheaper game would match again, and get cheaper and cheaper.

## 6. Also, and not instead

If you know classes from Java, Python or C++, be careful now. There, a subclass can **override** what its superclass does. Let us try that. All items cost 3 to send, but an e-book costs nothing:

```julia
@rule (postage, rules) begin
	item(title=_title)
=>
	@posit postage(_title, 3)
end

@rule (no_postage, rules) begin
	ebook(title=_title)
=>
	@posit postage(_title, 0)
end
```

**Predict first:** what is the postage for the e-book `manual`?
"""

# ╔═╡ ac306744-0b7d-48b2-a344-24eaf8ee3535
md"""
The manual has **two**: 0 and 3. An e-book is an item, so the rule for items is ready as well. Nothing tells it to stay silent. A rule for a special kind runs **as well as** the general one, and not instead of it.

Would a priority help? No. You know from lesson 6 that it only says who goes first.

### Exercise 5: one postage for each

Repair it: e-books should have the postage 0 and nothing else, and all other items 3. There are at least two ways. You can change the rules, or the classes: a kind can have several superclasses, as in `@class rules book (item, heavy)`.
"""

# ╔═╡ 98760a46-42fa-4980-a66f-09ee888a1658
my_postage = let
	rules = Ruleset()
	@class rules book (item)
	@class rules game (item)
	@class rules ebook (book)
	@rule (postage, rules) begin
		item(title=_title)
	=>
		@posit postage(_title, 3)
	end
	@rule (no_postage, rules) begin
		ebook(title=_title)
	=>
		@posit postage(_title, 0)
	end
	rules
end;

# ╔═╡ a7debf49-0e4b-48fb-b3de-4b304b75a40d
check_postage(my_postage)

# ╔═╡ f3767476-02ee-44bc-8e97-77a92d2d59fb
solution(md"""
With the classes: only some items are parcels, and only parcels have a postage.

```julia
@class rules book (item, parcel)
@class rules game (item, parcel)
@class rules ebook (item)
@rule (postage, rules) begin
	parcel(title=_title)
=>
	@posit postage(_title, 3)
end
@rule (no_postage, rules) begin
	ebook(title=_title)
=>
	@posit postage(_title, 0)
end
```

Or with the rules: the first one says itself that it isn't about e-books.

```julia
@rule (postage, rules) begin
	item(title=_title)
	no(ebook(title=_title))
=>
	@posit postage(_title, 3)
end
```
""")

# ╔═╡ 05c882d6-6336-44bf-ae15-ee7056db53b9
md"""
With your rules, the shop has these:
"""

# ╔═╡ d07850bc-c254-441d-9350-5699f2b0904a
md"""
In the first solution, an e-book isn't a `book` any more. That may surprise you, but a class isn't about words. It says **which rules are about a fact**. A rule about books that looks at pages has nothing to say about an e-book here, as ours has no pages.

## 7. A class, or a field?

Instead of classes, we could have written `item(kind=book, title=atlas, …)`. When should you take which?

| | Good if | Be careful |
|:--|:--|:--|
| **A class** | many rules are about the general kind, and new kinds may come | you can't see in a fact which rules are about it |
| **A field** | a rule compares the kinds, or looks for one of them | "an e-book is also a book" has to be written into the rules |

The price of classes is in the last column. If you read `mother(emma, clara)` and look for the rules that use it, searching for `mother` isn't enough. You also have to know everything above it. So:

- Keep the classes together, in one place.
- Two or three levels are usually enough.
- If only one rule uses a class, you probably don't need it.

## 8. Three common mistakes

**The wrong way round.** Somebody writes `@class rules parent (mother)`, and wants to say that mothers are parents. But it says that every parent is a mother. This rule looks for parents, and there are seven mothers and fathers:

```julia
@rule (find_parents, rules) begin
	parent(_child, _person)
=>
	@posit found(_person)
end
```
"""

# ╔═╡ aee4879d-610c-4b07-a373-72200a633776
md"""
Nothing, and no error. Read the line aloud, with *is a* in the middle: "a parent **is a** mother". Then you hear it.

**Facts that don't fit.** A mother is a woman, so somebody writes `@class rules mother (woman)`, and a rule that invites all women:

```julia
@class rules mother (woman)
@rule (invite, rules) begin
	woman(_name)
=>
	@posit invite(_name)
end
```
"""

# ╔═╡ 912a3d0e-6b78-4dc8-a4cb-1e02cd5b94e7
md"""
Nobody is invited. `mother(emma, clara)` has **two** values, and the pattern has one. The class is right, but the fact has to fit the pattern as well. And who would be the woman here, Emma or Clara? If kinds have different values, take fields.

**A field with a typing mistake.** Somebody writes `prize` instead of `price`:

```julia
@rule (insure, rules) begin
	item(title=_title, prize=_price > 50)
=>
	@posit insure(_title)
end
```
"""

# ╔═╡ a9850dbf-daa3-4844-a62d-dad107b314a1
md"""
The engine can't know that this is a mistake. Perhaps some items do have a prize. But you can tell it which fields there are, with a **template**:

```julia
@template rules item(title, price)
```

With that line, the same rule gives an error when it is activated:
"""

# ╔═╡ 0dfa34f1-f209-40b8-a357-870c12dfc406
md"""
A template is only about its own kind. This one checks the patterns and facts of `item`, but not those of `book` or `game`. They would need their own.

## Summary

- `@class rules mother (parent)` says that a mother is a parent. Then a `mother` fact matches patterns for `parent`, and for everything above it.
- The fact stays what it is. It just matches more patterns.
- A new kind needs one line, and no new rule.
- With fields, a pattern names only what it needs. So it fits kinds with different values.
- A rule for a special kind runs as well as the general one, and not instead of it.
- A template finds typing mistakes in the names of fields.

## If you want more

1. Give `father` a second superclass: `@class rules father (parent, man)`. What can you do with that, and what would you need for a rule about all men?
2. In an action, `_item.fact.predicate` is the kind of the fact in `_item`. Write a rule that adds `kind(atlas, book)` and so on for all items. Is that a good idea, or should it be a field?
3. Write templates for `book`, `game` and `ebook`. A field can have a value for when nobody gives one, as in `pages=nothing`. Then make a mistake in a fact, and see what happens.

**Next:** in lesson 3, your small engine compared every rule with every fact, again and again. Retiform doesn't. In lesson 8, you find out what it does instead, and measure how much that is worth.
"""

# ╔═╡ 65a8d321-a028-4360-9b77-31d72e3c252f
# The facts of part 1
people = let
	rules = Ruleset()
	@facts (people, rules) begin
		mother(emma, clara)
		father(emma, david)
		mother(clara, ann)
		father(clara, carl)
		father(david, ben)
		mother(ann, fay)
		father(ben, gus)
	end
	rules
end;

# ╔═╡ baffb94f-8a9e-4048-b160-eaf1ab5b048b
# The classes and the rule of exercise 2
family = let
	rules = Ruleset()
	@class rules parent (ancestor)
	@class rules mother (parent)
	@class rules father (parent)
	@rule (find_ancestor, rules) begin
		parent(_person, _parent)
		ancestor(_parent, _ancestor)
	=>
		@posit ancestor(_person, _ancestor)
	end
	rules
end;

# ╔═╡ c12fb2d4-ae26-4f1f-97bd-2bb4453d8bf2
show_steps(people, family)

# ╔═╡ 72321943-b6e8-497f-9717-fbde26afb3d8
# The rule with no
oldest = let
	rules = Ruleset()
	@rule (oldest, rules) begin
		parent(_, _person)
		no(parent(_person, _))
	=>
		@posit oldest(_person)
	end
	rules
end;

# ╔═╡ adeb7a8d-629e-4af1-affe-e0bd100dea17
show_found(:oldest, people, family, oldest)

# ╔═╡ 5de82453-6833-4d8e-ab37-24396d62b5f8
# The kinds of items in the shop
kinds = let
	rules = Ruleset()
	@class rules book (item)
	@class rules game (item)
	@class rules ebook (book)
	rules
end;

# ╔═╡ fe784659-2929-4092-adac-4dbbf75d068d
# The facts of part 5
shop = let
	rules = Ruleset()
	@facts (shop, rules) begin
		book(title=atlas, price=60, pages=300)
		book(title=poems, price=12, pages=90)
		game(title=chess, price=80, players=2)
		ebook(title=manual, price=25, megabytes=4)
	end
	rules
end;

# ╔═╡ b757a996-ca85-4ce3-a842-ed1b66706566
show_found(:insure, shop, kinds, my_insurance)

# ╔═╡ 98bac2cc-cd02-4665-92e9-b94871135240
show_found(:postage, shop, my_postage)

# ╔═╡ 2adcd340-85eb-462c-ad95-0fac8016e015
# The rule that makes an item cheaper
sale = let
	rules = Ruleset()
	@rule (sale, rules) begin
		_sale = sale(_title)
		_item = item(title=_title, price=_price)
	=>
		retract(_sale)
		@modify(_item, price=$(_price - 5))
	end
	rules
end;

# ╔═╡ 5bfb5756-5ed8-4173-a5d7-8e075b19f423
# Chess is on sale
chess_sale = let
	rules = Ruleset()
	@facts (sales, rules) begin
		sale(chess)
	end
	rules
end;

# ╔═╡ b9842a9b-e05a-408c-a068-ec3fb235d866
show_change(shop, kinds, chess_sale, sale)

# ╔═╡ 7c4bb893-d3b8-4cd1-addb-75f42ee819b4
# The two rules of part 6
postage = let
	rules = Ruleset()
	@rule (postage, rules) begin
		item(title=_title)
	=>
		@posit postage(_title, 3)
	end
	@rule (no_postage, rules) begin
		ebook(title=_title)
	=>
		@posit postage(_title, 0)
	end
	rules
end;

# ╔═╡ a5eeabe2-361c-4b4e-a329-a997ba124e86
show_steps(shop, kinds, postage)

# ╔═╡ 531b1591-568c-493e-929c-e52c553cfa3f
# The first common mistake
wrong_way = let
	rules = Ruleset()
	@class rules parent (mother)
	rules
end;

# ╔═╡ 3a2b39ca-8d70-46ac-a197-5664abd52290
# The rule that looks for parents
find_parents = let
	rules = Ruleset()
	@rule (find_parents, rules) begin
		parent(_child, _person)
	=>
		@posit found(_person)
	end
	rules
end;

# ╔═╡ afa68e96-f964-4195-a342-8fe08a96f1dd
show_found(:found, people, wrong_way, find_parents)

# ╔═╡ 49e8f552-7511-47a2-b32a-461763b3bc86
# The second mistake
women = let
	rules = Ruleset()
	@class rules mother (woman)
	@rule (invite, rules) begin
		woman(_name)
	=>
		@posit invite(_name)
	end
	rules
end;

# ╔═╡ 55396e27-6a14-4ee5-95dd-08b6de7b5dcd
show_found(:invite, people, women)

# ╔═╡ d5b2e72e-81ef-4e15-9c42-af4e3298cc7a
# The third one
misspelled = let
	rules = Ruleset()
	@rule (insure, rules) begin
		item(title=_title, prize=_price > 50)
	=>
		@posit insure(_title)
	end
	rules
end;

# ╔═╡ 3f885e6a-b235-401f-8b8c-d185e28c76a8
show_found(:insure, shop, kinds, misspelled)

# ╔═╡ 92aefa41-666a-487c-9b4c-b319f57c4f28
# What finds it
templates = let
	rules = Ruleset()
	@template rules item(title, price)
	rules
end;

# ╔═╡ f904998e-3c8c-4269-b79b-cea202cd1910
show_error(shop, kinds, templates, misspelled)

# ╔═╡ Cell order:
# ╟─ce4ce5be-8c23-407c-be82-add78634e973
# ╟─82df3ad1-8959-4161-9a54-6b6adeeb5255
# ╟─75c48f36-d000-4d08-bce8-d1bc68b4a51e
# ╟─37b75417-1ede-4cc6-9bdb-328377924cf5
# ╟─374dc3d5-5018-46ab-8249-88db0bf94fce
# ╠═97207951-655c-4dbf-92c8-449506d64f5f
# ╟─2eaf7efa-edc2-4e06-bce0-d5965ecb098d
# ╟─442a62e0-5426-4dd4-938f-1ac0b28360d0
# ╟─b051df1f-6f90-45f7-8aab-c6c6ad21be41
# ╠═6cf94c8f-ccf4-4a1c-b3bb-39b097d1bd23
# ╟─02075b22-c3cd-48b3-aac5-40b113feb9e5
# ╟─794c2a88-b689-46ba-8cfc-b81f0066c2a9
# ╟─04289f0b-b9e6-42af-9f43-7595363129a3
# ╟─c12fb2d4-ae26-4f1f-97bd-2bb4453d8bf2
# ╟─c6e0d9a8-b04f-41c2-88aa-87a66b586739
# ╟─adeb7a8d-629e-4af1-affe-e0bd100dea17
# ╟─a2f3f64a-75cb-45d3-8356-d2d4a3f24ae7
# ╠═0b6adcb1-ef40-4d57-9a1b-b6a56fff8fc0
# ╟─e8b259ca-9188-4dc5-8b84-2bab3da72fc0
# ╟─f78011e0-9bc1-48a9-9513-d712e8fb7336
# ╟─087e91c0-83a3-4778-bfcf-c7d5d2b8cd51
# ╟─0e7df5ea-2186-46ce-8eb3-9e9f028a2e01
# ╟─c4afebf6-f13a-4490-aad0-18eda79ce31a
# ╠═6dcd9a29-2b68-4082-b7b6-465b7450111d
# ╟─31d9f73e-b316-434b-bd5a-0c4a5a8cdaa2
# ╟─f45396ee-a011-4250-9e27-cfb081d1ec66
# ╟─70c68bb9-5e26-43f9-bba6-f7a204a115bf
# ╟─b757a996-ca85-4ce3-a842-ed1b66706566
# ╟─0e042b5d-b0a9-4ab3-a8ec-92732117a7aa
# ╟─b9842a9b-e05a-408c-a068-ec3fb235d866
# ╟─b3719ccd-bdae-4413-acdd-4b646e91752a
# ╟─a5eeabe2-361c-4b4e-a329-a997ba124e86
# ╟─ac306744-0b7d-48b2-a344-24eaf8ee3535
# ╠═98760a46-42fa-4980-a66f-09ee888a1658
# ╟─a7debf49-0e4b-48fb-b3de-4b304b75a40d
# ╟─f3767476-02ee-44bc-8e97-77a92d2d59fb
# ╟─05c882d6-6336-44bf-ae15-ee7056db53b9
# ╟─98bac2cc-cd02-4665-92e9-b94871135240
# ╟─d07850bc-c254-441d-9350-5699f2b0904a
# ╟─afa68e96-f964-4195-a342-8fe08a96f1dd
# ╟─aee4879d-610c-4b07-a373-72200a633776
# ╟─55396e27-6a14-4ee5-95dd-08b6de7b5dcd
# ╟─912a3d0e-6b78-4dc8-a4cb-1e02cd5b94e7
# ╟─3f885e6a-b235-401f-8b8c-d185e28c76a8
# ╟─a9850dbf-daa3-4844-a62d-dad107b314a1
# ╟─f904998e-3c8c-4269-b79b-cea202cd1910
# ╟─0dfa34f1-f209-40b8-a357-870c12dfc406
# ╟─c991ed80-0508-4c5d-aab1-96c4ef519ef6
# ╟─65a8d321-a028-4360-9b77-31d72e3c252f
# ╟─baffb94f-8a9e-4048-b160-eaf1ab5b048b
# ╟─72321943-b6e8-497f-9717-fbde26afb3d8
# ╟─5de82453-6833-4d8e-ab37-24396d62b5f8
# ╟─fe784659-2929-4092-adac-4dbbf75d068d
# ╟─2adcd340-85eb-462c-ad95-0fac8016e015
# ╟─5bfb5756-5ed8-4173-a5d7-8e075b19f423
# ╟─7c4bb893-d3b8-4cd1-addb-75f42ee819b4
# ╟─531b1591-568c-493e-929c-e52c553cfa3f
# ╟─3a2b39ca-8d70-46ac-a197-5664abd52290
# ╟─49e8f552-7511-47a2-b32a-461763b3bc86
# ╟─d5b2e72e-81ef-4e15-9c42-af4e3298cc7a
# ╟─92aefa41-666a-487c-9b4c-b319f57c4f28
