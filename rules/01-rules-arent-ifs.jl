### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Rules aren't if statements"
#> description = "Lesson 1 of Rules with Retiform: the same question answered with if statements and with rules, and who decides what happens next"

using Markdown
using InteractiveUtils

# ╔═╡ c9b0549d-2846-43d3-882b-eb42d213b7ae
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	using Random: Xoshiro, shuffle
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "01-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ 464cf612-3d49-4f01-8a1a-2d0b9d4a326d
md"""
# Rules aren't `if` statements

*Rules with Retiform, lesson 1 of 10. About an hour.*

*If somebody is your parent, they are your ancestor.* That sentence looks like an `if` statement, and you could write it as one. You could also give it to an **engine**, as a rule. **What is the difference, if both say the same?**

You will answer the same small question in three ways: by hand, with `if` statements, and with rules.

By the end you will be able to:

- tell facts, rules and the engine apart;
- read and write a simple rule in Retiform;
- say what a program with rules doesn't need, and what you give up for that.

**Before you start:** you need to be able to program in some language. You don't need to know Julia, and you don't need the course about simulation.

## How to use a notebook

If you know this from the other course, go on to part 1.

- To run a cell, click in its code and press **Shift+Enter**. The result appears **above** the code.
- When you change a cell, every cell that depends on it runs again.
- If a cell turns red, nothing is broken. Read the message, change the code, and run it again.

**How the exercises work:** change the code of a cell and run it. The box below it tells you how you are doing. Try before you open a solution.
"""

# ╔═╡ d06ff377-4278-42a6-bd9a-199b545a099c
TableOfContents(title = "Lesson 1")

# ╔═╡ e7f1814b-adfb-46b7-a770-77dcf0f13b88
md"""
## 1. By hand

This is a family. The arrows go from parents to their children:
"""

# ╔═╡ 15ef688a-5fc6-4414-8fb1-9e5de2751af6
md"""
We can write down what the picture says as seven **facts**. `parent(emma, clara)` means: *a parent of Emma is Clara*.

```julia
parent(emma, clara)
parent(emma, david)
parent(clara, ann)
parent(clara, carl)
parent(david, ben)
parent(ann, fay)
parent(ben, gus)
```

Who are Emma's ancestors? You see it at once. But how would you explain it to somebody who doesn't know the word? Two **rules** are enough:

> **Rule 1.** If P is a parent of X, then P is an ancestor of X.
>
> **Rule 2.** If A is an ancestor of P, and P is a parent of X, then A is an ancestor of X.

### Exercise 1: one rule at a time

Find all of Emma's ancestors, with nothing but these rules and the facts. Rule 1 gives you the two in the list. Then, for example, rule 1 says that Ann is an ancestor of Clara. Clara is a parent of Emma. So rule 2 says that Ann is an ancestor of Emma.

(In Julia, `:emma` is a **symbol**, a name that stands for itself. The `[ ]` make a list.)
"""

# ╔═╡ 6efdbe1e-6a92-4f09-87c7-a3967be55a5c
my_ancestors = [:clara, :david]

# ╔═╡ 2bc47485-ad67-4a1c-afc4-13400b60484c
check_ancestors(my_ancestors)

# ╔═╡ 0683758e-6bbc-4322-9830-54bfb08bd818
solution(md"""
```julia
my_ancestors = [:clara, :david, :ann, :carl, :ben, :fay, :gus]
```

Everybody else in the picture, in any order.
""")

# ╔═╡ b41a513f-f6f3-4529-b3d3-ac2357e356af
md"""
Notice what you did. You looked at what you knew, found a rule that applied, and added what it said. Then you looked again. **Nobody told you which rule to use when.** You stopped when no rule gave you anything new.

## 2. With `if` statements

Now as a program. This is the Julia that you need for it:

| Julia | What it means |
|:--|:--|
| `x = 5`, `x == 5` | give a value to `x`; is `x` equal to 5? |
| `(:emma, :clara)` | a pair |
| `for (a, b) in list` | take one pair after the other, and call its parts `a` and `b` |
| `Set()`, `push!(set, x)` | an empty set; put `x` into it |
| `length(set)` | how many items it has |
| `# note` | a comment |

Blocks begin with `function`, `for`, `while` or `if`, and end with `end`. Here are the facts as a list of pairs, a child and a parent:
"""

