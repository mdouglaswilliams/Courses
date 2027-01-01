### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Just enough Julia: heads in a row"
#> description = "Lesson 1 of Simulation with EventLoom: the Julia you need, and an average from thousands of coin tosses"

using Markdown
using InteractiveUtils

# This Pluto notebook uses @bind for interactivity. When running this notebook outside of Pluto, the following 'mock version' of @bind gives bound variables a default value (instead of an error).
macro bind(def, element)
    #! format: off
    return quote
        local iv = try Base.loaded_modules[Base.PkgId(Base.UUID("6e696c72-6542-2067-7265-42206c756150"), "AbstractPlutoDingetjes")].Bonds.initial_value catch; b -> missing; end
        local el = $(esc(element))
        global $(esc(def)) = Core.applicable(Base.get, el) ? Base.get(el) : iv(el)
        el
    end
    #! format: on
end

# ╔═╡ 880d45fc-e31a-4367-8779-f612ce736fe8
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using PlutoUI: CounterButton, Select, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "01-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 91623e61-db88-4a1e-b7e6-25c23b3e1260
md"""
# Just enough Julia: heads in a row

*Simulation with EventLoom, lesson 1 of 12. About an hour.*

You toss a coin until you get three heads in a row. **How many tosses does that take, on average?**

You will answer it by letting the computer toss the coin, thousands of times. On the way you learn the Julia that you need for the lessons that follow.

By the end you will be able to:

- read and write small Julia functions, loops and lists;
- estimate an average by repeating an experiment;
- say how far you can trust the estimate.

**Before you start:** you need to be able to program in some language, but you don't need to know Julia.

## How to use a notebook

A notebook is made of **cells**. Some hold text, like this one, and some hold code.

- To run a cell, click in its code and press **Shift+Enter**. The result appears **above** the code.
- When you change a cell, every cell that depends on it runs again. You never have to think about the order.
- To add a cell of your own, click the **+** above or below another one.
- If a cell turns red, nothing is broken. Read the message, change the code, and run it again.

**How the exercises work:** change the code of a cell and run it. The box below it tells you how you are doing. Try before you open a solution.
"""

# ╔═╡ ae9a3c8c-e3d7-4f6a-af26-91efa98b9db6
TableOfContents(title = "Lesson 1")

# ╔═╡ 3a691689-54cc-4bd9-a4e0-2159e8a2dd53
md"""
## 1. Make a guess

A coin lands on heads half of the time. How many tosses until you get three heads in a row, on average? Don't work it out. Just guess.
"""

# ╔═╡ cbbb6280-4384-46d9-8e1f-1d7d3e5a26d1
md"""
My guess: $(@bind guess Select([missing => "choose a number"; [n => string(n) for n in 3:30]]))
"""

# ╔═╡ 2ce0dfa9-f800-4eb0-b809-49826e7eef76
ismissing(guess) ? unanswered("Choose a number above. You will find out in part 4.") :
	Markdown.parse("You guessed **$guess**. You will find out in part 4.")

# ╔═╡ 27e48d3d-859a-48bc-8324-00e73496a7ff
md"""
### Exercise 1: by hand

Here are ten tosses, with H for heads and T for tails:

**T H H T H T H H H T**

After how many tosses have you seen three heads in a row for the first time?
"""

# ╔═╡ 4621f04d-a10d-4a6e-9428-789a580cae3d
by_hand = missing

# ╔═╡ a80dc238-4349-40e8-a4a0-9a5e76aaf61a
check_by_hand(by_hand)

# ╔═╡ 80e5c2e7-6db2-4d80-bef1-c7632da09ed9
solution(md"""
Count the heads, and start again from 0 at every T: 0, 1, 2, 0, 1, 0, 1, 2, **3**. The 3 comes at toss 9.

```julia
by_hand = 9
```

Remember how you did that. You will soon write the same thing down in Julia.
""")

