### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Which rule runs next?"
#> description = "Lesson 6 of Rules with Retiform: several rules are ready at once, and strategies, priorities or more exact rules decide"

using Markdown
using InteractiveUtils

# ╔═╡ f8627b6a-6022-4872-98d1-f1485a3784ac
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "06-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ 6272bb68-9c4c-4336-bf8c-df7805c840ff
md"""
# Which rule runs next?

*Rules with Retiform, lesson 6 of 10. About an hour.*

You write rules, and the engine decides when they run. That is fine as long as only one is ready. But often there are several. **Which one goes first, and what can you do if it is the wrong one?**

By the end you will be able to:

- say which rules are ready, and which of them runs;
- choose a strategy, and know what it can't do for you;
- use priorities, and know when a more exact rule is better.

**Before you start:** do lessons 1, 2 and 5. You need `@replace`, constraints such as `_n:(…)`, and facts that control what happens.
"""

# ╔═╡ 50b34456-d9e6-4545-b047-45166f761cc0
TableOfContents(title = "Lesson 6")

# ╔═╡ 0e643238-6e5a-485c-87e4-69b41c4504d1
md"""
## 1. A game with four rules

In the game *Fizz Buzz*, children count in turn. But instead of a number that can be divided by 3, you say "fizz". Instead of one that can be divided by 5, you say "buzz". And if it can be divided by both, you say "fizzbuzz".

The fact `turn(1)` says which number is next. This is the rule for a plain number. It says the number, and passes the turn on:

```julia
@rule (number, rules) begin
	_turn = turn(_n)
=>
	@posit said(_n, _n)
	@replace(_turn, turn($(_n + 1)))
end
```

And this is the one for "fizz". In Julia, `_n % 3` is what is left over when you divide by 3:

```julia
@rule (fizz, rules) begin
	_turn = turn(_n:(_n % 3 == 0))
=>
	@posit said(_n, fizz)
	@replace(_turn, turn($(_n + 1)))
end
```

`buzz` has `_n % 5 == 0`, and `fizzbuzz` has both, with `&&` between them. Apart from that, they are the same. A fifth rule, `stop`, ends the game after 20. We come to it in part 5.

Here is the game:
"""

# ╔═╡ 986fc595-5da8-42b9-b4b3-d1d910710e8f
md"""
### Exercise 1: who is ready?

A rule is **ready** if its patterns match some facts. It doesn't matter if it is the one that we want. Which of the four rules are ready when the fact is `turn(15)`? One is there already.
"""

# ╔═╡ 68643c22-4783-4a82-93ce-2a25305dc88d
my_ready = [:number]

# ╔═╡ a2f73c6c-f568-4cdf-8105-d1d56875171b
check_ready(my_ready)

# ╔═╡ 7a79cff9-de75-4ab8-aaf7-358936cd6dd2
solution(md"""
```julia
my_ready = [:number, :fizz, :buzz, :fizzbuzz]
```

15 can be divided by 3 and by 5, so the last three are ready. And `number` takes any number at all.
""")

# ╔═╡ 1d5f8bc7-d720-4416-9e5f-03cdea2959cf
md"""
## 2. The agenda

The rules that are ready wait in a list, the **agenda**. The engine takes one, runs it, and looks at the agenda again. This is what was on it during a part of the game:
"""

# ╔═╡ 9d14399b-0bd2-4e63-bd5c-5e6bdc0a649c
md"""
Four rules were ready at 15, but only one of them spoke. Why not all four? Because the first one **removed** `turn(15)`. The others were waiting because of that fact, so they were taken off the agenda. Whoever comes first wins, and that makes the order so important.

And why did `fizzbuzz` come first? Nobody has told the engine that it should. Look at the table again: it always took the rule at the **end** of the list, which is the newest.

**Predict first:** these are the same four rules. The only difference is that they were written in the opposite order, with `fizzbuzz` at the top and `number` at the bottom. What will they say?
"""

