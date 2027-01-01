### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Inside a small engine"
#> description = "Lesson 3 of Rules with Retiform: build an engine that matches patterns, chooses a rule and runs it, and compare it with Retiform"

using Markdown
using InteractiveUtils

# ╔═╡ 9eacdd6b-3334-41dc-be7d-83ef6518d530
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "03-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ 7996716b-c69c-4cb5-938a-0a1be668b905
md"""
# Inside a small engine

*Rules with Retiform, lesson 3 of 10. About an hour.*

In two lessons, you have written rules, and "the engine" has done the rest. **How does it find the facts that match, and how does it know that it is done?** You find out by building one.

It is small, but it runs the family of lesson 1, and it finds the same facts as Retiform.

By the end you will be able to:

- match a pattern with a fact, by hand and in code;
- say what an engine does in each round: match, choose, run;
- explain why a rule doesn't run twice for the same facts;
- say where a simple engine wastes its time.

**Before you start:** do lessons 1 and 2. This lesson has more Julia than they had, and it explains what is new.
"""

# ╔═╡ 6f3149fe-fc3b-4087-9541-7bac204d0d14
TableOfContents(title = "Lesson 3")

# ╔═╡ b26e61c1-6622-45c5-b32e-c344db5602f9
md"""
## 1. Three things, again and again

An engine only does three things, and then starts again:
"""

# ╔═╡ afba0d22-4a5c-44b1-a21e-db02ea3c23b0
md"""
- **Match:** find all facts that fit the patterns of a rule. What is found is ready to run.
- **Choose:** take one of them.
- **Run:** do what the rule says, which changes the facts.

When nothing is ready, the engine stops.

### Facts as data

In your engine, a fact is a **tuple**: some values in parentheses. The first one is the predicate. So `parent(emma, clara)` becomes this:
"""

# ╔═╡ 8176b292-b915-4394-97da-eb44da6e13ca
one_fact = (:parent, :emma, :clara)

# ╔═╡ b67b85be-dac5-452e-85c8-a186835525a4
md"""
And here is the family of lesson 1:
"""

# ╔═╡ beca8a53-c1cc-4271-b1b5-7c2dc238fc76
family = [(:parent, :emma, :clara), (:parent, :emma, :david),
          (:parent, :clara, :ann), (:parent, :clara, :carl),
          (:parent, :david, :ben), (:parent, :ann, :fay), (:parent, :ben, :gus)];

# ╔═╡ dbf922e9-71ae-4084-b913-809d7329349c
md"""
A pattern is a tuple as well. A variable is a name that starts with `_`, as in Retiform:
"""

# ╔═╡ d48cb10e-e491-4d38-bbfc-71104c98b525
one_pattern = (:parent, :_person, :_parent)

# ╔═╡ d83c906f-67cd-475d-a896-b574aed6ea2d
is_variable(x) = x isa Symbol && startswith(string(x), "_")

# ╔═╡ ea07d0cf-7cf8-4ce5-9a22-1a56967ebbcd
md"""
(This is a short way to write a function. `x isa Symbol` asks what kind of value `x` is.)

## 2. Match one pattern with one fact

Put the pattern above the fact, and go through both, place by place:

| | | | |
|:--|:--|:--|:--|
| **Pattern** | `:parent` | `:_person` | `:_parent` |
| **Fact** | `:parent` | `:emma` | `:clara` |
| **Result** | the same | `_person` is Emma | `_parent` is Clara |

The values that the variables get are called **bindings**. We keep them in a `Dict`, a table with names and their values:

```julia
Dict(:_person => :emma, :_parent => :clara)
```

Often some variables **already** have a value, from another pattern of the same rule. Then the fact has to agree with it.

### Exercise 1: by hand

From an earlier pattern, we know that `_parent` is Clara. Now the engine goes through the family with the pattern `(:parent, :_person, :_parent)`. Only one fact fits. What are the bindings afterwards?
"""

# ╔═╡ 8172fc3c-d193-48a4-afc8-bf92f82948d3
my_bindings = Dict(:_parent => :clara)

# ╔═╡ b53bc6da-ff35-4f12-b60d-ca3e12e1624f
check_bindings(my_bindings)

# ╔═╡ 5f6ffe5f-acf1-4c96-981b-7176e98a26f6
solution(md"""
```julia
my_bindings = Dict(:_parent => :clara, :_person => :emma)
```

The fact is `parent(emma, clara)`. The order in a `Dict` doesn't matter.
""")