# ╔═╡ 5c15ae8f-bcfb-4f5d-bf28-b376328b7f6e
md"""
## 2. A few minutes of Julia

If you know another language, most of Julia will look familiar. This is what may not:

| Julia | What it means |
|:--|:--|
| `x = 5` | give the value 5 the name `x` |
| `x == 5` | is `x` equal to 5? |
| `2^10` | 2 to the power of 10 |
| `7 / 2` | 3.5, as `/` doesn't round |
| `"text"` | text needs double quotes |
| `[4, 5, 6]` | a list |
| `list[1]` | the **first** item, as Julia counts from 1 |
| `1:10` | the numbers from 1 to 10, with the 10 |
| `# note` | a comment |

Blocks end with the word `end`, and indentation is only for people. Here is one, with a loop and an `if`:
"""

# ╔═╡ b0e06ea4-3962-44c3-b250-1067d559454b
let
	total = 0
	for n in 1:10
		if n % 2 == 0      # % is the remainder, so this asks if n is even
			total += n     # the same as total = total + n
		end
	end
	total
end

# ╔═╡ cb9899d1-0837-42b3-88fd-6090fb831e6f
md"""
The value of the last line is the value of the block, so the cell shows the `total` of the even numbers. `let ... end` keeps the name `total` inside the cell. In a notebook, two cells can't give a value to the same name.

**Try it:** predict what you get for the odd numbers, and then change the cell to find out.

### Toss a coin

`rand()` gives a random number from 0 up to 1. Half of the time it is less than 0.5, and that is our coin:
"""

# ╔═╡ 4f5cf0d4-2ea8-4e62-841d-1b09111769be
toss() = rand() < 0.5

# ╔═╡ 829221ca-5325-4e0b-9d65-bce670004840
md"""
That is a whole **function**. Its name is `toss`, it takes nothing between its brackets, and it gives back `true` for heads or `false` for tails. Call it like this, and run the cell a few times:
"""

# ╔═╡ 0d0ce3b4-b845-4f7f-bbb4-9a8ea9f296ed
toss()

# ╔═╡ 05401c11-43ad-4c09-8a1e-7ea95d128c09
md"""
To get many tosses, put a loop inside the brackets of a list. This is called a **comprehension**, and you will use it all the time. `condition ? a : b` gives `a` if the condition is true, and `b` if it isn't:
"""

# ╔═╡ 84c481fd-6ad9-417b-877a-befc212cd4ae
[toss() ? "H" : "T" for i in 1:20]

# ╔═╡ c4e14bdc-d063-4150-9a62-e48ecfb6787b
md"""
## 3. One try

Start with something easier: how many tosses until the **first** head? This function takes a coin, tosses it until it lands on heads, and says how many tosses that took:
"""

# ╔═╡ 43f051bb-1dbe-4f3d-b11f-94cde9e01815
function tosses_until_heads(toss)
	tosses = 1
	while !toss()       # ! means "not"
		tosses += 1
	end
	return tosses
end

# ╔═╡ 7611f1fd-8680-423c-b52a-001b24d0601c
tosses_until_heads(toss)

# ╔═╡ 076f663d-281c-4c97-9f1d-f63ce011337f
md"""
- `function name(arguments) ... end` is the longer way to write a function. It is for those that need more than one line.
- `while` repeats its block for as long as the condition is true.
- `return` gives the result back.

The coin is an **argument**. In Julia you can hand over a function like any other value. That lets us toss a random coin now, and in a moment a coin whose tosses we know.

### Exercise 2: three in a row

This function tosses until it has seen `n` heads. But it counts **all** of the heads, and we want `n` of them **in a row**. Change it.

The box below doesn't toss a random coin. It gives your function the ten tosses that you did by hand, and some others.
"""

# ╔═╡ 75ce0ac0-6a5c-4e8d-a1ea-84ef5598a2ef
function my_tosses(n, toss)
	tosses = 0
	heads = 0
	while heads < n
		tosses += 1
		if toss()
			heads += 1
		end
	end
	return tosses