# ╔═╡ 491282a5-f43a-4944-bf78-18cfddac6738
md"""
No fizz, and no buzz. Every rule is right, and the game is wrong. The first version only worked **by luck**: because of the order in which somebody had typed the rules.

That is a nasty kind of bug. Nothing stops with an error, and it can appear when you just tidy up a file.

## 3. Newest or oldest first

How the engine chooses is called its **strategy**. If you don't choose one, it is `:depth`: the rule that became ready last goes first. With `:breadth`, it is the one that has been waiting longest.

The names come from searching a tree. These are folders on a computer, and one rule that visits them:
"""

# ╔═╡ de16d2d8-b41d-487a-9849-814c75cb867b
show_folders()

# ╔═╡ d71e34ca-a108-4342-866b-367254059208
md"""
```julia
@rule (visit, rules) begin
	visited(_folder)
	inside(_other, _folder)
=>
	@posit visited(_other)
end
```

You choose the strategy before the engine starts:

```julia
@inference begin
	set_inference_strategy!(:depth)
	activate(folders)
	activate(visit)
	start_inference()
end
```

The numbers show in which order the folders are visited with `:depth`:
"""

# ╔═╡ 2e08eb07-6f83-4478-83c4-894ef3c6f42f
show_visits(:depth)

# ╔═╡ ef1c0e9c-b919-42d4-9ff9-7fcf3bad5f13
md"""
When `work` has been visited, `letters` and `taxes` become ready. They are newer than `music`, which has been waiting since the start. So the engine goes down to the bottom first, and looks at the other half only then.

### Exercise 2: the oldest first

In which order does `:breadth` visit them? Of two folders in the same place, the left one is ready first.
"""

# ╔═╡ f4d233d4-6abe-41ac-9dca-cfe73c068da0
my_visits = [:home]

# ╔═╡ 21403eca-642d-4020-a57b-e388ebe632fb
check_visits(my_visits)

# ╔═╡ c8af50a8-47ba-45da-8171-26f124ec7318
solution(md"""
```julia
my_visits = [:home, :music, :work, :jazz, :rock, :letters, :taxes]
```

`music` and `work` have been waiting longest. The folders inside them have to queue up behind. So it goes level by level.
""")

# ╔═╡ ddbaeb68-5c80-4525-a59b-98bd22602818
md"""
Both strategies visit all folders. So here the order only matters if you want to find something quickly, or want the result in some order. **If rules only add facts, the strategy doesn't change what is true at the end.** It matters when one rule takes away what another one is waiting for.

(That is so for rules without `no`. A rule with `no` can also run too early, as you have seen in lesson 4.)

## 4. All the strategies

There are six of them:

| Strategy | Goes first |
|:--|:--|
| `:depth` | the newest (this is the one you get if you don't choose) |
| `:breadth` | the oldest |
| `:order` | the rule that was defined first |
| `:complexity` | the rule that asks for most |
| `:simplicity` | the rule that asks for least |
| `:random` | any of them |

`:complexity` sounds like what we need: `fizzbuzz` asks for more than `fizz`, and `fizz` asks for more than `number`. **Predict first:** which strategies play the game well, with the rules in the *opposite* order?
"""

# ╔═╡ d6cc135d-1f0b-4c00-a9c1-ed2a0cc301d8
md"""
Three of them do. But `:breadth` and `:order` only do so because of the order of the rules. With the first version, they fail:
"""

# ╔═╡ ffb56b79-7823-497b-9848-2a591c531b06
md"""
Only `:complexity` is right both times. So is it the answer?

### Exercise 3: how much does a rule ask for?

The engine doesn't understand your rules. It just counts. For each rule, it adds up

- the patterns,
- the different variables,
- the comparisons, such as `==` or `<`, and each `&&` and `||`.

For `number`, that is **3**: one pattern, no comparison, and the two variables `_turn` and `_n`.

Now somebody makes `fizzbuzz` shorter, and writes `_turn = turn(_n:(_n % 15 == 0))`. That is the same condition, as only the numbers that can be divided by 15 can be divided by both 3 and 5. What does the engine count for `fizz`, and for this new `fizzbuzz`?
"""

# ╔═╡ 01a7f8a1-6cee-4225-af8c-96284673cbf3
my_counts = (fizz = missing, fizzbuzz = missing)

