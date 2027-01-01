### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Working backward from a question"
#> description = "Lesson 9 of Rules with Retiform: backward rules start from what you want to know, and only look for what helps to answer it"

using Markdown
using InteractiveUtils

# ╔═╡ d85ae231-2296-49c8-9b9b-2ebbc4ff78dc
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "09-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ 6ecf7f0c-c82e-4021-b942-ba74d19efad5
md"""
# Working backward from a question

*Rules with Retiform, lesson 9 of 10. About an hour.*

So far, your rules have started from the facts, and found everything that follows from them. But often, you only want to know **one** thing. Is Gus an ancestor of Emma? Can we bake a pie today? **How can rules answer a question, without working out everything else first?**

By the end you will be able to:

- follow a question back to the facts;
- write backward rules, and ask them something;
- choose between forward and backward.

**Before you start:** do lessons 1, 2 and 4. You need patterns, variables that two patterns share, and `no`.
"""

# ╔═╡ fb998e6f-be77-44b5-ab2c-d5ed5765eb38
TableOfContents(title = "Lesson 9")

# ╔═╡ ba41c808-1812-45b5-ae32-470b8988943d
md"""
## 1. Can we have a pie?

You want a pie. How do you find out if you can have one? You don't start with the flour, and think about everything that flour is good for. You start with the **pie**. For that, you need flour, apples and butter. Is there any flour? Yes. Apples? Yes. Butter? No, but you can make butter from milk. Is there any milk?

That is working **backward**: from the question, to smaller questions, until the facts answer them.
"""

# ╔═╡ df9432f4-c06f-48cd-b669-6f1326d6d5c9
show_tree()

# ╔═╡ f14ebc9f-5b10-486c-94c6-15562521af95
md"""
A rule for that is written the other way round. First comes what it **proves**, its **goal**. Then comes the arrow `<=`, and then what it needs:

```julia
@rule (pie, rules) begin
	have(pie)
<=
	have(flour)
	have(apples)
	have(butter)
end

@rule (butter, rules) begin
	have(butter)
<=
	have(milk)
end
```

Read the arrow as *if*: you have a pie **if** you have flour, and apples, and butter. There is no `@posit`. If everything that the rule needs is true, its goal is true as well, and becomes a fact.

## 2. Ask

The kitchen has three facts:

```julia
@facts (kitchen, rules) begin
	in_kitchen(flour)
	in_kitchen(milk)
	in_kitchen(apples)
end
```

And this rule says that you have what is in the kitchen. Its goal has a variable, so it can answer questions about any thing:

```julia
@rule (in_kitchen, rules) begin
	have(_thing)
<=
	in_kitchen(_thing)
end
```

You ask with `@check`:
"""

# ╔═╡ c5b51bde-3b83-4fd6-aa37-e58c84c83846
md"""
`@check` returns a list of answers. Each answer has the values of the variables, as in lesson 3. Our question has no variable, so if the answer is yes, there is one answer with nothing in it. If it is no, the list is empty. So you can write `isempty(…)` to find out.

With a variable, you get everything that fits. Change the question to `@check have(_what)`, and run the cell again.

### What the engine does

Here are all the questions that `have(pie)` leads to, and what the rules proved:
"""

# ╔═╡ 90f1e996-9102-490f-be92-f12e62991a9f
md"""
Each line of a recipe becomes a question of its own. And there are two rules that can prove `have(butter)`: the one about the kitchen, and the one about milk. One of them is enough.

### Exercise 1: follow the question

`recipes` has two more rules:

```julia
@rule (pancakes, rules) begin
	have(pancakes)
<=
	have(flour)
	have(milk)
	have(eggs)
end

@rule (eggs, rules) begin
	have(eggs)
<=
	hens(_count > 0)
end
```

There is no fact about hens. Somebody asks `@check have(pancakes)`. Which questions about `have` come up, in which order? The first one is there already.
"""

# ╔═╡ 1b28196b-4c1a-4629-8193-81f0cafc4f5b
my_questions = [:pancakes]

# ╔═╡ 5ca0392e-c377-4b7d-bb63-1afaadfb5b2d
check_questions(my_questions)

# ╔═╡ b72f8943-4175-403e-9fa9-d2c5ed834d23
solution(md"""
```julia
my_questions = [:pancakes, :flour, :milk, :eggs]
```

Nobody asks for apples or for butter, as they have nothing to do with pancakes. The pattern `hens(…)` is no question for other rules, as no rule can prove it. The engine just looks at the facts.
""")