# ╔═╡ 95c1616d-9b95-4c62-a2e2-83c7408a4569
md"""
### Exercise 2: in code

`my_match` gets a pattern, a fact and the bindings so far. It returns the new bindings, or `nothing` if the fact doesn't fit. This is the Julia that you need:

| Julia | What it means |
|:--|:--|
| `for (p, f) in zip(pattern, fact)` | go through both at once, place by place |
| `haskey(bindings, p)` | does `p` have a value yet? |
| `bindings[p]` | the value of `p` |
| `bindings[p] = f` | give `p` the value `f` |
| `a != b`, `!a` | is `a` different from `b`? not `a` |
| `return nothing` | it doesn't fit: stop here |

In each place, there are three cases:

1. `p` isn't a variable. Then `f` has to be the same.
2. `p` is a variable that has a value. Then `f` has to be that value.
3. `p` is a variable without a value. Then it gets one.
"""

# ╔═╡ d5b106ac-8825-454d-8d0a-2d985e9f31ef
function my_match(pattern, fact, bindings)
	length(pattern) == length(fact) || return nothing
	bindings = copy(bindings)            # don't change what others still use
	for (p, f) in zip(pattern, fact)
		# Your turn: if …, elseif …, else …
	end
	return bindings
end

# ╔═╡ 62eca256-dda7-4aec-a242-02580ecdf281
check_match(my_match)

# ╔═╡ 2a423e38-983d-4ed6-9af9-74784f25e298
solution(md"""
```julia
function my_match(pattern, fact, bindings)
	length(pattern) == length(fact) || return nothing
	bindings = copy(bindings)            # don't change what others still use
	for (p, f) in zip(pattern, fact)
		if !is_variable(p)
			p == f || return nothing
		elseif haskey(bindings, p)
			bindings[p] == f || return nothing
		else
			bindings[p] = f
		end
	end
	return bindings
end
```

`a || b` does `b` only if `a` is false. The predicate needs no case of its own, as it is a constant in the first place.
""")

# ╔═╡ 6086227a-c0b6-46aa-b628-c15d3f346e61
md"""
## 3. Match a whole rule

A rule can have several patterns. The engine takes one after the other, and carries the bindings along:
"""

# ╔═╡ 0d85db70-016a-4bf9-9d7f-843533139349
function match_all(patterns, facts, match_one)
	found = [Dict()]                     # one way to begin: nothing is known
	for pattern in patterns
		more = []
		for bindings in found, fact in facts
			new = match_one(pattern, fact, bindings)
			new === nothing || push!(more, new)
		end
		found = more
	end
	return found
end

# ╔═╡ dd2041c7-2049-49b9-85cd-11319487eeff
md"""
(You can give a function to another one. Here, `match_one` is a function such as yours. And a `for` with two parts goes through all pairs.)

Let us follow it with rule 2 of the family. At this moment, the engine knows the seven facts about parents, and two about ancestors: `ancestor(ben, gus)` and `ancestor(ann, fay)`.
"""

# ╔═╡ 444fd593-130a-48b7-b954-ef5938a32d0b
md"""
Each row is one match. The first pattern finds two facts. For each of them, the second pattern looks for a person whose parent is the one that we already know. This is the **join** of lesson 2, and now you see how it is done: with nothing but `my_match`, and bindings that are handed on.

## 4. Run a rule

In our engine, a rule can only add one fact. So a rule is three things: a name, its patterns, and the fact that it adds.
"""

# ╔═╡ 03ed2f0d-b5b6-4ada-8a03-6f06438cbf9b
rule_one = (
	name = :parents_are_ancestors,
	patterns = [
		(:parent, :_person, :_parent),
	],
	adds = (:ancestor, :_person, :_parent),
);

# ╔═╡ 4810fea5-6329-401d-87c5-75cc52cb8fe6
rule_two = (
	name = :ancestors_of_parents,
	patterns = [
		(:ancestor, :_parent, :_ancestor),
		(:parent, :_person, :_parent),
	],
	adds = (:ancestor, :_person, :_ancestor),
);