# ╔═╡ ee35421a-3fe7-486d-9d84-674de7c08f5e
check_counts(my_counts)

# ╔═╡ 57f5adeb-8e53-4dc8-b47b-8ab870821267
solution(md"""
```julia
my_counts = (fizz = 4, fizzbuzz = 4)
```

Both have one pattern, two variables, and one comparison. `%` isn't a comparison, so it doesn't count.
""")

# ╔═╡ ae7045e4-8368-4e2f-a89b-5fb6da365860
md"""
It's a tie. In a tie, the rule that became ready first goes first. This is the game with the shorter `fizzbuzz`, and with `:complexity`:
"""

# ╔═╡ 234d43af-632c-468c-9eb9-deb54646d0c9
md"""
Look at 15. We made a rule shorter, and didn't change what it means, and the game broke. So `:complexity` is a guess, often a good one. But don't let your program depend on it.

## 5. Priorities

If one rule **must** go before another, say so. A rule can have a **priority**:

```julia
@rule (name, rules, priority = 10) begin
```

- The highest number goes first.
- Without one, a rule has priority 0. Negative numbers are allowed.
- The strategy only decides between rules with the **same** priority.

The rule that ends our game has one, too:

```julia
@rule (stop, rules, priority = 100) begin
	_turn = turn(_n > 20)
=>
	retract(_turn)
end
```

At `turn(21)`, several rules are ready, and this one has to win, whatever the strategy is.

### Exercise 4: repair it with priorities

These are the rules in the order that didn't work. Give them priorities, so that the game is right with **every** strategy. Don't change anything else.
"""

# ╔═╡ 08c9b1d4-a0c7-4611-9f49-cdb349e746fe
my_priorities = let
	rules = Ruleset()
	@rule (fizzbuzz, rules) begin
		_turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))
	=>
		@posit said(_n, fizzbuzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (buzz, rules) begin
		_turn = turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizz, rules) begin
		_turn = turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (number, rules) begin
		_turn = turn(_n)
	=>
		@posit said(_n, _n)
		@replace(_turn, turn($(_n + 1)))
	end
	rules
end;

# ╔═╡ 0bd9e235-7e37-43d1-9efd-8785a624528f
check_priorities(my_priorities)

# ╔═╡ 02a3014a-53d5-42e9-b5da-f633f6d064b0
solution(md"""
```julia
my_priorities = let
	rules = Ruleset()
	@rule (fizzbuzz, rules, priority = 20) begin
		_turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))
	=>
		@posit said(_n, fizzbuzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (buzz, rules, priority = 10) begin
		_turn = turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizz, rules, priority = 10) begin
		_turn = turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (number, rules) begin
		_turn = turn(_n)
	=>
		@posit said(_n, _n)
		@replace(_turn, turn($(_n + 1)))
	end
	rules
end;
```

The numbers don't matter, only their order. `fizz` and `buzz` may have the same one: the only time when both are ready, `fizzbuzz` is ready as well, and goes first.
""")

# ╔═╡ 02dc2a61-33ed-4717-9d5e-bf14779c4728
md"""
This is what your rules say with each strategy:
"""

# ╔═╡ 8e015c7f-278a-4c15-93a3-8f4d8e06e712
show_strategies(my_priorities)

# ╔═╡ 49dbe9f6-5432-454e-a4ec-d810ebc0741b
md"""
## 6. More exact rules

There is another way. The rules fight because they say too little. `fizz` claims every number that can be divided by 3, and that isn't what the game says. A rule can also say when it is **not** its turn.

### Exercise 5: repair it without priorities

Change the constraints, so that exactly **one** rule is ready for each number. Then there is nothing left to choose. In Julia, `!=` means *is not equal to*.
"""

# ╔═╡ 103805a2-31f2-40ff-b084-d171672bc256
my_exact = let
	rules = Ruleset()
	@rule (number, rules) begin
		_turn = turn(_n)
	=>
		@posit said(_n, _n)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizz, rules) begin
		_turn = turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (buzz, rules) begin
		_turn = turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizzbuzz, rules) begin
		_turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))
	=>
		@posit said(_n, fizzbuzz)
		@replace(_turn, turn($(_n + 1)))
	end
	rules