# ╔═╡ b878964d-21c5-41f9-bbcc-94232503984a
family_list = [(:emma, :clara), (:emma, :david), (:clara, :ann), (:clara, :carl),
               (:david, :ben), (:ann, :fay), (:ben, :gus)]

# ╔═╡ 175dc775-68d2-49a7-8b0f-6a64ed2d7fe5
md"""
And this goes through the list once. `known` holds pairs of a person and an ancestor. You can see both rules in it:
"""

# ╔═╡ c9667a4b-514a-40de-bc75-5b9c33640ef9
function one_pass(parents, known)
	known = copy(known)
	for (child, parent) in parents
		push!(known, (child, parent))                     # rule 1
		for (person, ancestor) in collect(known)
			if person == parent                           # rule 2
				push!(known, (child, ancestor))
			end
		end
	end
	return known
end

# ╔═╡ c3bd62e6-e59b-48b0-b14c-44982d6e054d
md"""
(`collect` makes a list of the set, as you can't add to a set while you go through it.)

**Predict first:** in this family, there are 14 pairs of a person and an ancestor. How many does one pass find? Does it matter in which order the list is?
"""

# ╔═╡ 081a76aa-f249-4795-93f5-57da698887f3
md"""
With the oldest first, it finds everything. With the youngest first, it finds only the parents. When it comes to Emma, it doesn't know yet that Clara has ancestors. And when it finds out, it is done with Emma.

This is a nasty bug. The program is right for one list, and one day somebody sorts the list in another way.

An `if` asks its question **once, at the moment when the program gets there**. If the answer becomes true a little later, nobody notices.

### Exercise 2: ask again

One way to repair it is to go through the list again and again, until there is nothing new. `pass` is the function from above. It takes the list and what is known, and returns what is known afterwards.

(`while true … end` repeats for ever, and `return` gets you out of it.)
"""

# ╔═╡ 94ec4f6d-e6ca-4480-b93e-806f93cb62c7
function my_repeat(parents, pass)
	known = Set()
	known = pass(parents, known)
	return known
end

# ╔═╡ fa11de30-e4fb-4f54-a39c-a563b8e7850f
check_repeat(my_repeat, one_pass)

# ╔═╡ a0ad1f35-c5e0-4de5-bb82-a9fcdbda6f12
solution(md"""
```julia
function my_repeat(parents, pass)
	known = Set()
	while true
		more = pass(parents, known)
		length(more) == length(known) && return known
		known = more
	end
end
```

`a && b` does `b` only if `a` is true. You can write an `if` instead.
""")

# ╔═╡ 197e3c00-8846-4e85-86f0-e286c0fe65f4
md"""
Now it works. But look at what you have written. The two rules are three lines. All the rest is about **when to ask**: two loops, a copy, and a test for the end.

## 3. With rules

An engine takes that part off your hands. You give it the facts and the rules, and it does what you did by hand: it finds a rule that applies, adds what the rule says, and looks again.

This is Retiform, an engine for Julia. The cell has the seven facts, and rule 1:
"""

# ╔═╡ 49881d20-60d5-4512-9bfb-436ca1d4b305
my_family = let
	rules = Ruleset()
	@facts (people, rules) begin
		parent(emma, clara)
		parent(emma, david)
		parent(clara, ann)
		parent(clara, carl)
		parent(david, ben)
		parent(ann, fay)
		parent(ben, gus)
	end
	@rule (parents_are_ancestors, rules) begin
		parent(_person, _parent)
	=>
		@posit ancestor(_person, _parent)
	end
	# Your turn: rule 2
	rules
