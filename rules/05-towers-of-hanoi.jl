### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Taking control: the Towers of Hanoi"
#> description = "Lesson 5 of Rules with Retiform: facts that are goals, and rules that turn a big goal into smaller ones"

using Markdown
using InteractiveUtils

# ╔═╡ 99907c91-9d9e-49c4-918d-b4ae9981327a
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "05-checks.jl"))
	include(joinpath(@__DIR__, "05-playback.jl"))
	using .Tools, .Watch, .Checks, .Playback
end;

# ╔═╡ b5f51f1c-da6e-4619-a7f7-0e115e2e7fc8
md"""
# Taking control: the Towers of Hanoi

*Rules with Retiform, lesson 5 of 10. About an hour.*

So far, your rules have looked at what is true, and drawn conclusions. But some problems need a **plan**: to do one thing, you first have to do another. **How do rules do things in the right order, if nobody tells them when to run?**

The answer is surprisingly simple: what you want is a fact, too.

By the end you will be able to:

- use facts as goals;
- write rules that turn a goal into a smaller one;
- know when the problem is solved, and when the rules are only stuck.

**Before you start:** do lessons 1, 2 and 4. You need `@replace`, `retract` and `no`.
"""

# ╔═╡ e48fc0d1-aec7-4483-9b3e-f8a6be3de982
TableOfContents(title = "Lesson 5")

# ╔═╡ 5080a011-db5c-4706-9f30-e266be55d51b
md"""
## 1. The puzzle

There are three pegs, and some rings of different sizes. At the start, all rings are on the left peg, with the largest at the bottom. All of them should go to the right peg. There are two rules of the game:

- You may only move **one** ring at a time, and only the one at the top.
- A ring must never lie on a **smaller** one.

### Exercise 1: three rings by hand

Ring 1 is the smallest. Write your moves as a list of rings and the pegs where they go, such as `(1, :right)`. The picture shows what you have done so far. Try to find the shortest way.
"""

# ╔═╡ 444d8953-6c1a-413c-9e26-772fdf441c5a
my_moves = [(1, :right)]

# ╔═╡ acfbf97a-4642-4bab-87ef-7ca6085b7b1d
show_moves(my_moves)

# ╔═╡ 739a45cd-8295-4add-bcd5-8e9c3e0fa865
check_moves(my_moves)

# ╔═╡ aebefed0-8d2d-44b0-add5-582fd796d3d2
solution(md"""
```julia
my_moves = [(1, :right), (2, :middle), (1, :middle), (3, :right),
            (1, :left), (2, :right), (1, :right)]
```
""")

# ╔═╡ 85157cc0-cfde-47b4-b9b0-e2c772523600
md"""
How did you do it? If you just tried things, that was fine for three rings. With six, you would be lost. And a rule that just moves something gets lost even with three.

## 2. Without a plan

The facts of the puzzle are easy: `peg(left)` for each peg, and `ring(1, left)` for each ring. And this rule knows everything about what is **allowed**:

```julia
@rule (any_move, rules) begin
	_ring = ring(_size, _from)
	peg(_to != _from)
	no(ring(_smaller < _size, _from))      # nothing on top of it
	no(ring(_smaller < _size, _to))        # nothing smaller where it goes
=>
	@replace(_ring, ring(_size, _to))
end
```

**Predict first:** what will the engine do with three rings?
"""

# ╔═╡ 9c153f02-d84c-4c75-a396-cf41a79019d0
md"""
Ring 1 goes to and fro, for ever. Every move is allowed, and none of them leads anywhere. The rule knows the game, but not what we **want**.

## 3. A goal is a fact

So let us write down what we want. The fact `move(3, left, right)` shall mean: *ring 3 should go from left to right*. It isn't a move. It is a wish, and the engine keeps it like any other fact.

Usually, something is in the way. Then you make the goal smaller:

> Find the **largest** ring that is in the way. Its new goal is the peg that the big goal doesn't need.

A ring is in the way if it is smaller, and is on one of the two pegs that the goal is about.

### Exercise 2: follow the goals

All three rings are on the left. The first goal is ring 3 to the right. Go on until you come to a goal that you can reach **at once**. Write the goals as a ring and the peg where it should go.
"""

# ╔═╡ 1db81814-6d10-4c4e-b08d-9bf60480c8f2
my_goals = [(3, :right)]