end;

# ╔═╡ 72333500-ea87-4857-9a29-28980098525e
check_exact(my_exact)

# ╔═╡ b523b603-6ea2-4388-8a3c-2a8c3cdbb468
solution(md"""
The patterns are now these. The rest of each rule stays as it is:

```julia
_turn = turn(_n:(_n % 3 != 0 && _n % 5 != 0))     # number
_turn = turn(_n:(_n % 3 == 0 && _n % 5 != 0))     # fizz
_turn = turn(_n:(_n % 5 == 0 && _n % 3 != 0))     # buzz
_turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))     # fizzbuzz
```
""")

# ╔═╡ 3f66d82e-48bb-4bf8-837b-618dba3796b3
md"""
And this is the agenda with your rules:
"""

# ╔═╡ a1eb8f95-5fd4-48de-96e2-2be8a4e9b6cb
show_agenda(my_exact, 13:16)

# ╔═╡ 6eebc40e-03f1-46a1-b1bb-97c9518eccfc
md"""
### Which one should you take?

| | Good | Bad |
|:--|:--|:--|
| **A strategy** | no work at all | works by luck; holds for all rules at once |
| **A priority** | short; right for exceptions such as `stop` | to understand one rule, you have to know the numbers of all the others |
| **An exact rule** | each rule is right on its own | longer; a new case changes several rules |

A good habit: write **exact rules** first. Take a **priority** for the few rules that really go before everything else, such as "stop", "solved" or "alarm". And choose a **strategy** for speed or for a nice order, but not to get the right answer.

A good test of your own rules is to run them with `:random` a few times. If the answer changes, they depend on luck.

## 7. Three common mistakes

**Counting places.** Somebody thinks of the first, second and third place, and gives `fizzbuzz` priority 1, `fizz` and `buzz` 2, and `number` 3:
"""

# ╔═╡ 48233b82-d9dc-4f73-b502-6515881c94f9
md"""
The **highest** number goes first, so this is exactly the wrong way round.

**Thinking that only one rule runs.** A priority is not an `else`. It says who goes first, and not that the others don't go at all. Here, the rules have the right priorities, but they don't touch the fact `turn(15)`:
"""

# ╔═╡ 06f4f4f8-e1a1-4ec9-bb97-e404c3570121
md"""
All four speak. In our game, the others are only silent because the first one removes the turn.

**Giving the exit a low priority.** "It should stop at the very end, so `stop` gets priority -1":
"""

# ╔═╡ 802078aa-b32b-4dc5-851b-e30974fb3810
show_low_stop()

# ╔═╡ 032507d7-ab4f-4590-ae53-5ab433fc4e4a
md"""
A rule with a low priority only runs if nothing else is ready. But at 21, `fizz` is ready, at 22, it is `number`, and so on. There is always something to do, so the exit never gets its turn. Rules that stop something need a **high** priority.

## Summary

- Rules that are ready wait on the agenda. The engine takes one at a time.
- If a rule removes a fact, all rules that were waiting because of it leave the agenda.
- The strategy chooses between rules with the same priority. If you don't choose one, the newest goes first.
- `:complexity` only counts. It doesn't know what your rules mean.
- A higher priority goes first, but it doesn't switch the other rules off.
- If rules fight, first try to make them more exact.

## If you want more

1. A new rule of the game: for numbers that can be divided by 7, say "whizz", and combine it with the others. How many rules do you need now? And how long do their constraints get, with priorities and without?
2. Can you avoid that, with rules that each add only their own word to what is said?
3. Take the three rules of lesson 5. Do they solve the towers with every strategy? Find out, and say why.

**Next:** so far, a fact was a name with some values in a fixed order. In lesson 7, facts get fields with names, and become members of a class, so that one rule can speak about many kinds of things.
"""

# ╔═╡ 66887264-d857-41ed-a6da-4275a8646c06
# The game of part 1
game = let
	rules = Ruleset()
	@rule (number, rules) begin
		_turn = turn(_n)
	=>
		@posit said(_n, _n)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizz, rules) begin
		_turn = turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (buzz, rules) begin
		_turn = turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizzbuzz, rules) begin
		_turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))
	=>
		@posit said(_n, fizzbuzz)
		@replace(_turn, turn($(_n + 1)))
	end
	rules