end

# ╔═╡ b499be47-5368-4c3b-9e19-3c9a8d786ac0
check_tosses(my_tosses)

# ╔═╡ f34fe12c-88e9-416a-9b7f-89c27f705696
solution(md"""
A tails undoes the heads before it, so `heads` goes back to 0:

```julia
function my_tosses(n, toss)
	tosses = 0
	heads = 0
	while heads < n
		tosses += 1
		if toss()
			heads += 1
		else
			heads = 0
		end
	end
	return tosses
end
```
""")

# ╔═╡ 523a3e0a-df64-4772-ac00-b8cd94321626
md"""
Checking code against an answer that you worked out by hand is a habit worth having. Random code needs it most, because a wrong number looks just as random as a right one.

## 4. Many tries

From here on, the lesson uses its own copy of that function, `tosses_in_a_row(n)`, so that you can go on even if yours isn't finished. Here are ten tries at three heads in a row. Click the button for ten new ones:
"""

# ╔═╡ 566e0aca-d2b0-4071-aaa1-061cd858c3bc
@bind again CounterButton("Toss again")

# ╔═╡ 00226ea4-663e-4034-878d-2401028768dc
md"""
They are all over the place. One try tells you very little, and that is why you need many, and their average.

### Exercise 3: the average

Write a function that gives the average of a list. `sum(list)` adds up its numbers, and `length(list)` says how many there are.
"""

# ╔═╡ d4db5136-89ef-4b01-8f65-2d92ce74adeb
my_average(list) = missing

# ╔═╡ 1ae2ed62-a8e9-4ae6-a5b6-dcf9f537e273
check_average(my_average)

# ╔═╡ 3020f6fd-4c81-4063-873e-1231c4f7eadb
solution(md"""
```julia
my_average(list) = sum(list) / length(list)
```
""")

# ╔═╡ 5430b003-fe8c-4e43-bce8-a9423705ef70
md"""
Now for the question that you guessed at. This is the average of ten thousand tries:
"""

# ╔═╡ 511f6251-8445-4484-9d89-e94d102c8940
let
	question = "Three heads in a row take about **14 tosses**, on average."
	ismissing(guess) ? Markdown.parse(question) :
	guess == 14 ? Markdown.parse("$question That is exactly what you guessed.") :
		Markdown.parse("$question You guessed $guess.")
end

# ╔═╡ 1889409d-d5d5-45cb-8386-1a525acd3e90
md"""
In `10_000`, the `_` only makes the number easier to read.

**Try it:** run the cell with the average again. The first digits stay about the same, and the last ones don't. So how many of them can you believe?

## 5. How far can you trust it?

An estimate made from random numbers is itself random. To see how random, make it twenty times. In this chart, each dot is the average of that many tries. (The `=>` in the code only puts a number of tries beside its list.)
"""

# ╔═╡ 149f84fd-935e-4089-9c49-0a663368d586
md"""
All four rows are centered on the same number. More tries don't change what you are estimating. They bring the dots closer to it.

But closeness is expensive. With 10,000 tries, 19 out of 20 estimates are within about 0.24 of the right answer.

### Exercise 4: ten times closer

About how many tries do you need to be within 0.024 instead? To find the pattern, compare how wide the rows of the chart are. The numbers on the right help.
"""

# ╔═╡ 6d340d8f-8160-42e7-b411-527a4f5e1a34
enough_tries = missing

# ╔═╡ 821af8d1-3528-482f-9bfb-5ae1b4d30e88
check_tries(enough_tries)

# ╔═╡ ff955f59-1d7a-40e4-8911-fec259969c2d
solution(md"""
The row of 10,000 tries is about ten times narrower than the row of 100. That took a **hundred** times as many tries. To get ten times closer again, you need a hundred times as many again:

```julia
enough_tries = 1_000_000
```

The error shrinks with the **square root** of the number of tries.
""")