# ╔═╡ 7d741b03-34ca-4ae0-ade0-a5a6786d5e15
check_goals(my_goals)

# ╔═╡ b0ca961e-821a-47c6-ad53-1b1328402a4a
solution(md"""
```julia
my_goals = [(3, :right), (2, :middle), (1, :right)]
```

Ring 2 is in the way of ring 3, and has to go to the middle. But then ring 1 is in the way of ring 2, which goes from left to the middle. So ring 1 has to go to the right.
""")

# ╔═╡ 91553e13-f79f-4b20-91f8-d526d423d26b
md"""
## 4. Three rules

That is the whole plan, and it takes three rules.

**The first one sets a goal if there is none.** It takes the largest ring that isn't on the right yet:

```julia
@rule (set_goal, rules) begin
	no(move(__))
	ring(_size, _from != :right)
	no(ring(_bigger > _size, _peg != :right))
=>
	@posit move(_size, _from, right)
end
```

`__` stands for all the arguments that are left, however many. So `no(move(__))` means: there is no goal at all.

**The second one reaches a goal**, if nothing is in the way. That one is yours.

### Exercise 3: move the ring

Write the rule. The goal is a fact `move(_size, _from, _to)`. If no smaller ring is on either of the two pegs, then the ring moves, and the goal is done.
"""

# ╔═╡ f1eec913-dcb0-46d0-87b9-a8a4a2f82f62
my_move_ring = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ 2c51d8ec-b44e-44a5-9b1c-8ea887e04cab
check_move_ring(my_move_ring)

# ╔═╡ 22a55712-5ce7-46d4-9358-b4a10d69fba0
solution(md"""
```julia
	@rule (move_ring, rules) begin
		_goal = move(_size, _from, _to)
		_ring = ring(_size, _from)
		no(ring(_smaller < _size, _from))
		no(ring(_smaller < _size, _to))
	=>
		retract(_goal)
		@replace(_ring, ring(_size, _to))
	end
```

The two lines with `no` are the ones from part 2. What is new is the goal: the rule now waits until somebody **wants** the move. And as the goal is done, it is removed.
""")

# ╔═╡ 76817269-7d1e-4b56-b3bb-665129537651
md"""
**The third one makes a goal smaller**, if something is in the way. This is the hardest rule of this course, so read it slowly:

```julia
@rule (smaller_goal, rules) begin
	_goal = move(_size, _from, _to)
	peg(_other:(_other != _from && _other != _to))
	ring(_small < _size, _peg != _other)
	no(ring(_between:(_small < _between < _size), _any != _other))
=>
	@replace(_goal, move(_small, _peg, _other))
end
```

| Line | What it says |
|:--|:--|
| `_goal = …` | There is a goal. |
| `peg(…)` | `_other` is the third peg, which the goal doesn't need. |
| `ring(…)` | A smaller ring isn't there. So it is in the way. |
| `no(…)` | No ring between the two sizes is in the way. So it is the largest one. |
| `@replace` | Forget the old goal, and take the new one. |

(`_other:(…)` is the long form of a constraint. You need it if the condition is more than one comparison. `&&` means *and*.)

Here are the three rules with **two** rings. Instead of your `move_ring`, this uses the lesson's own:
"""

# ╔═╡ 5c24e0a3-ae7d-40c0-9094-b3680af39e20
md"""
Look at what happens to the big goal. In step 2, it is **forgotten**, and replaced by a smaller one. After step 3, the small goal has been reached, and there is no goal at all. So in step 4, the first rule sets the big one again, and this time nothing is in the way.

In most languages, you would solve this with a function that calls itself, and a stack would remember the big goals. Here, nobody has to remember anything. The rules look at the rings, and see again what has to be done.

### Watch it

The text above the pegs says which rule is running, and what the goal is:
"""

# ╔═╡ 8c4a6841-e213-4bed-80d6-f25f6912b6a1
md"""
And this is what **your** rule does with three rings, together with the other two:
"""