# ╔═╡ 26743c7e-760b-43f0-9d73-c05e0eaae55a
md"""
(These are **named tuples**. You get at a part with a dot: `rule_one.adds`.)

### Exercise 3: the `then` part

`adds` still has variables in it. Before the engine can add the fact, each variable has to be replaced by its value. From `(:ancestor, :_person, :_parent)` and the bindings of part 2, `my_fill` should make `(:ancestor, :emma, :clara)`.

Two things will help. `Tuple(x for x in adds)` makes a tuple from all the `x` in `adds`. And `get(bindings, x, other)` is the value of `x`, or `other` if `x` has none.
"""

# ╔═╡ 3e9d2ae4-137b-4f76-aa52-3ace320b42df
function my_fill(adds, bindings)
	return Tuple(x for x in adds)
end

# ╔═╡ 29bf587a-e4c8-4c70-abc4-5b0d306eebd2
check_fill(my_fill)

# ╔═╡ baa83ad9-4af6-43e0-b53d-c479a29b0cad
solution(md"""
```julia
function my_fill(adds, bindings)
	return Tuple(get(bindings, x, x) for x in adds)
end
```

If `x` has no value, it is a constant, and stays as it is.
""")

# ╔═╡ 709d45cf-f459-4d34-bef5-4ee35a85bf31
md"""
## 5. The main loop

Now put it together. `find_matches` gives everything that matches at the moment, as a list. Each item has a `rule` and its `bindings`. And `fill_in` is a function such as yours:
"""

# ╔═╡ 2fb02df2-a4bb-4742-9704-d2793ec112a3
function my_run(rules, facts, find_matches, fill_in)
	known = copy(facts)
	steps = []
	while length(steps) < 50                       # a brake, to be safe
		ready = find_matches(rules, known)         # match
		isempty(ready) && break
		step = first(ready)                        # choose
		new = fill_in(step.rule.adds, step.bindings)
		new in known || push!(known, new)          # run
		push!(steps, step)
	end
	return (; known, steps)
end

# ╔═╡ 38db008b-b317-4b16-8a13-aee2460a733c
md"""
**Predict first:** all three parts are there. What will this engine do with the family?
"""

# ╔═╡ f2a225d4-7ac5-4ff8-af0f-244b42facbf0
md"""
In the original version, it never gets any further than the first match. That match doesn't go away when it has run: `parent(emma, clara)` is still there, and still fits. So it is the first in the list again, and again.

In lesson 2, you read that a rule runs only once for the same facts. That isn't a law of nature. **The engine has to remember what it has done.**

### Exercise 4: remember

Change `my_run` above, so that each match runs only once. `steps` already has all those that have run. You can write `[m for m in list if condition]` for a list of only some items, and `m in steps` asks if `m` is one of them.
"""

# ╔═╡ f3fe4f8e-9ac1-470b-932b-cd5516f2c0e2
check_run(my_run)

# ╔═╡ 42af3549-ac60-4007-84f9-44bdc302afd0
solution(md"""
```julia
		ready = [m for m in find_matches(rules, known) if !(m in steps)]
```

It is one line. Everything else stays.
""")

# ╔═╡ da2775cd-d783-434d-aac8-9f270b6aab05
md"""
### Your engine

If exercises 2, 3 and 4 are done, this is an engine made of your own three functions. It runs the two rules on the family:
"""

# ╔═╡ 782f4170-9db2-4875-ae8d-6396e18856dd
md"""
## 6. Compared with Retiform

Here are both, step by step: our small engine, and Retiform with the same rules and facts:
"""

# ╔═╡ a1e7ba4e-ef1c-47c2-9693-84d3ad391ff7
md"""
The order is different, and the facts are the same. Our engine takes the **first** match in its list, so rule 1 is always served first. Retiform takes the **newest** one. Lesson 6 is about that choice.

| | Our engine | Retiform |
|:--|:--|:--|
| **Match** | all rules with all facts, in every round | keeps what it has found, and looks only at what has changed |
| **Choose** | the first in the list | by priorities, and by a strategy |
| **Run** | adds one fact | any Julia code, which can also remove facts |
| **Remember** | the rule and its bindings | the rule and its facts |

The last line makes a difference in a shop. There are 3 apples, so 10 are ordered. They arrive, 10 are sold, and there are 3 again. For Retiform, this `stock(apples, 3)` is a **new** fact, and it orders again. Our engine would see the same rule with the same bindings, and would never order apples again. As long as rules only add facts, that can't happen.

## 7. What it costs

Our engine works. But how much does it do for it? Let us count how often a pattern is matched with a fact, which is one call of `match_one`.

### Exercise 5: count the tries

Look at part 3 again. Rule 2 has two patterns, `ancestor(_parent, _ancestor)` and then `parent(_person, _parent)`. There are 9 facts: 7 about parents, and 2 about ancestors.

How often is `match_one` called, to match this rule once?
"""