# ╔═╡ 59d59a07-246a-426d-838d-cb3d20db5014
md"""
And this is what the engine does:
"""

# ╔═╡ 2d5dd3e2-1071-44a1-8e66-2c267f8d8d5b
md"""
## 3. A rule of your own

You can also borrow something. These are the facts about the neighbors:

```julia
@facts (neighbors, rules) begin
	owns(nina, eggs)
	owns(otto, honey)
	at_home(nina)
end
```

### Exercise 2: borrow it

Write a backward rule: you have a thing if somebody **owns** it, and is **at home**.
"""

# ╔═╡ c105f6e7-09a0-42e0-a21d-154daa291909
my_borrowing = let
	rules = Ruleset()
	# Your turn
	rules
end;

# ╔═╡ 276af08c-a7b0-480f-a9cc-06b5870ec457
check_borrow(my_borrowing)

# ╔═╡ 1a8d78ba-1cc1-49cc-ac66-31da51d002f2
solution(md"""
```julia
@rule (borrow, rules) begin
	have(_thing)
<=
	owns(_name, _thing)
	at_home(_name)
end
```
""")

# ╔═╡ c88ab60c-314f-4557-b0d8-47ad2de72ffd
md"""
Can we have pancakes now? Once your rule works, the answer is yes, as Nina has eggs:
"""

# ╔═╡ 63076468-d572-423c-bf39-1b442f301b5d
md"""
The recipe for pancakes doesn't know anything about neighbors. It asks for eggs, and does not care which rule finds them.

## 4. Questions that ask themselves

Back to the family of lesson 1, with facts such as `parent(emma, clara)`. We want to ask for **ancestors**. The first rule is easy: a parent is an ancestor.

### Exercise 3: further back

Write the second rule: an ancestor of a parent is an ancestor as well. Think about the order of the patterns. What does the rule know at the start, if somebody asks `ancestor(emma, _who)`?
"""

# ╔═╡ 32014a2e-529a-41f6-be7b-bd60f221b606
my_ancestors = let
	rules = Ruleset()
	@rule (parents, rules) begin
		ancestor(_person, _ancestor)
	<=
		parent(_person, _ancestor)
	end
	# Your turn: the second rule
	rules
end;

# ╔═╡ 0c54485e-53fa-4001-b272-eaf1004545e6
check_ancestors(my_ancestors)

# ╔═╡ 15f8514a-055b-433e-9b8e-dc9ea212148a
solution(md"""
```julia
@rule (further_back, rules) begin
	ancestor(_person, _ancestor)
<=
	parent(_person, _parent)
	ancestor(_parent, _ancestor)
end
```

If the question is about Emma, `_person` is known. So the first pattern finds her parents, Clara and David. Then the second one asks for the ancestors of Clara, and of David. That is the same kind of question, one step further back.
""")

# ╔═╡ 9fd4cd7a-5581-4459-aeb1-87132936a0e5
md"""
Once your rules work, `@check ancestor(emma, _who)` gives seven answers:
"""

# ╔═╡ dd589d09-81d1-4f82-b1ec-ea267253a76d
md"""
The rule asks a question that the same rule has to answer. That sounds as if it could go on for ever, but it doesn't. The engine remembers what has been asked, and never asks the same question twice.

(If you know the language **Prolog**: it also works backward. But there, rules like these can run for ever, if the patterns are in the wrong order.)

## 5. How much work is it?

Now to a village with 50 families that have nothing to do with each other. In each family, there are 8 people in one line: everybody is the child of the next. So each family has 7 + 6 + 5 + 4 + 3 + 2 + 1 = 28 pairs of a person and an ancestor.

### Exercise 4: forward and backward

We want to know the ancestors of the **youngest** person in the first family. How many facts about ancestors do the rules add

- forward, with the two rules of lesson 1?
- backward, with the two rules of exercise 3?
"""

# ╔═╡ 9a5e2e46-329c-4b02-85f8-615bcfd476f6
my_work = (forward = missing, backward = missing)

# ╔═╡ 4a7b1fb7-5f84-4a8e-b645-e5b8311ce02a
check_work(my_work)

# ╔═╡ 2b64fe91-46db-4290-bd25-7feba6d85049
solution(md"""
```julia
my_work = (forward = 1400, backward = 28)
```

Forward, it is 50 × 28. Backward, the rules ask for the ancestors of the youngest, which are 7. But for that, they ask for those of the parent, which are 6, and so on.
""")

# ╔═╡ a50ddd76-73de-43da-a5c0-0c65db941004
md"""
With more families, the difference grows:
"""