# ╔═╡ 5759e171-4b07-45ae-8fe7-d41a410b95d3
md"""
## 5. Solved, or only stuck?

When all rings are on the right, `set_goal` doesn't find any ring for a new goal. So nothing is ready, and the engine stops. But that only means that no rule can go on. It could also be stuck. If you need to know that the problem is solved, write a rule for it:

```julia
@rule (solved, rules, priority = 100) begin
	all(ring(_, right))
=>
	println("Solved")
	succeed()
end
```

`succeed()` stops the engine at once, and `start_inference()` then returns `true`. There is also `fail()`, for `false`. If the engine stops because nothing is ready, you get `nothing`. The `priority` makes sure that this rule runs before any other. Lesson 6 is about that.

## 6. To another peg

### Exercise 4: a goal for the whole tower

Our tower can only go to the right, as `right` is written into `set_goal` three times. Make the peg a fact as well: with `target(middle)`, the tower should go to the middle. Get the peg from that fact.
"""

# ╔═╡ 90386906-5da4-436c-9a8b-33519df7fe60
my_set_goal = let
	rules = Ruleset()
	@rule (set_goal, rules) begin
		no(move(__))
		ring(_size, _from != :right)
		no(ring(_bigger > _size, _peg != :right))
	=>
		@posit move(_size, _from, right)
	end
	rules
end;

# ╔═╡ 1f8bcfc6-916f-48b3-863d-4fe35d7a7d0d
check_target(my_set_goal)

# ╔═╡ ad83b32d-25b0-4f06-b9fe-e65163d6ff73
solution(md"""
```julia
	@rule (set_goal, rules) begin
		target(_target)
		no(move(__))
		ring(_size, _from != _target)
		no(ring(_bigger > _size, _peg != _target))
	=>
		@posit move(_size, _from, _target)
	end
```

`target(_target)` has to come first, as the patterns below use its value. And where `:right` was Julia, in the constraints, `_target` needs no colon.
""")

# ╔═╡ f094cdda-7289-4f60-b53c-bd9e0a64770e
md"""
With `target(middle)` and three rings, your rule leads to these moves:
"""

# ╔═╡ c3074c97-8ab8-4cfb-8fe0-81bca7b3f91a
md"""
## 7. How many moves?

Let us count, with the three rules and longer and longer towers:
"""

# ╔═╡ 3b561e8d-b343-4665-8ff5-a54ea1947c99
md"""
### Exercise 5: find the pattern

Write a function that gives the number of moves for `n` rings. To find it, think of the largest ring. It moves once. What has to happen with the tower above it before that, and after it?

(In Julia, `2^3` is 2 · 2 · 2. And `condition ? a : b` is `a` if the condition is true, and `b` if not.)
"""

# ╔═╡ feb6a1e6-ddfb-43d3-baa5-89730e1157df
function my_count(n)
	return missing
end

# ╔═╡ 986021bb-41ea-4dcd-b506-ecd46084f0cb
check_count(my_count)

# ╔═╡ 34ee9b71-f30b-4207-bf24-2c2afe02311b
solution(md"""
```julia
function my_count(n)
	return 2^n - 1
end
```

The tower above the largest ring has to move out of the way, and back on top of it later. So the number doubles, and the move of the largest ring is one more. You can also write just that: `n == 1 ? 1 : 2my_count(n - 1) + 1`.
""")

# ╔═╡ efb967c6-697c-44e9-8623-194f622c15c6
md"""
In an old story, monks move a tower with 64 rings, one each second. When they are done, the world ends. It will take them about 585 billion years.

## 8. Three common mistakes

**Leaving the goal when it is done.** Somebody forgets `retract(_goal)` in `move_ring`:
"""

# ╔═╡ a13a30b6-b35e-4a5d-9ab5-293c9a7a1ea1
md"""
The engine stops, and there is no error. But it is stuck: the old goal can't be reached any more, and `set_goal` waits until there is none. If rules with goals stop too early, look at which goal is left.

**Not choosing one of several.** Somebody leaves out the last line with `no` in `smaller_goal`. Then *any* ring in the way will do, and not only the largest:
"""

