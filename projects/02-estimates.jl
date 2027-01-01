### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Where the estimates come from, and how far to trust them"
#> description = "Lesson 2 of Why are software projects late?: the formulas behind the model, what they leave out, and how wrong an estimate can be"

using Markdown
using InteractiveUtils

# ╔═╡ daaab07c-0e95-454f-ad99-74c606f3cbfb
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "02-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 22a3e816-fbc3-4e85-a109-11fde81fad31
md"""
# Where the estimates come from

*Why are software projects late?, lesson 2 of 6. About an hour.*

In lesson 1, you moved a slider to 10,000 lines of code, and the model said: 29 person-months of work, in 197 working days. A project that took longer was *late*. But late compared with what? With an estimate. **Where do these numbers come from, and how far can you trust them?** If the estimate is wrong, a project can be late although everybody does a good job.

By the end you will be able to:

- estimate the work and the time of a project with a formula;
- say how wrong an estimate can be, and improve it with your own data;
- tell what a model assumes from what it shows.

**Before you start:** do [lesson 1](https://mdouglaswilliams.github.io/SoftwareDevelopmentModel.jl/), which runs in your browser. You should have written small functions in some language. You don't need the other two courses yet.

## How to use a notebook

If you know this from another course, go on to part 1.

- To run a cell, click in its code and press **Shift+Enter**. The result appears **above** the code.
- When you change a cell, every cell that depends on it runs again.
- If a cell turns red, nothing is broken. Read the message, change the code, and run it again.

**How the exercises work:** change the code of a cell and run it. The box below it tells you how you are doing. Try before you open a solution.
"""

# ╔═╡ d3abeee5-eef7-4763-bee1-f44bfd29b732
TableOfContents(title = "Lesson 2")

# ╔═╡ 77d0d0f5-8d8d-4f74-b1a0-609370cfc156
md"""
## 1. Two formulas

Around 1980, Barry Boehm collected data about 63 finished software projects: how large they were, and how much work they had been. Then he looked for a formula that fits them. He called the result **COCOMO**, the *constructive cost model*. Its simplest form has two steps.

First the **work**, in person-months. One person-month is what one person does in a month:

> work = a × size^b

The size is in **thousands** of lines of code. Then the **time**, in months:

> months = 2.5 × work^c

The sign `^` means *to the power of*. The numbers a, b and c depend on the kind of project. These are the ones that our model uses:
"""

# ╔═╡ 506af679-7262-4a82-a52d-1b6f331a2772
show_types()

# ╔═╡ 36904c59-3c5b-43da-bcae-d31b9717058f
md"""
An application is something familiar, such as a program for a warehouse. System software, such as an operating system, has to fit tightly to other things, and is harder.

### Exercise 1: write the formulas

Write a function that estimates an **application**. In Julia, `*` multiplies, and `^` is the power. The size is given in thousands, so 10,000 lines are `10`.
"""

# ╔═╡ 2af7dd32-96cd-4151-8ed7-7085b9cab311
function my_estimate(thousands)
	work = missing
	months = missing
	return (work, months)
end

# ╔═╡ 4b7ef0f4-13cf-43a8-8eb9-8f23e3e13b9f
check_estimate(my_estimate)

# ╔═╡ e734a8a1-d4d7-4c86-aa09-a85b6c3aa833
show_compare(my_estimate)

# ╔═╡ 4ba3599c-c05f-45e5-b2e9-ba7a6f517d2c
solution(md"""
```julia
function my_estimate(thousands)
	work = 2.4 * thousands^1.05
	months = 2.5 * work^0.38
	return (work, months)
end
```

Julia does the power first, then the multiplication.
""")

# ╔═╡ 01803fa7-8239-455d-97a0-d2d11ea13a20
md"""
That is not quite what lesson 1 said. There, the same project had 29 person-months and not 27, and 197 days, which are 9.9 months of 20 working days, and not 8.7. The reason is the first activity. Boehm's formulas begin after the **planning**, and the model adds that: 6% of the work, and 13% of the time.

## 2. Twice as large

**Predict first:** system software grows from 10,000 to 20,000 lines. Is that twice the work? And does it take twice as long?

### Exercise 2: double the size

By what factor does the work grow, and by what factor do the months? One digit after the point is enough. You can use Julia as a calculator: add a cell with the **+** below any cell.
"""