# ╔═╡ af29340f-0db3-4cbb-a451-705d23e38701
show_work()

# ╔═╡ 0690459f-32d7-4ad1-ac19-7cfdd477a3c3
md"""
So is backward always better? No. This is the village with 50 families again. But now we want to know the ancestors of **everybody**, with `@check ancestor(_person, _ancestor)`:
"""

# ╔═╡ 5eabf9e2-e31e-40d1-8fa0-4db0d196bb7c
show_everybody()

# ╔═╡ 82c63ce2-8014-442d-be10-6a2f0e1f5051
md"""
The facts are the same, and the backward rules run more often, as they prove some facts again for another question. If you need everything anyway, a question saves nothing.

## 6. When to use which

| | Forward `=>` | Backward `<=` |
|:--|:--|:--|
| **Starts from** | the facts | a question |
| **Finds** | everything that follows | what helps to answer |
| **Good for** | news that somebody has to react to | a few questions about many facts |

### Exercise 5: choose

Write `:forward` or `:backward` for each of these:

- **smoke**: A smoke detector gets a new measurement each second, and has to sound the alarm by itself.
- **visa**: A travel agent's web page says if this customer needs a visa for that country.
- **library**: Every night, a library writes letters for all books that are late.
- **archive**: An archive has facts about a million people, and visitors ask if two of them are related.
"""

# ╔═╡ 6b87db3b-3e5d-4d74-9755-8fc7ff3888a4
my_choices = (smoke = missing, visa = missing, library = missing, archive = missing)

# ╔═╡ bfdfc38b-3493-493d-8d68-96bf3de57d67
check_choices(my_choices)

# ╔═╡ 7004b248-c92b-4f5e-9ad1-69c5f853dc5c
solution(md"""
```julia
my_choices = (smoke = :forward, visa = :backward,
              library = :forward, archive = :backward)
```
""")

# ╔═╡ 281f4f32-38e2-416b-bcab-3afde6d8349c
md"""
### Both together

You don't have to choose one for the whole program. If a **forward** rule has a pattern that a backward rule can prove, the engine asks the question by itself. Tonight, Ann wants pie, and Ben wants pancakes:

```julia
@rule (serve, rules) begin
	guest(_name, _dish)
	have(_dish)
=>
	@posit serve(_name, _dish)
end

@rule (sorry, rules) begin
	guest(_name, _dish)
	no(have(_dish))
=>
	@posit sorry(_name, _dish)
end
```
"""

# ╔═╡ 3c16c0ff-057c-4e8b-8195-c4acd0f342a2
md"""
Nobody has written `@check`. The two forward rules needed to know about the pie and the pancakes, so the engine asked. It also finishes all questions **before** a forward rule runs. So `no(have(…))` isn't true just because nobody has looked yet.

## 7. Three common mistakes

**Waiting for an answer without a question.** Somebody activates the kitchen and the recipes, and starts the engine with `start_inference()`. Then they look for facts about `have`:
"""

# ╔═╡ 01bf0a42-6a72-421a-9fe6-14497cc70d6c
md"""
There is no error, but no rule has run. Backward rules do nothing until somebody asks.

**A goal with a variable that nobody knows.** "On a birthday, everybody likes cake":

```julia
@rule (birthday, rules) begin
	likes(_who, cake)
<=
	birthday(_day)
end
```

Today is a birthday. Does Emma like cake, `@check likes(emma, cake)`?
"""

# ╔═╡ 6cea6d25-1bea-4c93-bb2e-669ad0043bb1
md"""
And **who** likes cake, `@check likes(_who, cake)`?
"""

# ╔═╡ 34612c40-06f1-4217-a2da-cb06fb47f044
md"""
The first question brings the name with it. The second one doesn't, and the rule can't say who *everybody* is. So each variable of the goal should also be in a pattern below the arrow, such as `person(_who)`.

**Taking "no" for the truth.** An empty list means that the rules can't **prove** it. Perhaps there is honey in the cupboard, and nobody has written it down. For a kitchen, that is fine. For a question such as "Is this mushroom safe?", it isn't.

## Summary

- A backward rule starts with its goal. After `<=` comes what has to be true for it.
- `@check` asks a question. It returns a list with the values of the variables, and an empty list means no.
- A question leads to smaller questions, until the facts answer them. What has nothing to do with it is never looked at.
- Start with patterns that already know something from the question.
- Forward is for news, and backward is for questions. In one program, you can have both.
- "No" means: not as far as the rules know.

## If you want more

1. Ask the village the other way round: of whom is the oldest person an ancestor? Is your rule of exercise 3 still good at that?
2. Turn the rules about Fizz Buzz into backward rules, so that you can ask `@check say(15, _what)`. Is that better?
3. Write rules that say if two people are related, which means that they have an ancestor in common. Then ask about two people of the family.

**Next:** in the last lesson, you get a set of rules that somebody else has written, to find out what is wrong with a reactor. Two of its rules can never run. Will you find them?
"""