# ╔═╡ affa90a7-7aca-4fed-95cf-8a63936992d3
md"""
Every single goal looks sensible, but together they go in circles. If a goal can become smaller in several ways, the rule has to say which one is right.

**Forgetting the colon in a constraint.** In a pattern, `right` is a name. But `_from != right` is Julia, which looks for a variable called `right`. This time you get an error, a `ConstraintError` that says `right` is not defined. Write `_from != :right`.

## Summary

- A goal is a fact that says what you want. Rules set it, make it smaller, and reach it.
- To control the order, don't say "first this, then that". Say what has to be **true** before a rule may run.
- A goal that has been reached has to be removed.
- If a small goal is done, the rules find the next one by looking at the facts again.
- An engine that stops isn't always done. `succeed()` and `fail()` say which it is.
- What may change, such as the target, should be a fact, and not be written into a rule.

## If you want more

1. Start with the rings on different pegs, for example ring 1 in the middle. Do the rules still work? Why?
2. Add a second tower, or a fourth peg. Which rules would you have to change?
3. Solve the puzzle with a function that calls itself. Which version is easier to understand, and which is easier to change?

**Next:** several rules can be ready at once, and somebody has to choose. In lesson 6, you find out how the engine does that, with a game that children play in school.
"""

# ╔═╡ 726a1bb1-3b12-4d37-827c-f0b58c4840c2
# The lesson's own copies of the rules
set_goal = let
	rules = Ruleset()
	@rule (set_goal, rules) begin
		no(move(__))
		ring(_size, _from != :right)
		no(ring(_bigger > _size, _peg != :right))
	=>
		@posit move(_size, _from, right)
	end
	rules
end;

# ╔═╡ 3971252a-7720-4a2a-9145-cf3e92a9b487
# The rule of exercise 3
move_ring = let
	rules = Ruleset()
	@rule (move_ring, rules) begin
		_goal = move(_size, _from, _to)
		_ring = ring(_size, _from)
		no(ring(_smaller < _size, _from))
		no(ring(_smaller < _size, _to))
	=>
		retract(_goal)
		@replace(_ring, ring(_size, _to))
	end
	rules
end;

# ╔═╡ 76d1071b-27d0-47ad-8683-d9de72bc5688
# The one that makes a goal smaller
smaller_goal = let
	rules = Ruleset()
	@rule (smaller_goal, rules) begin
		_goal = move(_size, _from, _to)
		peg(_other:(_other != _from && _other != _to))
		ring(_small < _size, _peg != _other)
		no(ring(_between:(_small < _between < _size), _any != _other))
	=>
		@replace(_goal, move(_small, _peg, _other))
	end
	rules
end;

# ╔═╡ 3267ddcd-b187-4f9a-9c27-a11361ae11f4
playback([n => run_rules(tower(n), set_goal, move_ring, smaller_goal).steps for n in (3, 4)])

# ╔═╡ f60787cf-e6fa-419d-be20-9975468d77e8
# The rule of part 2, without a plan
any_move = let
	rules = Ruleset()
	@rule (any_move, rules) begin
		_ring = ring(_size, _from)
		peg(_to != _from)
		no(ring(_smaller < _size, _from))
		no(ring(_smaller < _size, _to))
	=>
		@replace(_ring, ring(_size, _to))
	end
	rules
end;

# ╔═╡ 63556197-4d66-4c82-80fe-cdfeb532ecbf
# The first common mistake
forgets_to_remove = let
	rules = Ruleset()
	@rule (set_goal, rules) begin
		no(move(__))
		ring(_size, _from != :right)
		no(ring(_bigger > _size, _peg != :right))
	=>
		@posit move(_size, _from, right)
	end
	@rule (move_ring, rules) begin
		_goal = move(_size, _from, _to)
		_ring = ring(_size, _from)
		no(ring(_smaller < _size, _from))
		no(ring(_smaller < _size, _to))
	=>
		@replace(_ring, ring(_size, _to))
	end
	@rule (smaller_goal, rules) begin
		_goal = move(_size, _from, _to)
		peg(_other:(_other != _from && _other != _to))
		ring(_small < _size, _peg != _other)
		no(ring(_between:(_small < _between < _size), _any != _other))
	=>
		@replace(_goal, move(_small, _peg, _other))
	end
	rules
end;

# ╔═╡ 0a0b0cd0-4c9b-4048-917f-dafb0bcd476d
# The second one
takes_any = let
	rules = Ruleset()
	@rule (set_goal, rules) begin
		no(move(__))
		ring(_size, _from != :right)
		no(ring(_bigger > _size, _peg != :right))
	=>
		@posit move(_size, _from, right)
	end
	@rule (move_ring, rules) begin
		_goal = move(_size, _from, _to)
		_ring = ring(_size, _from)
		no(ring(_smaller < _size, _from))
		no(ring(_smaller < _size, _to))
	=>
		retract(_goal)
		@replace(_ring, ring(_size, _to))
	end
	@rule (smaller_goal, rules) begin
		_goal = move(_size, _from, _to)
		peg(_other:(_other != _from && _other != _to))
		ring(_small < _size, _peg != _other)
	=>
		@replace(_goal, move(_small, _peg, _other))
	end
	rules