end;

# ╔═╡ b98ee79c-aa36-440f-9eac-6df264ebe28b
show_game(game)

# ╔═╡ 9bd91f72-4838-4105-9c52-177ca577e7de
show_agenda(game, 13:16)

# ╔═╡ 9302d6de-c595-4227-a12f-2a49ac200f9e
show_strategies(game)

# ╔═╡ ecf2c3dc-665f-4b26-a8f4-01bebfd80606
# The same rules, in the opposite order
game_reversed = let
	rules = Ruleset()
	@rule (fizzbuzz, rules) begin
		_turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))
	=>
		@posit said(_n, fizzbuzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (buzz, rules) begin
		_turn = turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizz, rules) begin
		_turn = turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (number, rules) begin
		_turn = turn(_n)
	=>
		@posit said(_n, _n)
		@replace(_turn, turn($(_n + 1)))
	end
	rules
end;

# ╔═╡ 2fe1ecd0-2c7e-4619-a4e5-6c46b5a228c2
show_game(game_reversed)

# ╔═╡ d434f00a-9d28-42d8-bf8d-9dabcd7351b8
show_strategies(game_reversed)

# ╔═╡ 19f11288-3142-4bd3-a562-9a5ae20b1671
# The game of exercise 3, with a shorter fizzbuzz
game_short = let
	rules = Ruleset()
	@rule (number, rules) begin
		_turn = turn(_n)
	=>
		@posit said(_n, _n)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizz, rules) begin
		_turn = turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (buzz, rules) begin
		_turn = turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizzbuzz, rules) begin
		_turn = turn(_n:(_n % 15 == 0))
	=>
		@posit said(_n, fizzbuzz)
		@replace(_turn, turn($(_n + 1)))
	end
	rules
end;

# ╔═╡ f291f09d-92c2-4442-9b08-670993bcb422
show_game(game_short; strategy = :complexity)

# ╔═╡ 110ca3df-2438-426d-aa2a-1312c034b6eb
# The first common mistake
game_places = let
	rules = Ruleset()
	@rule (number, rules, priority = 3) begin
		_turn = turn(_n)
	=>
		@posit said(_n, _n)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizz, rules, priority = 2) begin
		_turn = turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (buzz, rules, priority = 2) begin
		_turn = turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
		@replace(_turn, turn($(_n + 1)))
	end
	@rule (fizzbuzz, rules, priority = 1) begin
		_turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))
	=>
		@posit said(_n, fizzbuzz)
		@replace(_turn, turn($(_n + 1)))
	end
	rules
end;

# ╔═╡ 58a2419b-e313-490f-b861-6725f920a771
show_game(game_places)

# ╔═╡ 695ad9c7-1780-4f9d-bad2-844fbdf0c1dc
# The second one
talkative = let
	rules = Ruleset()
	@rule (number, rules, priority = 0) begin
		turn(_n)
	=>
		@posit said(_n, _n)
	end
	@rule (fizz, rules, priority = 10) begin
		turn(_n:(_n % 3 == 0))
	=>
		@posit said(_n, fizz)
	end
	@rule (buzz, rules, priority = 10) begin
		turn(_n:(_n % 5 == 0))
	=>
		@posit said(_n, buzz)
	end
	@rule (fizzbuzz, rules, priority = 20) begin
		turn(_n:(_n % 3 == 0 && _n % 5 == 0))
	=>
		@posit said(_n, fizzbuzz)
	end
	rules
end;

# ╔═╡ 6844ca22-5356-4553-ac1e-7327fa9ab183
show_all_run(talkative)