# ╔═╡ 458e47b4-bef5-4ed7-8d26-c9c2fb3caec9
my_tries = missing

# ╔═╡ 956d26ee-b711-4a61-bb60-1d901292a348
check_tries(my_tries)

# ╔═╡ 6efd74a8-7ab8-44a3-9bc0-1e652b45d892
solution(md"""
```julia
my_tries = 27
```

The first pattern looks at all 9 facts, and 2 fit. For each of those two, the second pattern looks at all 9: 9 + 2 × 9.
""")

# ╔═╡ dff7d1e0-8147-483b-b0fb-eb4bfe36e966
md"""
If you swap the two patterns, the result is the same, but the work isn't. All 7 facts about parents fit the first pattern then, so it takes 9 + 7 × 9 = 72 tries.

And this is only one rule, in one round. In the next round, the engine has one fact more, and it starts again from the beginning. Here are families in which everybody has one parent, in one long line:
"""

# ╔═╡ ca43acdf-d660-4917-b49f-a7539d70ce9f
md"""
The numbers explode, and almost every one of those tries has been made before, with the same result. An engine that remembers them would save nearly all of the work. That is what **Rete** does, the method that Retiform has its name from. Lesson 8 is about it.

## 8. Three common mistakes

**One `Dict` for everybody.** Somebody leaves out the line with `copy` in `my_match`. Then all facts write into the same bindings. This is how many of the seven facts fit the pattern `parent(_person, _parent)`, with the copy and without:
"""

# ╔═╡ 6567b516-4b4b-4301-a378-5a7dfafb7ccf
md"""
Once Emma and Clara are in the `Dict`, nobody else fits. Strangely, the first fact is always right, which makes this hard to find.

**Mixing up "nothing found" and "nothing new".** The pattern `parent(emma, clara)` has no variables. If it fits, the bindings are an **empty** `Dict`. That is a success. Only `nothing` means that it doesn't fit, so ask for `=== nothing`, and not for `isempty`.

**Running everything that is ready.** Why choose only one, and not run the whole list? Because one rule can spoil it for another. There is one apple left, and both Ann and Ben want it. Here is the trace of Retiform:
"""

# ╔═╡ 99fefb0a-f429-4005-b34c-c9d62df321d0
md"""
Both are ready (`==>`) at the start. But when one of them has the apple, the other match is taken away (`<==`) before it can run. If the engine ran all that was ready, it would sell the same apple twice.

## Summary

- An engine repeats three things: match, choose and run. It stops when nothing is ready.
- To match, go through the pattern and the fact place by place. Constants have to be equal, and variables get a value or agree with the one that they have.
- The bindings of one pattern are handed on to the next. That makes the join.
- The engine has to remember what has run. Otherwise, the first match would run for ever.
- It runs only one match at a time, as that can change what else is ready.
- A simple engine does the same work again in each round.

## If you want more

1. Teach `my_match` about `:_`, which matches anything and gets no value.
2. Let a pattern contain a condition, such as `(:stock, :_item, n -> n < 5)`. (`n -> n < 5` is a function without a name. You can recognize one by `p isa Function`.)
3. In `my_run`, take the `last` match instead of the `first`. Does it still find all 14? Is the order now the one of Retiform?
4. Retiform's documentation has a small engine too, "A Simple Inference Engine". It forgets what has run. How do its rules cope with that?

**Next:** so far, rules can only ask for facts that are there. In lesson 4, they ask for what is missing: items that nobody supplies, and projects in which every task is done.
"""

# ╔═╡ 17e7c5ec-d69b-46ae-92cc-b2b5663d51c1
# The same rules for Retiform
family_rules = let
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