# ╔═╡ 97731c8f-76fd-450d-b7e5-685bc9fe1428
my_doubling = (work = missing, months = missing)

# ╔═╡ 1599a7cf-dd6b-45cd-b2bf-2ad8e30af2b7
check_doubling(my_doubling)

# ╔═╡ 4d724e57-831c-4af4-9933-8888a5c12a07
solution(md"""
```julia
my_doubling = (work = 2.3, months = 1.3)
```

The work is 3.6 × 10^1.2 = 57 person-months for 10,000 lines, and 131 for 20,000. Shorter: if you divide the two, the 3.6 goes away, and 2^1.2 = 2.3 is left. For the months, it is 2.3^0.32 = 1.3.
""")

# ╔═╡ 372eaa6c-9f3f-43cf-a873-5e3446caa91e
md"""
So a large project isn't just several small ones. As b is above 1, each line costs **more** if the project is larger. One reason is that more people have to agree about more parts. And the more demanding the kind of project, the faster that grows:
"""

# ╔═╡ 8a560101-2884-4259-a3d9-233b1966b4e3
show_growth()

# ╔═╡ d67c7b09-8636-4320-96c7-4c59e0b2c3e9
md"""
The time grows much more slowly, as the formula gives a larger project more people. Remember that when you look at a whole organization: one very large project can take the people that **all the others** need.

## 3. Look up the source

Before you use somebody's numbers, look up where they come from. Here is why. The numbers in the table are the ones that Boehm published in 1981. But until this lesson was written, our model had another a for the utility: **2.0**, and not **3.0**. It was a typing mistake in the program of 2011 that the model comes from, and nobody had noticed. That program took the formulas from a textbook by Richard Fairley, who had them from Boehm.

How much did it matter? With 2.0, a utility of 10,000 lines was 26 person-months of work and not 40. The time grew less, from 7.9 to 9.1 months. So the model gave such projects too few people.

Why did no test find it? The model has hundreds of tests, and all of them passed. But the results that they expected came from the same formula, with the same 2.0. A test like that tells you when a result **changes**, and not whether it was right. Only the source could tell.

When the number was corrected, some of the numbers in lesson 1 changed, but what you learn from them stayed the same. You will find mistakes like this in most models that are old enough. So look, and when you find one, say it.

## 4. How wrong can it be?

Even Boehm's own numbers are only an average. In 1984, he wrote how well a fuller version of the model did. It asks 15 more questions, for example about the experience of the people and the tools they have. For the 63 projects, it came within 20% of the real work in about two thirds of the cases. So for one project in three, it was off by more. And these projects were finished, so their size was known.

At the start of a project, nobody knows the size. Boehm gives these limits for estimates of the cost, which for software is mostly the work:
"""

# ╔═╡ 7e525ffc-bb11-42e5-a67a-f9b2f2c25f7b
show_stages()

# ╔═╡ 12ee0565-07f2-4b87-b675-40259a2e9b48
md"""
And even that holds only for about 80% of projects, by his own judgement.

### Exercise 3: an honest answer

You have an application of about 10,000 lines. It is clear what the product does, so the **work** can be wrong by a factor of 2, up or down. Your estimate is 26.9 person-months and 8.7 months. What are the shortest and the longest **time** that you should expect?
"""

# ╔═╡ c16dfefb-b60a-4678-8983-83086213134d
my_range = (shortest = missing, longest = missing)

# ╔═╡ 37740660-5403-4a72-af47-5cb2d3fe73fc
check_range(my_range)

# ╔═╡ 43128d15-45f1-4374-a1fe-cfb4c814202c
solution(md"""
```julia
my_range = (shortest = 6.7, longest = 11.4)
```

Half of the work is 13.5 person-months, and 2.5 × 13.5^0.38 = 6.7. Twice the work is 53.9 person-months, and 2.5 × 53.9^0.38 = 11.4.
""")