end

# ╔═╡ fdc0b781-d320-4433-b61c-f34ceb46da20
md"""
Read the rule from top to bottom:

- `parents_are_ancestors` is its name, and `rules` is the **ruleset** that it belongs to.
- Above the `=>` is the **if** part: patterns that facts have to match. Names that start with `_` are **variables**. So `parent(_person, _parent)` matches all seven facts, and each time the variables stand for other people.
- Below the `=>` is the **then** part. `@posit` adds a fact.

A rule can have several patterns. Then **all** of them have to match. If a variable is in two of them, it has to stand for the same person in both.

(`let … end` keeps everything in one cell, and its last line, `rules`, is the value of the cell.)

### Exercise 3: the second rule

Write rule 2 in the place of the comment: *If A is an ancestor of P, and P is a parent of X, then A is an ancestor of X.* It has the same form as the first rule, with one more pattern. Give it a name of its own.
"""

# ╔═╡ fbde67cc-78f7-443f-b682-497c05e16854
check_family(my_family)

# ╔═╡ 2ec8565f-3ac8-4188-a01d-80c0f57b2fca
solution(md"""
```julia
	@rule (ancestors_of_parents, rules) begin
		ancestor(_parent, _ancestor)
		parent(_person, _parent)
	=>
		@posit ancestor(_person, _ancestor)
	end
```

The `_parent` is in both patterns. That does what `if person == parent` did in the program.
""")

# ╔═╡ ce372f9a-3708-4bda-ae51-287d0bad8640
md"""
This is what your rules find:
"""

# ╔═╡ 8dda92d6-cb76-47a8-a20a-3bb8ad22796d
md"""
From here on, the lesson uses its own copy, `family`, which has both rules. To run rules, you write this:

```julia
@inference begin
	activate(family)          # give the engine the facts and the rules
	start_inference()         # go on until no rule has anything to do
end
```

And this is what the engine did, step by step:
"""

# ╔═╡ 7b6be2c0-2fd9-499a-93c4-33a2cf12a531
md"""
Compare it with what you did by hand. The engine chose another order, maybe a strange one. It doesn't matter: in the end, it has the same 14 facts.

Did it have to be lucky with the order of the facts? Here is the table from before again, now with the rules:
"""

# ╔═╡ 303740d6-680d-4fac-af61-71ac42fe7bc6
md"""
The rules find everything in any order. A rule doesn't ask at a certain moment. It is **watching all the time**, and as soon as its patterns match, it gets its turn.

So there are three parts, and each has its own job:

| | It says | In a normal program |
|:--|:--|:--|
| **Facts** | what is true | the data |
| **Rules** | what follows from what | the conditions, somewhere between the loops |
| **The engine** | what happens next | the loops, the calls and the order, which you write yourself |

The place where the engine keeps the facts is called its **working memory**. To find out something new from facts and rules is an **inference**.

(There is one condition. Our rules only **add** facts. If rules also remove some, the order can matter. Lesson 6 is about that.)

## 4. News

Suppose that the engine has found its 14 facts, and has nothing more to do. Then a letter arrives from an archive: **a parent of Gus is Hans.**

The program with `if` statements has to start from the beginning. The engine is still there, and its rules are still watching:

```julia
@inference begin
	activate(family)
	start_inference()
	@posit parent(gus, hans)         # the news
	start_inference()                # go on
end
```

### Exercise 4: what follows?

How many **new** facts do the rules add, because of this one?
"""

# ╔═╡ 0d46e0c6-1b07-4d32-982c-01e42dcfacd6
my_new_facts = missing

# ╔═╡ 6310d8a6-37e0-494b-b72d-f6959a80d5cf
check_news(my_new_facts)

# ╔═╡ 7b23a268-db03-464e-b14e-d7cd83ea8042
solution(md"""
```julia
my_new_facts = 4
```

Rule 1 adds `ancestor(gus, hans)`. From that, rule 2 goes down the family, one generation at a time: to Ben, to David and to Emma.
""")