# ╔═╡ Cell order:
# ╟─6272bb68-9c4c-4336-bf8c-df7805c840ff
# ╟─50b34456-d9e6-4545-b047-45166f761cc0
# ╟─0e643238-6e5a-485c-87e4-69b41c4504d1
# ╟─b98ee79c-aa36-440f-9eac-6df264ebe28b
# ╟─986fc595-5da8-42b9-b4b3-d1d910710e8f
# ╠═68643c22-4783-4a82-93ce-2a25305dc88d
# ╟─a2f73c6c-f568-4cdf-8105-d1d56875171b
# ╟─7a79cff9-de75-4ab8-aaf7-358936cd6dd2
# ╟─1d5f8bc7-d720-4416-9e5f-03cdea2959cf
# ╟─9bd91f72-4838-4105-9c52-177ca577e7de
# ╟─9d14399b-0bd2-4e63-bd5c-5e6bdc0a649c
# ╟─2fe1ecd0-2c7e-4619-a4e5-6c46b5a228c2
# ╟─491282a5-f43a-4944-bf78-18cfddac6738
# ╟─de16d2d8-b41d-487a-9849-814c75cb867b
# ╟─d71e34ca-a108-4342-866b-367254059208
# ╟─2e08eb07-6f83-4478-83c4-894ef3c6f42f
# ╟─ef1c0e9c-b919-42d4-9ff9-7fcf3bad5f13
# ╠═f4d233d4-6abe-41ac-9dca-cfe73c068da0
# ╟─21403eca-642d-4020-a57b-e388ebe632fb
# ╟─c8af50a8-47ba-45da-8171-26f124ec7318
# ╟─ddbaeb68-5c80-4525-a59b-98bd22602818
# ╟─d434f00a-9d28-42d8-bf8d-9dabcd7351b8
# ╟─d6cc135d-1f0b-4c00-a9c1-ed2a0cc301d8
# ╟─9302d6de-c595-4227-a12f-2a49ac200f9e
# ╟─ffb56b79-7823-497b-9848-2a591c531b06
# ╠═01a7f8a1-6cee-4225-af8c-96284673cbf3
# ╟─ee35421a-3fe7-486d-9d84-674de7c08f5e
# ╟─57f5adeb-8e53-4dc8-b47b-8ab870821267
# ╟─ae7045e4-8368-4e2f-a89b-5fb6da365860
# ╟─f291f09d-92c2-4442-9b08-670993bcb422
# ╟─234d43af-632c-468c-9eb9-deb54646d0c9
# ╠═08c9b1d4-a0c7-4611-9f49-cdb349e746fe
# ╟─0bd9e235-7e37-43d1-9efd-8785a624528f
# ╟─02a3014a-53d5-42e9-b5da-f633f6d064b0
# ╟─02dc2a61-33ed-4717-9d5e-bf14779c4728
# ╟─8e015c7f-278a-4c15-93a3-8f4d8e06e712
# ╟─49dbe9f6-5432-454e-a4ec-d810ebc0741b
# ╠═103805a2-31f2-40ff-b084-d171672bc256
# ╟─72333500-ea87-4857-9a29-28980098525e
# ╟─b523b603-6ea2-4388-8a3c-2a8c3cdbb468
# ╟─3f66d82e-48bb-4bf8-837b-618dba3796b3
# ╟─a1eb8f95-5fd4-48de-96e2-2be8a4e9b6cb
# ╟─6eebc40e-03f1-46a1-b1bb-97c9518eccfc
# ╟─58a2419b-e313-490f-b861-6725f920a771
# ╟─48233b82-d9dc-4f73-b502-6515881c94f9
# ╟─6844ca22-5356-4553-ac1e-7327fa9ab183
# ╟─06f4f4f8-e1a1-4ec9-bb97-e404c3570121
# ╟─802078aa-b32b-4dc5-851b-e30974fb3810
# ╟─032507d7-ab4f-4590-ae53-5ab433fc4e4a
# ╟─f8627b6a-6022-4872-98d1-f1485a3784ac
# ╟─66887264-d857-41ed-a6da-4275a8646c06
# ╟─ecf2c3dc-665f-4b26-a8f4-01bebfd80606
# ╟─19f11288-3142-4bd3-a562-9a5ae20b1671
# ╟─110ca3df-2438-426d-aa2a-1312c034b6eb
# ╟─695ad9c7-1780-4f9d-bad2-844fbdf0c1dc