# ╔═╡ 4e9bd629-8c04-4173-be61-14fd90ef180e
# The third common mistake
last_apple = let
	rules = Ruleset()
	@facts (facts, rules) begin
		stock(apple, 1)
		wants(ann, apple)
		wants(ben, apple)
	end
	@rule (sell, rules) begin
		_wish = wants(_who, _item)
		_stock = stock(_item, 1)
	=>
		retract(_wish)
		retract(_stock)
		@posit has(_who, _item)
	end
	rules
end;

# ╔═╡ e904071d-5680-42a9-8415-42ec7a83f584
trace_text(run_rules(last_apple).trace)

# ╔═╡ 310f7d12-1a87-454c-8b1d-78335ef42b30
"The three things that an engine repeats, as a picture."
function show_rounds()
	box(x, name, what) = "<rect x='$x' y='20' width='170' height='54' rx='6' fill='#2f6fb5' fill-opacity='.15' stroke='#2f6fb5' stroke-width='1.5'/><text x='$(x + 85)' y='43' text-anchor='middle' font-weight='bold'>$name</text><text x='$(x + 85)' y='62' text-anchor='middle'>$what</text>"
	line(path) = "<path d='$path' fill='none' stroke='currentColor' stroke-opacity='.6' stroke-width='1.5'/>"
	head(points) = "<polygon points='$points' fill-opacity='.7'/>"
	HTML(Tools.open_chart(700, 130, "A circle of three boxes: match, choose, run, and back to match.") *
		box(20, "Match", "which facts fit?") * box(265, "Choose", "which one is next?") * box(510, "Run", "change the facts") *
		line("M190 47 H256") * head("265,47 256,43 256,51") * line("M435 47 H501") * head("510,47 501,43 501,51") *
		line("M595 74 V104 H105 V83") * head("105,74 101,83 109,83") * "<text x='350' y='122' text-anchor='middle'>the facts are different now, so look again</text></svg></div></figure>")
end

# ╔═╡ 706b17ef-52de-4177-9e5c-783f043f7197
show_rounds()

# ╔═╡ a2ff9ab2-1ff9-44f1-bb86-b84f2ecf09ea
"A fact or a pattern as in Retiform, on one line."
code(fact) = "`$(replace(pretty(fact), ' ' => '\u00a0'))`"

# ╔═╡ 5b5c2c4b-4729-4fba-835d-bc3dee8548a7
"The bindings after each pattern of a rule, with a row for each match."
function show_stages(patterns, facts)
	variables = unique(x for pattern in patterns for x in pattern if is_variable(x))
	rows = String[]
	for k in eachindex(patterns), (n, b) in enumerate(match_list(patterns[1:k], facts, match_one))
		push!(rows, "| $(n == 1 ? code(patterns[k]) : "") | $(join((haskey(b, v) ? "`$(b[v])`" : "" for v in variables), " | ")) |\n")
	end
	Markdown.parse("| After the pattern | $(join(("`$v`" for v in variables), " | ")) |\n|:--|$(":--|" ^ length(variables))\n" * join(rows))
end

# ╔═╡ 35bfdfac-4d3e-4221-9c75-bd6fef83c312
show_stages(rule_two.patterns, NINE_FACTS)

# ╔═╡ 1c3515f0-b33e-44d2-933d-b3c8bffd4422
"A function that finds all matches of some rules. It gives up after 200 rounds, in case that the loop has no brake."
function find_with(match)
	rounds = 0
	return function (rules, facts)
		(rounds += 1) > 200 && error("The loop doesn't stop.")
		[(; rule, bindings) for rule in rules for bindings in match_all(rule.patterns, facts, match)]
	end
end

# ╔═╡ 6711d8b5-983c-46b5-afff-d83157732f52
"The first steps of the learner's loop, with the lesson's own matching."
function show_run(run)
	result = try
		run([rule_one, rule_two], copy(family), find_with(match_one), fill_in)
	catch
		return Markdown.parse("It stopped with an error. The box below says more.")
	end
	result isa NamedTuple && haskey(result, :steps) || return Markdown.parse("It doesn't return its steps any more.")
	n = length(result.steps)
	rows = ["| $k | `$(s.rule.name)` | $(code(fill_in(s.rule.adds, s.bindings))) |\n" for (k, s) in enumerate(first(result.steps, 5))]
	n > 5 && push!(rows, "| … | | |\n")
	Markdown.parse("| | Rule | It adds |\n|--:|:--|:--|\n" * join(rows) * "\nThat makes **$n** steps, and **$(count(f -> first(f) === :ancestor, result.known))** of the 14 facts about ancestors.")