end;

# ╔═╡ d33428e4-857d-47ce-93e1-092290a42e53
"What the engine does with some rules, step by step. If they don't stop, only the first steps."
function show_steps(rulesets...; most = 20)
	steps_table(first(run_rules(rulesets...; limit = 200).steps, most))
end

# ╔═╡ d56dfa5f-43c5-4340-bc25-9874d351ae5a
show_steps(tower(3), any_move; most = 6)

# ╔═╡ 680f6e7b-1891-4145-ba1d-d681a1816514
show_steps(tower(2), set_goal, move_ring, smaller_goal)

# ╔═╡ c38c28c2-7ea0-46fe-92d2-847b183abcfd
"The moves of some rules with three rings, or what is wrong."
function moves_or_problem(rulesets...; target = :right)
	all(r -> r isa Ruleset, rulesets) || return nothing, "There are no rules to run yet."
	result = try
		run_rules(tower(3; target), rulesets...; limit = 200)
	catch
		return nothing, "The rules stopped with an error. The box above says more."
	end
	moves = moves_of(result.steps)
	result.finished || return nothing, "The rules don't stop. After 200 steps, they have made $(length(moves)) moves."
	there = count(f -> f.predicate === :ring && f.arguments[2] === target, result.facts)
	there == 3 || return nothing, "The rules stop after **$(length(moves))** moves, and **$there** of the 3 rings are where they should be."
	return moves, "Solved, in **$(length(moves))** moves:"
end

# ╔═╡ 89188694-9cd5-4852-95b7-23402b083bf9
"The tower that the learner's rule of exercise 3 moves."
function show_own_tower(rules)
	moves, text = moves_or_problem(set_goal, rules, smaller_goal)
	moves === nothing ? Markdown.parse(text) : Markdown.parse(text * " " * join(("ring $r to $p" for (r, p) in moves), ", ") * ".")
end

# ╔═╡ 7a4c706d-2978-47fd-ad71-46cc3a36d9ca
show_own_tower(my_move_ring)

# ╔═╡ 9b25a893-5d88-467f-bf94-7213976f9e78
"The tower that goes to the middle, with the learner's rule of exercise 4."
function show_own_target(rules)
	moves, text = moves_or_problem(rules, move_ring, smaller_goal; target = :middle)
	moves === nothing ? Markdown.parse(text) : show_moves(moves)
end

# ╔═╡ dd5ca24f-43e8-4923-a69d-4a74acf690f5
show_own_target(my_set_goal)

# ╔═╡ b82edbe8-9ecb-4772-af94-5697128547f6
"How rules with a mistake end."
function show_end(rules)
	result = run_rules(tower(3), rules; limit = 200)
	moves = length(moves_of(result.steps))
	result.finished || return Markdown.parse("After **200** steps and $moves moves, the rules are still busy, and the tower isn't there.")
	code(f) = "`$(replace(string(f), ' ' => '\u00a0'))`"
	Markdown.parse("The engine stops after **$moves** $(moves == 1 ? "move" : "moves"). These facts are left: " *
		join((code(f) for f in sort(result.facts; by = string) if f.predicate in (:ring, :move)), ", ", " and "))
end

# ╔═╡ 86fec73b-f1fa-4d3b-80f0-5193572e854f
show_end(forgets_to_remove)

# ╔═╡ 123253a3-ac20-4e75-9b08-7e6e317ec79f
show_end(takes_any)

# ╔═╡ e4295dd7-2a09-4e60-8a1f-798a92b0e744
"The number of moves for towers of 1 to 4 rings."
function show_counts()
	moves = [length(moves_of(run_rules(tower(n), set_goal, move_ring, smaller_goal).steps)) for n in 1:4]
	Markdown.parse("| Rings |" * join(" $n |" for n in 1:4) * "\n|:--|" * "--:|"^4 * "\n| **Moves** |" * join(" $m |" for m in moves))
end

# ╔═╡ 9b6a4525-361f-4019-816f-3d496ed262f7
show_counts()