# ╔═╡ 3cc12652-70c1-4e66-8d1c-a10d954e3166
# What is in the kitchen
kitchen = let
	rules = Ruleset()
	@facts (kitchen, rules) begin
		in_kitchen(flour)
		in_kitchen(milk)
		in_kitchen(apples)
	end
	rules
end;

# ╔═╡ 44ca37b2-78a4-43b7-9c3f-3bef9b44d6af
# The backward rules of parts 1 and 2
recipes = let
	rules = Ruleset()
	@rule (in_kitchen, rules) begin
		have(_thing)
	<=
		in_kitchen(_thing)
	end
	@rule (pie, rules) begin
		have(pie)
	<=
		have(flour)
		have(apples)
		have(butter)
	end
	@rule (butter, rules) begin
		have(butter)
	<=
		have(milk)
	end
	@rule (pancakes, rules) begin
		have(pancakes)
	<=
		have(flour)
		have(milk)
		have(eggs)
	end
	@rule (eggs, rules) begin
		have(eggs)
	<=
		hens(_count > 0)
	end
	rules
end;

# ╔═╡ 9892431e-6308-4de0-bbb6-b7778f52ba78
my_answer = @inference begin
	activate(kitchen)
	activate(recipes)
	@check have(pie)
end

# ╔═╡ 4a13faf1-1211-420d-8a31-1b2320dc86c4
show_answer(my_answer)

# ╔═╡ d0eec41b-3381-43fc-b5bf-16e9860db0b4
show_thinking(:have, :pie, kitchen, recipes)

# ╔═╡ e9738554-656d-4d32-9935-fb620aabb9e4
show_thinking(:have, :pancakes, kitchen, recipes)

# ╔═╡ e58b83a2-3537-4831-ad85-e674988f3c2f
show_facts((:have,), kitchen, recipes)

# ╔═╡ a6e47704-251b-432f-8d52-7aa4a2144aac
# What the neighbors own
neighbors = let
	rules = Ruleset()
	@facts (neighbors, rules) begin
		owns(nina, eggs)
		owns(otto, honey)
		at_home(nina)
	end
	rules
end;

# ╔═╡ 0b700bb6-8622-4b90-a44e-a61f51645931
show_question(:have, (:pancakes,), kitchen, recipes, neighbors, my_borrowing)

# ╔═╡ ee8113ad-8006-47cf-99b6-de1f89c0d9b7
# The family of lesson 1
people = let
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
	rules
end;

# ╔═╡ ea06c4b7-6b4a-48a1-9255-d40caa1f525a
show_question(:ancestor, (:emma, :_who), people, my_ancestors)

# ╔═╡ 814937cf-da52-417e-8e18-21df28e89e9d
# What the guests want
guests = let
	rules = Ruleset()
	@facts (guests, rules) begin
		guest(ann, pie)
		guest(ben, pancakes)
	end
	rules
end;

# ╔═╡ 0a6b7394-ae16-449f-a9b8-524b5c0cda79
# The forward rules of part 6
menu = let
	rules = Ruleset()
	@rule (serve, rules) begin
		guest(_name, _dish)
		have(_dish)
	=>
		@posit serve(_name, _dish)
	end
	@rule (sorry, rules) begin
		guest(_name, _dish)
		no(have(_dish))
	=>
		@posit sorry(_name, _dish)
	end
	rules
end;

# ╔═╡ 07ae8192-7985-45ce-9fb8-7fde0f5f34f8
show_facts((:serve, :sorry), kitchen, recipes, guests, menu)

# ╔═╡ cfe92a34-ad3a-460e-898a-7ab927cce759
# The second common mistake
party = let
	rules = Ruleset()
	@facts (today, rules) begin
		birthday(today)
	end
	@rule (birthday, rules) begin
		likes(_who, cake)
	<=
		birthday(_day)
	end
	rules
end;

# ╔═╡ 46d7e096-0c2a-426d-b215-57eafca25a40
show_question(:likes, (:emma, :cake), party)

# ╔═╡ 79bfbe47-b675-4aac-93c1-aca6869fb64c
show_question(:likes, (:_who, :cake), party)