# ╔═╡ 0c9e15a0-cdc8-43ef-a2d5-10f720707ce4
md"""
## 6. The exact answer

For this question there is an exact answer, so you can check the estimates. You can find it without any probability theory. Think about the last step.

To get `n` heads in a row, you first need `n - 1` in a row. Then you toss once more:

- half of the time it is heads, and you are done;
- half of the time it is tails, and you have to start all over again.

So on average you get as far as `n - 1` in a row **twice**, and make one more toss each time:

> average for `n` = 2 × (average for `n - 1`) + 2

For a single head, it is 2 tosses. For two in a row it is 2 × 2 + 2 = 6, and for three it is 2 × 6 + 2 = **14**.

### Exercise 5: any number of heads

Write a function that gives the exact average for any `n`. You can use the rule above, as a Julia function can call itself. Or look for a pattern in 2, 6, 14, 30, and write a formula.
"""

# ╔═╡ ddfa0a8c-34ca-4817-8986-3c4a698f8c4e
my_exact(n) = missing

# ╔═╡ 27a20176-a359-4a41-8385-5a098885489a
check_exact(my_exact)

# ╔═╡ f6d14578-452b-4f8f-add9-1f89ed8b22e9
solution(md"""
Each number is 2 less than a power of 2:

```julia
my_exact(n) = 2^(n + 1) - 2
```

Or with the rule, where the first case stops the function from calling itself for ever:

```julia
my_exact(n) = n == 1 ? 2 : 2 * my_exact(n - 1) + 2
```
""")

# ╔═╡ 59869cca-4917-4757-aa13-e62ff9330efd
md"""
Here are the averages of 10,000 tries, beside your exact ones:
"""

# ╔═╡ 7b1a6aed-13de-4739-ae0c-522ac9e0d3fe
md"""
Every extra head roughly **doubles** the number of tosses. The estimates in the lower rows are further off, because the numbers of tosses vary more, but as a share of the answer they are about as good.

In later lessons there won't be an exact answer. That is when you need simulation, and this is how you learn to trust it: try it first where you know the answer.

## 7. The average isn't what usually happens

**Predict first:** you toss until you get three heads in a row. Which number of tosses comes up most often? Is it near 14?
"""

# ╔═╡ 6b549874-6cc2-4078-ad99-83af21f3df0d
md"Heads in a row: $(@bind in_a_row Slider(1:6; default = 3, show_value = true))"

# ╔═╡ 3ae7b80b-b2ac-481b-9d3d-aeda8f6cc9e6
solution(md"""
The most common number is **3**, the smallest possible. It comes up once in eight tries, as three heads straight away have a chance of ½ × ½ × ½. No other number is as common.

About 65% of the tries take 14 tosses or fewer. A few take 50 or more, and those pull the average up. So "14 on average" is true, but it isn't what you should expect to see.

Remember this when you simulate queues. A mean wait of five minutes can hide a few customers who wait for an hour.
"""; summary = "Show the answer")