# ╔═╡ f22ee6ca-d7ea-40c1-809a-51cf63bffe7b
md"""
That is why rules are often used where news keeps coming in: to watch machines, to check payments, to sort messages.

## 5. A new kind of relative

Programs change. In this family, somebody was adopted: **Fay was adopted by Ida**, and a parent of Ida is Jon. Ida should count as a parent of Fay, and everything else should follow from that.

**Predict first:** where would you put this into the program with the `if` statements? Before the loops, inside them, or after them?
"""

# ╔═╡ f54611e9-e720-4205-ad3b-461db08f405d
solution(md"""
It has to come **before** the loops, as the other rules need its results. After them, it would be too late for Ida's ancestors. And if some day another rule finds out that somebody was adopted, then it has to go **inside** the outer loop.

To add one rule, you need to know how all the others work, and in which order.
"""; summary = "Show the answer")

# ╔═╡ e1f5358d-78d7-4422-a46f-4586903ee774
md"""
### Exercise 5: one more rule

These are rules of their own, which are activated together with those of the family. Write the rule that says what an adoption means. Say it in words first: *If X was adopted by P, then …*
"""

# ╔═╡ c95129aa-971a-47ce-a3af-764b991e138a
my_adoptions = let
	rules = Ruleset()
	@facts (adoptions, rules) begin
		adopted(fay, ida)
		parent(ida, jon)
	end
	# Your turn
	rules
end

# ╔═╡ 0eb2cf28-5a67-45ad-ad74-ee83e2c87e90
solution(md"""
```julia
	@rule (adopted_by_parents, rules) begin
		adopted(_child, _parent)
	=>
		@posit parent(_child, _parent)
	end
```

It doesn't say anything about ancestors. It only adds a parent, and the other two rules do what they always do with parents.
""")

# ╔═╡ ef46c36b-4de9-4c1a-9d0a-20a2ff38c84c
md"""
This is the real difference. You can add a rule without knowing when it will run, as rules don't call each other. They only share **facts**.

## 6. What you give up

It isn't free:

- **You don't see what happens next.** In a program, you follow the lines. With rules, you have to ask the engine, as in the table of steps above.
- **Some things have an order.** *Open the file, read it, close it.* You can do that with rules, but you would have to force them, and three lines of a program are better.
- **The engine has to work for it.** For a single question that is asked once, an `if` is faster and clearer.

So use rules where there are many conditions, where they often change, or where it isn't known beforehand what comes when. And use `if` for the rest. As the **then** part of a rule is ordinary Julia, you will often use both.

## 7. Three common mistakes

**Forgetting the `_`.** Here, the rule 1 of somebody else has `parent` instead of `_parent`:
"""

# ╔═╡ f8cde2ce-65e3-441c-b3a8-2a169ddcf1dc
no_underscore = let
	rules = Ruleset()
	@facts (people, rules) begin
		parent(emma, clara)
		parent(clara, ann)
	end
	@rule (parents_are_ancestors, rules) begin
		parent(_person, parent)
	=>
		@posit ancestor(_person, parent)
	end
	rules
end;

# ╔═╡ 57eba8ef-8dcb-4e3f-8428-286be4667ec7
md"""
Without the `_`, it isn't a variable. It is the name of somebody called *parent*, and there is no such person. There is no error either. The rule just never runs.

**Writing the same variable in two ways.** This rule 2 has `_parent` in one pattern, and `_parents` in the other:

```julia
		ancestor(_parent, _ancestor)
		parent(_person, _parents)
```
"""