# ╔═╡ Cell order:
# ╟─6ecf7f0c-c82e-4021-b942-ba74d19efad5
# ╟─fb998e6f-be77-44b5-ab2c-d5ed5765eb38
# ╟─ba41c808-1812-45b5-ae32-470b8988943d
# ╟─df9432f4-c06f-48cd-b669-6f1326d6d5c9
# ╟─f14ebc9f-5b10-486c-94c6-15562521af95
# ╠═9892431e-6308-4de0-bbb6-b7778f52ba78
# ╟─4a13faf1-1211-420d-8a31-1b2320dc86c4
# ╟─c5b51bde-3b83-4fd6-aa37-e58c84c83846
# ╟─d0eec41b-3381-43fc-b5bf-16e9860db0b4
# ╟─90f1e996-9102-490f-be92-f12e62991a9f
# ╠═1b28196b-4c1a-4629-8193-81f0cafc4f5b
# ╟─5ca0392e-c377-4b7d-bb63-1afaadfb5b2d
# ╟─b72f8943-4175-403e-9fa9-d2c5ed834d23
# ╟─59d59a07-246a-426d-838d-cb3d20db5014
# ╟─e9738554-656d-4d32-9935-fb620aabb9e4
# ╟─2d5dd3e2-1071-44a1-8e66-2c267f8d8d5b
# ╠═c105f6e7-09a0-42e0-a21d-154daa291909
# ╟─276af08c-a7b0-480f-a9cc-06b5870ec457
# ╟─1a8d78ba-1cc1-49cc-ac66-31da51d002f2
# ╟─c88ab60c-314f-4557-b0d8-47ad2de72ffd
# ╟─0b700bb6-8622-4b90-a44e-a61f51645931
# ╟─63076468-d572-423c-bf39-1b442f301b5d
# ╠═32014a2e-529a-41f6-be7b-bd60f221b606
# ╟─0c54485e-53fa-4001-b272-eaf1004545e6
# ╟─15f8514a-055b-433e-9b8e-dc9ea212148a
# ╟─9fd4cd7a-5581-4459-aeb1-87132936a0e5
# ╟─ea06c4b7-6b4a-48a1-9255-d40caa1f525a
# ╟─dd589d09-81d1-4f82-b1ec-ea267253a76d
# ╠═9a5e2e46-329c-4b02-85f8-615bcfd476f6
# ╟─4a7b1fb7-5f84-4a8e-b645-e5b8311ce02a
# ╟─2b64fe91-46db-4290-bd25-7feba6d85049
# ╟─a50ddd76-73de-43da-a5c0-0c65db941004
# ╟─af29340f-0db3-4cbb-a451-705d23e38701
# ╟─0690459f-32d7-4ad1-ac19-7cfdd477a3c3
# ╟─5eabf9e2-e31e-40d1-8fa0-4db0d196bb7c
# ╟─82c63ce2-8014-442d-be10-6a2f0e1f5051
# ╠═6b87db3b-3e5d-4d74-9755-8fc7ff3888a4
# ╟─bfdfc38b-3493-493d-8d68-96bf3de57d67
# ╟─7004b248-c92b-4f5e-9ad1-69c5f853dc5c
# ╟─281f4f32-38e2-416b-bcab-3afde6d8349c
# ╟─07ae8192-7985-45ce-9fb8-7fde0f5f34f8
# ╟─3c16c0ff-057c-4e8b-8195-c4acd0f342a2
# ╟─e58b83a2-3537-4831-ad85-e674988f3c2f
# ╟─01bf0a42-6a72-421a-9fe6-14497cc70d6c
# ╟─46d7e096-0c2a-426d-b215-57eafca25a40
# ╟─6cea6d25-1bea-4c93-bb2e-669ad0043bb1
# ╟─79bfbe47-b675-4aac-93c1-aca6869fb64c
# ╟─34612c40-06f1-4217-a2da-cb06fb47f044
# ╟─d85ae231-2296-49c8-9b9b-2ebbc4ff78dc
# ╟─3cc12652-70c1-4e66-8d1c-a10d954e3166
# ╟─44ca37b2-78a4-43b7-9c3f-3bef9b44d6af
# ╟─a6e47704-251b-432f-8d52-7aa4a2144aac
# ╟─ee8113ad-8006-47cf-99b6-de1f89c0d9b7
# ╟─814937cf-da52-417e-8e18-21df28e89e9d
# ╟─0a6b7394-ae16-449f-a9b8-524b5c0cda79
# ╟─cfe92a34-ad3a-460e-898a-7ab927cce759