# ╔═╡ Cell order:
# ╟─b5f51f1c-da6e-4619-a7f7-0e115e2e7fc8
# ╟─e48fc0d1-aec7-4483-9b3e-f8a6be3de982
# ╟─5080a011-db5c-4706-9f30-e266be55d51b
# ╠═444d8953-6c1a-413c-9e26-772fdf441c5a
# ╟─acfbf97a-4642-4bab-87ef-7ca6085b7b1d
# ╟─739a45cd-8295-4add-bcd5-8e9c3e0fa865
# ╟─aebefed0-8d2d-44b0-add5-582fd796d3d2
# ╟─85157cc0-cfde-47b4-b9b0-e2c772523600
# ╟─d56dfa5f-43c5-4340-bc25-9874d351ae5a
# ╟─9c153f02-d84c-4c75-a396-cf41a79019d0
# ╠═1db81814-6d10-4c4e-b08d-9bf60480c8f2
# ╟─7d741b03-34ca-4ae0-ade0-a5a6786d5e15
# ╟─b0ca961e-821a-47c6-ad53-1b1328402a4a
# ╟─91553e13-f79f-4b20-91f8-d526d423d26b
# ╠═f1eec913-dcb0-46d0-87b9-a8a4a2f82f62
# ╟─2c51d8ec-b44e-44a5-9b1c-8ea887e04cab
# ╟─22a55712-5ce7-46d4-9358-b4a10d69fba0
# ╟─76817269-7d1e-4b56-b3bb-665129537651
# ╟─680f6e7b-1891-4145-ba1d-d681a1816514
# ╟─5c24e0a3-ae7d-40c0-9094-b3680af39e20
# ╟─3267ddcd-b187-4f9a-9c27-a11361ae11f4
# ╟─8c4a6841-e213-4bed-80d6-f25f6912b6a1
# ╟─7a4c706d-2978-47fd-ad71-46cc3a36d9ca
# ╟─5759e171-4b07-45ae-8fe7-d41a410b95d3
# ╠═90386906-5da4-436c-9a8b-33519df7fe60
# ╟─1f8bcfc6-916f-48b3-863d-4fe35d7a7d0d
# ╟─ad83b32d-25b0-4f06-b9fe-e65163d6ff73
# ╟─f094cdda-7289-4f60-b53c-bd9e0a64770e
# ╟─dd5ca24f-43e8-4923-a69d-4a74acf690f5
# ╟─c3074c97-8ab8-4cfb-8fe0-81bca7b3f91a
# ╟─9b6a4525-361f-4019-816f-3d496ed262f7
# ╟─3b561e8d-b343-4665-8ff5-a54ea1947c99
# ╠═feb6a1e6-ddfb-43d3-baa5-89730e1157df
# ╟─986021bb-41ea-4dcd-b506-ecd46084f0cb
# ╟─34ee9b71-f30b-4207-bf24-2c2afe02311b
# ╟─efb967c6-697c-44e9-8623-194f622c15c6
# ╟─86fec73b-f1fa-4d3b-80f0-5193572e854f
# ╟─a13a30b6-b35e-4a5d-9ab5-293c9a7a1ea1
# ╟─123253a3-ac20-4e75-9b08-7e6e317ec79f
# ╟─affa90a7-7aca-4fed-95cf-8a63936992d3
# ╟─99907c91-9d9e-49c4-918d-b4ae9981327a
# ╟─726a1bb1-3b12-4d37-827c-f0b58c4840c2
# ╟─3971252a-7720-4a2a-9145-cf3e92a9b487
# ╟─76d1071b-27d0-47ad-8683-d9de72bc5688
# ╟─f60787cf-e6fa-419d-be20-9975468d77e8
# ╟─63556197-4d66-4c82-80fe-cdfeb532ecbf
# ╟─0a0b0cd0-4c9b-4048-917f-dafb0bcd476d
# ╟─d33428e4-857d-47ce-93e1-092290a42e53
# ╟─c38c28c2-7ea0-46fe-92d2-847b183abcfd
# ╟─89188694-9cd5-4852-95b7-23402b083bf9
# ╟─9b25a893-5d88-467f-bf94-7213976f9e78
# ╟─b82edbe8-9ecb-4772-af94-5697128547f6
# ╟─e4295dd7-2a09-4e60-8a1f-798a92b0e744