# ╔═╡ cd2ec92c-6e1f-462a-b585-2598b3c42155
md"""
Move the slider to see the same shape for other numbers of heads. Point at a bar to read its number.

## 8. Three common mistakes

**Trusting one try, or a few.** With ten tries, an average anywhere from 7 to 21 is nothing unusual. If you run something random once, you have learned that it runs.

**Writing `=` where you mean `==`.** `heads = 3` gives `heads` a value, and `heads == 3` asks a question. If you write `if heads = 3`, the cell turns red and says "unexpected `=`".

**A loop that never ends.** If `heads` never reaches `n`, a `while` goes on for ever. The box of exercise 2 catches that, as long as the loop tosses the coin. If a cell does hang, close the notebook with Ctrl+C in the terminal, correct the lesson's file in a text editor, and start again.

## Summary

- `f(x) = ...` and `function f(x) ... end` define functions, and `[... for i in 1:n]` makes a list.
- To estimate an average, repeat the experiment many times.
- The estimate is random too. For ten times the accuracy, you need a hundred times the tries.
- Check your code on a case that you can do by hand, and on one with a known answer.
- An average can be far from what usually happens.

**Was this a simulation?** Not quite. A simulation has a clock, and here nothing happened *at a time*: we only counted. Lesson 2 adds the clock. Repeating an experiment comes back in lesson 8, where each try is a whole day at a bank.

## If you want more

1. Which takes longer on average: until you see heads, heads, or until you see heads, tails? Both have a chance of 1 in 4. Guess, and then write a function for the second.
2. How does the answer change if the coin lands on heads 60% of the time? Change `toss`, or better, pass another coin to `my_tosses`: `my_tosses(3, () -> rand() < 0.6)`. The `() -> ...` is a function without a name.
3. How long is the longest run of heads in 100 tosses, on average?

**Next:** in lesson 2, a ball falls and bounces, and time passes in small steps.
"""

# ╔═╡ c05b017e-4779-489a-962d-91926577e07f
"The number of tosses until there are `n` heads in a row."
function tosses_in_a_row(n)
	tosses = heads = 0
	while heads < n
		tosses += 1
		heads = rand() < 0.5 ? heads + 1 : 0
	end
	return tosses
end

# ╔═╡ 3494a6b6-d761-4b1b-a398-891bbec22c5a
begin
	again      # this cell depends on the button, so it runs at every click
	ten_tries = [tosses_in_a_row(3) for i in 1:10]
end

# ╔═╡ 652c59a9-0fb1-4d74-bf75-cf6688ee45fe
histogram_chart([tosses_in_a_row(in_a_row) for i in 1:10_000])

# ╔═╡ 83b1054a-d95a-4bca-a219-c1eaed0ae83a
"The average of a list."
average(list) = sum(list) / length(list)

# ╔═╡ fc87feae-8962-40fd-873e-d5068e1b4287
average([tosses_in_a_row(3) for i in 1:10_000])

# ╔═╡ 425e9917-fa9e-45df-a046-69dc8d64bb05
spread_chart([tries => [average([tosses_in_a_row(3) for i in 1:tries]) for k in 1:20]
              for tries in [10, 100, 1_000, 10_000]], 14)

# ╔═╡ 16adfbd5-1653-496d-b6fc-ca10d8417b48
"Put the learner's exact averages beside estimates."
function compare(exact)
	text(x::Real) = string(isinteger(x) ? Int(x) : round(x; digits = 1))
	text(x) = "?"
	# invokelatest, as a direct call can escape the try when it calls itself for ever
	mine(n) = try Base.invokelatest(exact, n) catch; missing end
	rows = [(n, average([tosses_in_a_row(n) for i in 1:10_000]), mine(n)) for n in 1:10]
	Markdown.parse("| Heads in a row | Average of 10,000 tries | Your exact average |\n|--:|--:|--:|\n" *
		join(("| $n | $(text(round(estimate; digits = 1))) | $(text(yours)) |" for (n, estimate, yours) in rows), "\n"))
end

# ╔═╡ 61c05b91-c56d-4373-927e-4da6881ca2be
compare(my_exact)