end

# ╔═╡ 4b49a951-684e-4934-adc3-c18c0e01a2b5
show_run(my_run)

# ╔═╡ 7bc503d4-0bf1-459e-8e71-518de62c332d
"How many of the 14 facts the engine from the learner's three functions finds."
function show_own_engine(match, fill, run)
	known = try
		run([rule_one, rule_two], copy(family), find_with(match), fill).known
	catch
		return Markdown.parse("It doesn't run yet. At least one of the three exercises still needs you.")
	end
	right = Set(f for f in run_engine([rule_one, rule_two], family).known if first(f) === :ancestor)
	found = length(intersect(right, known))
	wrong = count(f -> f isa Tuple && first(f) === :ancestor && !(f in right), known)
	Markdown.parse("It finds **$found of the 14** facts about ancestors" * (wrong > 0 ? ", and $wrong that isn't right" : "") *
		(found == 14 && wrong == 0 ? ". You have written an engine." : ". At least one of the three exercises still needs you."))
end

# ╔═╡ e617acbd-1800-48a5-9f9c-f40a575ff742
show_own_engine(my_match, my_fill, my_run)

# ╔═╡ c8265ea1-a3b0-4274-983c-3290249bcc1c
"The steps of the small engine and of Retiform, side by side."
function show_both()
	small = [code(fill_in(s.rule.adds, s.bindings)) for s in run_engine([rule_one, rule_two], family).steps]
	retiform = ["`$(replace(only(s.so), ' ' => '\u00a0'))`" for s in run_rules(family_rules).steps]
	Markdown.parse("| | Our engine adds | Retiform adds |\n|--:|:--|:--|\n" * join("| $k | $a | $b |\n" for (k, (a, b)) in enumerate(zip(small, retiform))))
end

# ╔═╡ 31a38987-1bc8-4796-bd7a-395cba936abd
show_both()

# ╔═╡ 3dc56a6b-db3c-4a4a-8307-11f8e900259b
"How often a pattern is matched with a fact, for longer and longer families."
function show_costs()
	dots(n) = replace(string(n), r"(?<=\d)(?=(\d{3})+$)" => ",")
	rows = map((4, 8, 16)) do n
		result = run_engine([rule_one, rule_two], people_in_a_row(n))
		"| $n | $(length(result.steps)) | $(dots(result.tries)) |\n"
	end
	Markdown.parse("| People | Facts about ancestors | Tries |\n|--:|--:|--:|\n" * join(rows))
end

# ╔═╡ f11f9b08-366b-4bc3-ba6f-d20f9160b9d4
show_costs()

# ╔═╡ 3b298be3-bdf1-419a-b36f-4d32ff963929
"How many facts fit if all of them share one Dict."
function show_sharing()
	fits(match) = (known = Dict(); count(f -> match((:parent, :_person, :_parent), f, known) !== nothing, family))
	function shared(pattern, fact, bindings)       # without the copy
		for (p, f) in zip(pattern, fact)
			is_variable(p) ? (get!(bindings, p, f) == f || return nothing) : (p == f || return nothing)
		end
		return bindings
	end
	Markdown.parse("| | Facts that fit |\n|:--|--:|\n| with `copy` | $(fits(match_one)) |\n| without | $(fits(shared)) |\n")
end

# ╔═╡ 43a35f45-b7a8-45f9-a7a5-c3ed063ba926
show_sharing()