# ╔═╡ f6287d3a-8e81-4aab-9a16-15f8c9114cf1
md"""
For the engine, these are two different people who have nothing to do with each other. So **everybody** with a parent gets **every** ancestor that there is, even themselves. If you get far too many facts, look for a variable that should be in two patterns, and isn't.

**Writing rules as if they ran from top to bottom.** It doesn't matter which rule you write first. If you catch yourself thinking "and then this rule runs", ask which **fact** it is waiting for. If there is none, that fact is missing in your rules.

## Summary

- An `if` asks once, when the program gets there. A rule is watching all the time.
- **Facts** say what is true, **rules** say what follows, and the **engine** decides what happens next.
- In a rule, the patterns above `=>` have to match, all together. What is below is then done.
- Names with `_` are variables. The same variable stands for the same thing in the whole rule.
- Rules don't call each other. They share facts, so you can add one without changing the others.
- For a fixed order of steps, an ordinary program is better.

## If you want more

1. Write a rule for siblings: two people with the same parent. What does it say about Emma and herself? How could you keep that out? (Lesson 2 has the answer.)
2. In rule 2, swap the two patterns. Does it still find all 14? And what if both patterns are `ancestor(…)`?
3. Think of a program that you know, with many `if`s. Which of them are really rules, and which are steps?

**Next:** lesson 2 looks at facts and patterns more closely. A small shop orders what is running low. Its rules also change facts and remove them, and one of them doesn't know when to stop.
"""

# ╔═╡ 0b17a7f0-6aa0-401e-aee7-d200dedacfce
# The family with both rules
family = let
	rules = Ruleset()
	@facts (people, rules) begin
		parent(emma, clara)
		parent(emma, david)
		parent(clara, ann)
		parent(clara, carl)
		parent(david, ben)
		parent(ann, fay)
		parent(ben, gus)
	end
	@rule (parents_are_ancestors, rules) begin
		parent(_person, _parent)
	=>
		@posit ancestor(_person, _parent)
	end
	@rule (ancestors_of_parents, rules) begin
		ancestor(_parent, _ancestor)
		parent(_person, _parent)
	=>
		@posit ancestor(_person, _ancestor)
	end
	rules
end;

# ╔═╡ d1450651-91ba-4436-a66d-6f5231abfaf0
steps_table(run_rules(family).steps)

# ╔═╡ 376dcfcf-d415-4829-876c-1251232358b9
check_adoption(family, my_adoptions)

# ╔═╡ 3e3f6d3e-3185-4ea1-8898-b68e74eb4782
# Only the two rules, for facts that come in any order
only_rules = let
	rules = Ruleset()
	@rule (parents_are_ancestors, rules) begin
		parent(_person, _parent)
	=>
		@posit ancestor(_person, _parent)
	end
	@rule (ancestors_of_parents, rules) begin
		ancestor(_parent, _ancestor)
		parent(_person, _parent)
	=>
		@posit ancestor(_person, _ancestor)
	end
	rules
end;

# ╔═╡ 72e86ffa-71fa-4590-8702-d81d8873acb9
# The second common mistake
two_names = let
	rules = Ruleset()
	@facts (people, rules) begin
		parent(emma, clara)
		parent(emma, david)
		parent(clara, ann)
		parent(clara, carl)
		parent(david, ben)
		parent(ann, fay)
		parent(ben, gus)
	end
	@rule (parents_are_ancestors, rules) begin
		parent(_person, _parent)
	=>
		@posit ancestor(_person, _parent)
	end
	@rule (ancestors_of_parents, rules) begin
		ancestor(_parent, _ancestor)
		parent(_person, _parents)
	=>
		@posit ancestor(_person, _ancestor)
	end
	rules
end;

# ╔═╡ df5d75d7-c9b3-44db-bdcb-54dd556b1527
"Draw the family."
show_family() = tree_chart([("Fay", 0.14, 1), ("Gus", 0.86, 1), ("Ann", 0.14, 2), ("Carl", 0.43, 2), ("Ben", 0.86, 2), ("Clara", 0.285, 3), ("David", 0.86, 3), ("Emma", 0.57, 4)],
	[("Fay", "Ann"), ("Gus", "Ben"), ("Ann", "Clara"), ("Carl", "Clara"), ("Ben", "David"), ("Clara", "Emma"), ("David", "Emma")];
	marked = ["Emma"], words = "A family tree. The parents of Emma are Clara and David. Those of Clara are Ann and Carl. A parent of David is Ben, one of Ann is Fay, and one of Ben is Gus.")