# ╔═╡ Cell order:
# ╟─91623e61-db88-4a1e-b7e6-25c23b3e1260
# ╟─ae9a3c8c-e3d7-4f6a-af26-91efa98b9db6
# ╟─3a691689-54cc-4bd9-a4e0-2159e8a2dd53
# ╟─cbbb6280-4384-46d9-8e1f-1d7d3e5a26d1
# ╟─2ce0dfa9-f800-4eb0-b809-49826e7eef76
# ╟─27e48d3d-859a-48bc-8324-00e73496a7ff
# ╠═4621f04d-a10d-4a6e-9428-789a580cae3d
# ╟─a80dc238-4349-40e8-a4a0-9a5e76aaf61a
# ╟─80e5c2e7-6db2-4d80-bef1-c7632da09ed9
# ╟─5c15ae8f-bcfb-4f5d-bf28-b376328b7f6e
# ╠═b0e06ea4-3962-44c3-b250-1067d559454b
# ╟─cb9899d1-0837-42b3-88fd-6090fb831e6f
# ╠═4f5cf0d4-2ea8-4e62-841d-1b09111769be
# ╟─829221ca-5325-4e0b-9d65-bce670004840
# ╠═0d0ce3b4-b845-4f7f-bbb4-9a8ea9f296ed
# ╟─05401c11-43ad-4c09-8a1e-7ea95d128c09
# ╠═84c481fd-6ad9-417b-877a-befc212cd4ae
# ╟─c4e14bdc-d063-4150-9a62-e48ecfb6787b
# ╠═43f051bb-1dbe-4f3d-b11f-94cde9e01815
# ╠═7611f1fd-8680-423c-b52a-001b24d0601c
# ╟─076f663d-281c-4c97-9f1d-f63ce011337f
# ╠═75ce0ac0-6a5c-4e8d-a1ea-84ef5598a2ef
# ╟─b499be47-5368-4c3b-9e19-3c9a8d786ac0
# ╟─f34fe12c-88e9-416a-9b7f-89c27f705696
# ╟─523a3e0a-df64-4772-ac00-b8cd94321626
# ╟─566e0aca-d2b0-4071-aaa1-061cd858c3bc
# ╠═3494a6b6-d761-4b1b-a398-891bbec22c5a
# ╟─00226ea4-663e-4034-878d-2401028768dc
# ╠═d4db5136-89ef-4b01-8f65-2d92ce74adeb
# ╟─1ae2ed62-a8e9-4ae6-a5b6-dcf9f537e273
# ╟─3020f6fd-4c81-4063-873e-1231c4f7eadb
# ╟─5430b003-fe8c-4e43-bce8-a9423705ef70
# ╠═fc87feae-8962-40fd-873e-d5068e1b4287
# ╟─511f6251-8445-4484-9d89-e94d102c8940
# ╟─1889409d-d5d5-45cb-8386-1a525acd3e90
# ╠═425e9917-fa9e-45df-a046-69dc8d64bb05
# ╟─149f84fd-935e-4089-9c49-0a663368d586
# ╠═6d340d8f-8160-42e7-b411-527a4f5e1a34
# ╟─821af8d1-3528-482f-9bfb-5ae1b4d30e88
# ╟─ff955f59-1d7a-40e4-8911-fec259969c2d
# ╟─0c9e15a0-cdc8-43ef-a2d5-10f720707ce4
# ╠═ddfa0a8c-34ca-4817-8986-3c4a698f8c4e
# ╟─27a20176-a359-4a41-8385-5a098885489a
# ╟─f6d14578-452b-4f8f-add9-1f89ed8b22e9
# ╟─59869cca-4917-4757-aa13-e62ff9330efd
# ╟─61c05b91-c56d-4373-927e-4da6881ca2be
# ╟─7b1a6aed-13de-4739-ae0c-522ac9e0d3fe
# ╟─6b549874-6cc2-4078-ad99-83af21f3df0d
# ╟─652c59a9-0fb1-4d74-bf75-cf6688ee45fe
# ╟─3ae7b80b-b2ac-481b-9d3d-aeda8f6cc9e6
# ╟─cd2ec92c-6e1f-462a-b585-2598b3c42155
# ╟─880d45fc-e31a-4367-8779-f612ce736fe8
# ╟─c05b017e-4779-489a-962d-91926577e07f
# ╟─83b1054a-d95a-4bca-a219-c1eaed0ae83a
# ╟─16adfbd5-1653-496d-b6fc-ca10d8417b48