# ╔═╡ 1d5af70f-16ec-42b9-a29f-7f2558c0da80
md"""
Now think of the projects in lesson 1. With unlimited staff, this same project was *51 days late*. But the plan itself could have been wrong by just as much: from 8.7 to 11.4 months is more than 50 working days.

## 5. Use your own data

You can do something about it. Most organizations have finished projects. These five are made up, but yours are somewhere in your files. All are applications:
"""

# ╔═╡ efe83991-74e5-483d-9676-0528d095a270
show_history()

# ╔═╡ 968bc50c-9b7e-4013-a1b3-d389ab140f92
md"""
### Exercise 4: correct the formula

Each project took more work than the estimate. Perhaps the rules in this organization are stricter, or its lines of code are counted differently. By which **factor** should you multiply the next estimate?
"""

# ╔═╡ 4b9803cc-0558-4623-ac57-d24a6a9036f9
my_factor = missing

# ╔═╡ ddcf9d4e-9080-44aa-ab72-442849ac6d9f
check_factor(my_factor)

# ╔═╡ ffa19e1c-9d7a-4749-ad12-d2f06cc2beda
solution(md"""
```julia
my_factor = 1.44
```

The five factors are 1.46, 1.36, 1.59, 1.27 and 1.49. Their average is 1.44. All of them lie close together, so this correction is worth more than any number from a book.
""")

# ╔═╡ 04ba9bc6-93cc-4f8f-bf4b-64aaf328c226
md"""
It works because the error is always of the same kind. If one project had taken half of the estimate and the next one three times as much, an average wouldn't help you with the sixth.

## 6. Assumed, or shown?

A model gives you two kinds of statements. Some have been **put in**: a formula, a table, a rule. Others **come out**, when you run it. If you mix them up, you end up proving what you have assumed.

What the formulas put into this model:

- Only the size and the kind of a project count. Nobody is better or slower than anybody else.
- The size is known at the start, and never changes.
- Half of the people need twice the time, and not more. In reality, people who join late have to learn first.

### Exercise 5: which is which?

Write `:assumed` or `:shown` for each of these. They all come from lesson 1, or from this one:

- **double**: A project of 20,000 lines is a little more than twice the work of one with 10,000.
- **manager**: If two projects share one manager, and the critical one starts on day 5, the other one waits for 32 days.
- **coding**: Coding takes 31% of the time.
- **average**: In 90 of 100 runs, the mean delay is under 30 days, but in a few it is hundreds.
"""

# ╔═╡ 10b198fd-1e64-45ae-9d09-e3eceee239b7
my_kinds = (double = missing, manager = missing,
            coding = missing, average = missing)

# ╔═╡ e9ee9799-50d6-48cb-8616-6c775a41ec64
check_kinds(my_kinds)

# ╔═╡ 9d6b564b-5b27-47ea-852d-969889ae540a
solution(md"""
```julia
my_kinds = (double = :assumed, manager = :shown,
            coding = :assumed, average = :shown)
```

The results that are shown still depend on what was assumed. If the formulas are wrong, the 32 days are wrong as well. But that there **is** a delay, and that it moves to the project that matters less, doesn't need the exact numbers.
""")

# ╔═╡ 4dbb10f8-3201-4c68-8eff-18a3de0f500e
md"""
## 7. Three common mistakes

**The wrong unit.** Somebody reads *lines of code*, and puts in 10,000 instead of 10:
"""

# ╔═╡ 99deb4ce-cc7a-4860-846e-e5ba921b0296
2.4 * 10_000^1.05