# ╔═╡ Cell order:
# ╟─7996716b-c69c-4cb5-938a-0a1be668b905
# ╟─6f3149fe-fc3b-4087-9541-7bac204d0d14
# ╟─b26e61c1-6622-45c5-b32e-c344db5602f9
# ╟─706b17ef-52de-4177-9e5c-783f043f7197
# ╟─afba0d22-4a5c-44b1-a21e-db02ea3c23b0
# ╠═8176b292-b915-4394-97da-eb44da6e13ca
# ╟─b67b85be-dac5-452e-85c8-a186835525a4
# ╠═beca8a53-c1cc-4271-b1b5-7c2dc238fc76
# ╟─dbf922e9-71ae-4084-b913-809d7329349c
# ╠═d48cb10e-e491-4d38-bbfc-71104c98b525
# ╠═d83c906f-67cd-475d-a896-b574aed6ea2d
# ╟─ea07d0cf-7cf8-4ce5-9a22-1a56967ebbcd
# ╠═8172fc3c-d193-48a4-afc8-bf92f82948d3
# ╟─b53bc6da-ff35-4f12-b60d-ca3e12e1624f
# ╟─5f6ffe5f-acf1-4c96-981b-7176e98a26f6
# ╟─95c1616d-9b95-4c62-a2e2-83c7408a4569
# ╠═d5b106ac-8825-454d-8d0a-2d985e9f31ef
# ╟─62eca256-dda7-4aec-a242-02580ecdf281
# ╟─2a423e38-983d-4ed6-9af9-74784f25e298
# ╟─6086227a-c0b6-46aa-b628-c15d3f346e61
# ╠═0d85db70-016a-4bf9-9d7f-843533139349
# ╟─dd2041c7-2049-49b9-85cd-11319487eeff
# ╟─35bfdfac-4d3e-4221-9c75-bd6fef83c312
# ╟─444fd593-130a-48b7-b954-ef5938a32d0b
# ╠═03ed2f0d-b5b6-4ada-8a03-6f06438cbf9b
# ╠═4810fea5-6329-401d-87c5-75cc52cb8fe6
# ╟─26743c7e-760b-43f0-9d73-c05e0eaae55a
# ╠═3e9d2ae4-137b-4f76-aa52-3ace320b42df
# ╟─29bf587a-e4c8-4c70-abc4-5b0d306eebd2
# ╟─baa83ad9-4af6-43e0-b53d-c479a29b0cad
# ╟─709d45cf-f459-4d34-bef5-4ee35a85bf31
# ╠═2fb02df2-a4bb-4742-9704-d2793ec112a3
# ╟─38db008b-b317-4b16-8a13-aee2460a733c
# ╟─4b49a951-684e-4934-adc3-c18c0e01a2b5
# ╟─f2a225d4-7ac5-4ff8-af0f-244b42facbf0
# ╟─f3fe4f8e-9ac1-470b-932b-cd5516f2c0e2
# ╟─42af3549-ac60-4007-84f9-44bdc302afd0
# ╟─da2775cd-d783-434d-aac8-9f270b6aab05
# ╟─e617acbd-1800-48a5-9f9c-f40a575ff742
# ╟─782f4170-9db2-4875-ae8d-6396e18856dd
# ╟─31a38987-1bc8-4796-bd7a-395cba936abd
# ╟─a1e7ba4e-ef1c-47c2-9693-84d3ad391ff7
# ╠═458e47b4-bef5-4ed7-8d26-c9c2fb3caec9
# ╟─956d26ee-b711-4a61-bb60-1d901292a348
# ╟─6efd74a8-7ab8-44a3-9bc0-1e652b45d892
# ╟─dff7d1e0-8147-483b-b0fb-eb4bfe36e966
# ╟─f11f9b08-366b-4bc3-ba6f-d20f9160b9d4
# ╟─ca43acdf-d660-4917-b49f-a7539d70ce9f
# ╟─43a35f45-b7a8-45f9-a7a5-c3ed063ba926
# ╟─6567b516-4b4b-4301-a378-5a7dfafb7ccf
# ╟─e904071d-5680-42a9-8415-42ec7a83f584
# ╟─99fefb0a-f429-4005-b34c-c9d62df321d0
# ╟─9eacdd6b-3334-41dc-be7d-83ef6518d530
# ╟─17e7c5ec-d69b-46ae-92cc-b2b5663d51c1
# ╟─4e9bd629-8c04-4173-be61-14fd90ef180e
# ╟─310f7d12-1a87-454c-8b1d-78335ef42b30
# ╟─a2ff9ab2-1ff9-44f1-bb86-b84f2ecf09ea
# ╟─5b5c2c4b-4729-4fba-835d-bc3dee8548a7
# ╟─1c3515f0-b33e-44d2-933d-b3c8bffd4422
# ╟─6711d8b5-983c-46b5-afff-d83157732f52
# ╟─7bc503d4-0bf1-459e-8e71-518de62c332d
# ╟─c8265ea1-a3b0-4274-983c-3290249bcc1c
# ╟─3dc56a6b-db3c-4a4a-8307-11f8e900259b
# ╟─3b298be3-bdf1-419a-b36f-4d32ff963929