# ╔═╡ 98881b19-fe47-4939-a360-768425c0d3b8
show_family()

# ╔═╡ 9369cf3f-db1f-4946-9589-1497574de1b7
"How many of the 14 pairs one pass finds in lists with another order, and the rules too if there are any."
function show_orders(pass, rules = nothing)
	orders = ["youngest first" => family_list, "oldest first" => reverse(family_list),
	          "shuffled" => shuffle(Xoshiro(1), family_list), "shuffled again" => shuffle(Xoshiro(2), family_list)]
	rows = map(orders) do (name, list)
		"| $name | $(length(pass(list, Set()))) of 14 |" *
			(isnothing(rules) ? "" : " $(length(facts_about(:ancestor, run_rules(only_rules; late = list).facts))) of 14 |") * "\n"
	end
	Markdown.parse("| Order of the facts | One pass with `if` |" * (isnothing(rules) ? "\n|:--|--:|\n" : " Rules |\n|:--|--:|--:|\n") * join(rows))
end

# ╔═╡ 229e0199-93d4-4eb1-a472-39ad9861336c
show_orders(one_pass)

# ╔═╡ 5c263da4-6da5-469d-8ba3-efb25606112d
show_orders(one_pass, family)

# ╔═╡ c7d30e6d-3549-42c4-912b-bdd2a66e97b5
"Who the ancestors of each person are, according to some rules."
function show_ancestors(rules)
	rules isa Ruleset || return Markdown.parse("There are no rules to run yet.")
	pairs = try
		facts_about(:ancestor, run_rules(rules).facts)
	catch
		return Markdown.parse("The rules stopped with an error. The box above says more.")
	end
	rows = ["| $p | $(join(sort([a for (q, a) in pairs if q == p]), ", ")) |\n" for p in unique(first.(family_list))]
	Markdown.parse("| Person | Ancestors |\n|:--|:--|\n" * join(rows) * "\nThat makes **$(length(pairs))** facts about ancestors.")
end

# ╔═╡ c32382f3-60d2-4814-a5a2-826c5309df18
show_ancestors(my_family)

# ╔═╡ 0a545baa-16c4-4a47-9c6a-28b589285f4f
"What the engine does when the news about Gus arrives."
function show_news()
	before = length(run_rules(family).steps)
	steps_table(run_rules(family; late = [(:gus, :hans)]).steps[before+1:end]; first = before + 1)
end

# ╔═╡ 91f31d4b-5b2d-490e-b15a-b75202a2be3d
solution(show_news(); summary = "Show what the engine did")

# ╔═╡ 1ce2b9e4-a9cc-426e-af06-d186e42bf85e
"How many facts about ancestors some rules find."
count_ancestors(rules) = Markdown.parse("This finds **$(length(facts_about(:ancestor, run_rules(rules).facts)))** facts about ancestors.")

# ╔═╡ afc59828-2ec4-46ad-ba88-39ef9cef5eb9
count_ancestors(no_underscore)

# ╔═╡ 6c155129-b9b0-4091-819d-32ae284fe5e3
count_ancestors(two_names)