# ╔═╡ f1c28832-69ce-4295-adaf-fafff455c139
md"""
That is 38,000 person-months, or more than 3,000 years for one person. This one is easy to see. But if you mix up months of work and months of time, the numbers look quite normal. So write the unit next to each number.

**Too many digits.** The formula says 26.928 person-months, and somebody writes that into a contract. The true value may be 13 or 54. Say *about 27*, and give the range.

**Dividing by people.** "It's 27 person-months, so 27 people can do it in one month." The formula doesn't say that. It says that 27 person-months take **about 9 months**, which makes 3 people. Work can only be shared out if it can be done at the same time, and if people don't need to talk to each other.

## Summary

- The model estimates the work from the size and the kind of a project, and the time from the work.
- Twice the size is more than twice the work, but far less than twice the time. The difference is people.
- Look up where the numbers of a model come from. Tests that expect the model's own results can't tell you that they are right.
- An early estimate can be wrong by a factor of 2 or 4. Give a range, and not a number.
- Your own finished projects are the best correction.
- What a model assumes, it can't prove. What it shows depends on what it assumes.

## If you want more

1. Write `my_estimate` for all three kinds of projects. With the old a = 2.0, small utilities were less work than applications of the same size. Up to what size?
2. Is it better to do one project of 50,000 lines, or five of 10,000, one after the other? Compare the work and the time. What does the formula not know about that?
3. Look for two finished projects of your own. Count their lines, guess the person-months, and compare them with the formula.

**Sources:** B. W. Boehm, *Software Engineering Economics*, Prentice-Hall, 1981, for the formulas; his article with the same title in *IEEE Transactions on Software Engineering*, SE-10(1), 1984, for how far off estimates are; and R. E. Fairley, *Software Engineering Concepts*, McGraw-Hill, 1985, from which the model took the formulas.

**Next:** now you know what a project asks for. In lesson 3, you find out what happens to it when it doesn't get that, and when people leave in the middle of the work. There, a project becomes a process, as in the first course: do its lessons 1, 3, 6 and 10 before you go on.
"""

# ╔═╡ Cell order:
# ╟─22a3e816-fbc3-4e85-a109-11fde81fad31
# ╟─d3abeee5-eef7-4763-bee1-f44bfd29b732
# ╟─77d0d0f5-8d8d-4f74-b1a0-609370cfc156
# ╟─506af679-7262-4a82-a52d-1b6f331a2772
# ╟─36904c59-3c5b-43da-bcae-d31b9717058f
# ╠═2af7dd32-96cd-4151-8ed7-7085b9cab311
# ╟─4b7ef0f4-13cf-43a8-8eb9-8f23e3e13b9f
# ╟─e734a8a1-d4d7-4c86-aa09-a85b6c3aa833
# ╟─4ba3599c-c05f-45e5-b2e9-ba7a6f517d2c
# ╟─01803fa7-8239-455d-97a0-d2d11ea13a20
# ╠═97731c8f-76fd-450d-b7e5-685bc9fe1428
# ╟─1599a7cf-dd6b-45cd-b2bf-2ad8e30af2b7
# ╟─4d724e57-831c-4af4-9933-8888a5c12a07
# ╟─372eaa6c-9f3f-43cf-a873-5e3446caa91e
# ╟─8a560101-2884-4259-a3d9-233b1966b4e3
# ╟─d67c7b09-8636-4320-96c7-4c59e0b2c3e9
# ╟─7e525ffc-bb11-42e5-a67a-f9b2f2c25f7b
# ╟─12ee0565-07f2-4b87-b675-40259a2e9b48
# ╠═c16dfefb-b60a-4678-8983-83086213134d
# ╟─37740660-5403-4a72-af47-5cb2d3fe73fc
# ╟─43128d15-45f1-4374-a1fe-cfb4c814202c
# ╟─1d5af70f-16ec-42b9-a29f-7f2558c0da80
# ╟─efe83991-74e5-483d-9676-0528d095a270
# ╟─968bc50c-9b7e-4013-a1b3-d389ab140f92
# ╠═4b9803cc-0558-4623-ac57-d24a6a9036f9
# ╟─ddcf9d4e-9080-44aa-ab72-442849ac6d9f
# ╟─ffa19e1c-9d7a-4749-ad12-d2f06cc2beda
# ╟─04ba9bc6-93cc-4f8f-bf4b-64aaf328c226
# ╠═10b198fd-1e64-45ae-9d09-e3eceee239b7
# ╟─e9ee9799-50d6-48cb-8616-6c775a41ec64
# ╟─9d6b564b-5b27-47ea-852d-969889ae540a
# ╟─4dbb10f8-3201-4c68-8eff-18a3de0f500e
# ╠═99deb4ce-cc7a-4860-846e-e5ba921b0296
# ╟─f1c28832-69ce-4295-adaf-fafff455c139
# ╟─daaab07c-0e95-454f-ad99-74c606f3cbfb