# ╔═╡ Cell order:
# ╟─464cf612-3d49-4f01-8a1a-2d0b9d4a326d
# ╟─d06ff377-4278-42a6-bd9a-199b545a099c
# ╟─e7f1814b-adfb-46b7-a770-77dcf0f13b88
# ╟─98881b19-fe47-4939-a360-768425c0d3b8
# ╟─15ef688a-5fc6-4414-8fb1-9e5de2751af6
# ╠═6efdbe1e-6a92-4f09-87c7-a3967be55a5c
# ╟─2bc47485-ad67-4a1c-afc4-13400b60484c
# ╟─0683758e-6bbc-4322-9830-54bfb08bd818
# ╟─b41a513f-f6f3-4529-b3d3-ac2357e356af
# ╠═b878964d-21c5-41f9-bbcc-94232503984a
# ╟─175dc775-68d2-49a7-8b0f-6a64ed2d7fe5
# ╠═c9667a4b-514a-40de-bc75-5b9c33640ef9
# ╟─c3bd62e6-e59b-48b0-b14c-44982d6e054d
# ╟─229e0199-93d4-4eb1-a472-39ad9861336c
# ╟─081a76aa-f249-4795-93f5-57da698887f3
# ╠═94ec4f6d-e6ca-4480-b93e-806f93cb62c7
# ╟─fa11de30-e4fb-4f54-a39c-a563b8e7850f
# ╟─a0ad1f35-c5e0-4de5-bb82-a9fcdbda6f12
# ╟─197e3c00-8846-4e85-86f0-e286c0fe65f4
# ╠═49881d20-60d5-4512-9bfb-436ca1d4b305
# ╟─fdc0b781-d320-4433-b61c-f34ceb46da20
# ╟─fbde67cc-78f7-443f-b682-497c05e16854
# ╟─2ec8565f-3ac8-4188-a01d-80c0f57b2fca
# ╟─ce372f9a-3708-4bda-ae51-287d0bad8640
# ╟─c32382f3-60d2-4814-a5a2-826c5309df18
# ╟─8dda92d6-cb76-47a8-a20a-3bb8ad22796d
# ╟─d1450651-91ba-4436-a66d-6f5231abfaf0
# ╟─7b6be2c0-2fd9-499a-93c4-33a2cf12a531
# ╟─5c263da4-6da5-469d-8ba3-efb25606112d
# ╟─303740d6-680d-4fac-af61-71ac42fe7bc6
# ╠═0d46e0c6-1b07-4d32-982c-01e42dcfacd6
# ╟─6310d8a6-37e0-494b-b72d-f6959a80d5cf
# ╟─7b23a268-db03-464e-b14e-d7cd83ea8042
# ╟─91f31d4b-5b2d-490e-b15a-b75202a2be3d
# ╟─f22ee6ca-d7ea-40c1-809a-51cf63bffe7b
# ╟─f54611e9-e720-4205-ad3b-461db08f405d
# ╟─e1f5358d-78d7-4422-a46f-4586903ee774
# ╠═c95129aa-971a-47ce-a3af-764b991e138a
# ╟─376dcfcf-d415-4829-876c-1251232358b9
# ╟─0eb2cf28-5a67-45ad-ad74-ee83e2c87e90
# ╟─ef46c36b-4de9-4c1a-9d0a-20a2ff38c84c
# ╠═f8cde2ce-65e3-441c-b3a8-2a169ddcf1dc
# ╟─afc59828-2ec4-46ad-ba88-39ef9cef5eb9
# ╟─57eba8ef-8dcb-4e3f-8428-286be4667ec7
# ╟─6c155129-b9b0-4091-819d-32ae284fe5e3
# ╟─f6287d3a-8e81-4aab-9a16-15f8c9114cf1
# ╟─c9b0549d-2846-43d3-882b-eb42d213b7ae
# ╟─0b17a7f0-6aa0-401e-aee7-d200dedacfce
# ╟─3e3f6d3e-3185-4ea1-8898-b68e74eb4782
# ╟─72e86ffa-71fa-4590-8702-d81d8873acb9
# ╟─df5d75d7-c9b3-44db-bdcb-54dd556b1527
# ╟─9369cf3f-db1f-4946-9589-1497574de1b7
# ╟─c7d30e6d-3549-42c4-912b-bdd2a66e97b5
# ╟─0a545baa-16c4-4a47-9c6a-28b589285f4f
# ╟─1ce2b9e4-a9cc-426e-af06-d186e42bf85e
