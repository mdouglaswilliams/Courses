### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Project: diagnose a reactor, and find the rules that can never run"
#> description = "Lesson 10 of Rules with Retiform: read a larger set of rules that somebody else has written, explain what it concludes, test its rules and repair it"

using Markdown
using InteractiveUtils

# ╔═╡ 1a3d12d2-52ea-491e-9dc4-d404240cc191
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using Retiform
	using PlutoUI: TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "watch.jl"))
	include(joinpath(@__DIR__, "10-checks.jl"))
	using .Tools, .Watch, .Checks
end;

# ╔═╡ d50d289a-fd51-4dab-ba87-b37c30f75ca6
md"""
# Project: diagnose a reactor

*Rules with Retiform, lesson 10 of 10. About an hour.*

An alarm goes off in the control room of a nuclear power plant. Somebody has written rules that read the instruments and say what has happened. They have been in use for a while, and nobody has complained. But two of the rules have **never** run, and they never will. **How do you find a rule that can't run, if nothing ever goes wrong?**

By the end you will be able to:

- read a set of rules that you haven't written;
- explain how it came to a conclusion;
- test the rules, and not only their results.

**Before you start:** do lessons 1, 2, 6 and 7. You need facts with fields, `@modify`, and what a priority does.

!!! warning "Not for a real reactor"
    The rules come from a small teaching program of 1984, which was based on a research paper of 1982. They are much too simple to be used for anything real. The story about the control room is made up.
"""

# ╔═╡ f41141f0-45e8-486d-9238-72c36fdfba13
TableOfContents(title = "Lesson 10")

# ╔═╡ 4130c02f-eb9f-4382-91a8-d36b87b44cad
md"""
## 1. The control room

You don't have to know how a reactor works. These are the parts that the rules speak of:

| In the rules | What it is |
|:--|:--|
| `pcs` | the **primary cooling system**: water that takes the heat out of the reactor |
| `sg` | the **steam generator**: here the hot water heats other water, which becomes steam |
| `feedwater` | the water that flows into the steam generator |
| `steam` | the steam that flows out of it, to the turbine |
| `hpis` | the **high pressure injection system**: pumps that push more water into the reactor in an emergency |
| `containment` | the thick building around all of it |

There are four accidents that the rules can recognize:

- **loss of feedwater**: no new water comes in;
- **steam line break**: the steam escapes from its pipe;
- **tube rupture**: water from the reactor leaks into the steam generator;
- **loss of coolant**: water from the reactor leaks into the building.

The control room has eight readings. Three are **levels** from 1 to 100. Four are **changes** during the last minutes, up or down. And the pumps of the hpis are on or off. As facts, they look like this:

```julia
reading(system=steam, name=flow, number=80, value=unknown)
reading(system=sg, name=level, change=-8, trend=unknown)
reading(system=hpis, name=status, value=off)
```

## 2. The rules

The program works in two phases. A fact says which one it is: `task(goal=classify)` or `task(goal=diagnose)`.

**The first phase turns numbers into words.** There are six rules like these two:

```julia
@rule (low, rules) begin
	task(goal=classify)
	_reading = reading(number=_number < 33, value=unknown)
=>
	@modify _reading value=low
end

@rule (increasing, rules) begin
	task(goal=classify)
	_reading = reading(change=_change > 3, trend=unknown)
=>
	@modify _reading trend=increasing
end
```

| | | | |
|:--|:--|:--|:--|
| **Level** | below 33: `low` | 33 to 66: `nominal` | above 66: `high` |
| **Change** | below −3: `decreasing` | −3 to 3: `steady` | above 3: `increasing` |

When all readings have their words, a rule with a low priority starts the next phase:

```julia
@rule (classified, rules, priority = -10) begin
	_task = task(goal=classify)
=>
	@modify _task goal=diagnose
end
```

**The second phase finds out what happened.** Four rules look for problems, and add a **finding** for each:

```julia
@rule (rule_1, rules) begin
	task(goal=diagnose)
	reading(system=pcs, name=pressure, trend=decreasing)
	reading(system=hpis, name=status, value=on)
=>
	@posit finding(system=pcs, problem=integrity)
end

@rule (rule_2, rules) begin
	task(goal=diagnose)
	reading(system=pcs, name=temperature, trend=increasing)
=>
	@posit finding(system=pcs, problem=heat_transfer)
end

@rule (rule_3, rules) begin
	task(goal=diagnose)
	reading(system=sg, name=level, trend=decreasing)
=>
	@posit finding(system=sg, problem=inventory)
end

@rule (rule_4, rules) begin
	task(goal=diagnose)
	reading(system=containment, name=radiation, value=high)
	reading(system=containment, name=pressure, value=high)
=>
	@posit finding(system=containment, problem=integrity)
end
```

A problem with the `integrity` means that something may be leaking. With `heat_transfer`, the heat doesn't get out of the reactor as it should. And `inventory` is the amount of water.

Five rules conclude an **accident** from the findings and the readings. Then the program is finished:

```julia
@rule (rule_5, rules) begin
	_task = task(goal=diagnose)
	finding(system=pcs, problem=heat_transfer)
	reading(system=feedwater, name=flow, value=low)
=>
	@posit accident(loss_of_feedwater)
	@modify _task goal=finished
end

@rule (rule_6, rules) begin
	_task = task(goal=diagnose)
	finding(system=sg, problem=inventory)
	reading(system=feedwater, name=flow, value=low)
=>
	@posit accident(loss_of_feedwater)
	@modify _task goal=finished
end

@rule (rule_7, rules) begin
	_task = task(goal=diagnose)
	finding(system=pcs, problem=integrity)
	finding(system=containment, problem=integrity)
=>
	@posit accident(loss_of_coolant)
	@modify _task goal=finished
end

@rule (rule_8, rules) begin
	_task = task(goal=diagnose)
	finding(system=pcs, problem=integrity)
	reading(system=sg, name=level, trend=increasing)
=>
	@posit accident(tube_rupture)
	@modify _task goal=finished
end

@rule (rule_9, rules) begin
	_task = task(goal=diagnose)
	finding(system=sg, problem=inventory)
	reading(system=steam, name=flow, value=high)
=>
	@posit accident(steam_line_break)
	@modify _task goal=finished
end
```

And if none of them can run, `no_diagnosis` has a low priority, and says `accident(unknown)`.

### Exercise 1: be the program

Here is what the control room shows:
"""

# ╔═╡ a5571bcb-6dd9-4907-8fea-d63bc95849c3
show_case(pcs_pressure = -12, pcs_temperature = 2, sg_level = -8, steam_flow = 80)

# ╔═╡ 00f0851a-03ed-4a3d-b2f2-874be20652c3
md"""
Which of the rules 1 to 9 run, in which order? And which accident do they conclude?
"""

# ╔═╡ 8c9b5906-6ba0-43c2-8c51-a95091a1844b
my_diagnosis = (rules = missing, accident = missing)

# ╔═╡ 5398e0e1-25d6-4b28-9a82-b1b796dbf339
check_diagnosis(my_diagnosis)

# ╔═╡ 7677520f-d8e8-4811-ad8d-70dcffa8c15a
solution(md"""
```julia
my_diagnosis = (rules = [3, 9], accident = :steam_line_break)
```

The level in the steam generator is decreasing, so rule 3 finds a problem with its inventory. The steam flow is high, so rule 9 concludes that the steam line has broken.
""")

# ╔═╡ 9beaa41b-2e21-45c1-b885-95e05a63da92
md"""
## 3. Why does it say that?

If a program says that there is an accident, the next question is: **why?** With rules, you can answer that. Each step has the facts that the rule used. This is another case, in which the program concludes a tube rupture:
"""

# ╔═╡ e8600986-d56b-4b1f-9a8b-2aed7e7550a5
show_case(pcs_pressure = -12, hpis = :on, sg_level = 9, feedwater_flow = 20)

# ╔═╡ 598c3551-6d4f-4c96-aa05-1bb1c53eaf98
md"""
### Exercise 2: explain it

An inspector wants to know which **readings** led to this conclusion. A finding isn't a reading, so follow it back. The names are `:containment_radiation`, `:containment_pressure`, `:feedwater_flow`, `:pcs_pressure`, `:pcs_temperature`, `:sg_level`, `:steam_flow` and `:hpis`.
"""

# ╔═╡ 70f0decd-46b3-42e7-8142-131a7a2653c0
my_reasons = []

# ╔═╡ 1ca09113-c637-4fb4-b6a6-165f3007228c
check_reasons(my_reasons)

# ╔═╡ 8efe6e64-a656-47e7-bdd3-5dae3838bfdd
solution(md"""
```julia
my_reasons = [:pcs_pressure, :hpis, :sg_level]
```

`rule_8` used the level in the steam generator, and a finding. The finding comes from `rule_1`, which used the pressure and the pumps.
""")

# ╔═╡ 71889675-5ffd-45f5-bcdb-96a0bdb6c5d5
md"""
## 4. Test the rules

The program has given two good answers. Is it correct? You only know about the rules that have run so far: 1, 3, 8 and 9. To test the others, you need cases that make them run.

`readings(…)` makes a case. You name what is different, and everything else is normal. The control room of exercise 1 is:

```julia
readings(pcs_pressure = -12, pcs_temperature = 2, sg_level = -8, steam_flow = 80)
```

### Exercise 3: make them run

Write a list of cases in which as many of the nine rules run as possible. The table below shows how far you are. To start, put the cases of exercises 1 and 2 into the list.
"""

# ╔═╡ a4a6f944-2441-48da-ba2a-c8bf0df45bd1
my_cases = [
	readings(),
]

# ╔═╡ 3f663add-6b80-4fc3-ad59-6d9258ad3c67
solution(md"""
```julia
my_cases = [
	readings(pcs_pressure = -10, hpis = :on, sg_level = 10),
	readings(pcs_temperature = 10, feedwater_flow = 20),
	readings(sg_level = -10, feedwater_flow = 20),
	readings(sg_level = -10, steam_flow = 80),
]
```

Each accident ends the program. So you need a case for each of the rules 5, 6, 8 and 9.
""")

# ╔═╡ bf483b15-f049-4584-8f0e-09c41b9ad867
md"""
### Every case there is

Perhaps you just haven't found the right case for the last two rules. How can you be sure? For the rules, a level is only low, nominal or high, a change is only down, steady or up, and the pumps are off or on. So there are not that many different cases:

3 × 3 × 3 levels, times 3 × 3 × 3 × 3 changes, times 2 for the pumps = **4,374**

A computer can try them all. It takes a few seconds:
"""

# ╔═╡ 9d60f23f-2f5c-4396-b6d7-b49cdee4124d
md"""
So it wasn't you. `rule_4` and `rule_7` don't run in any case.

## 5. Why can't they?

Nothing is wrong with the syntax, and there is no error. To find the reason, take a rule that never runs, and ask about each of its patterns: **what could make this true?** Is there a fact like that at the start? If not, which rule adds one?

### Exercise 4: find the reason

One of the two rules is **broken**: it asks something of a reading that can never be true. The other one has nothing wrong with it, but it is **waiting** for what the broken one should add. Which is which, and which reading is it? The names of the readings are those of exercise 2.
"""

# ╔═╡ 9d706678-8d0d-4b84-bac0-34c4c35080cd
my_reason = (broken = missing, reading = missing, waiting = missing)

# ╔═╡ 1283a0b0-2ebd-4551-ac05-c536540d6458
check_reason(my_reason)

# ╔═╡ bbe07432-08ff-4eb7-bb90-6d3e649c3413
solution(md"""
```julia
my_reason = (broken = :rule_4, reading = :containment_pressure,
             waiting = :rule_7)
```

`rule_4` asks for a containment pressure with `value=high`. But that reading is a change, so it has a `trend` and no `value`.
""")

# ╔═╡ ecec59a5-03f5-4367-9bf8-ff29eeacefe5
md"""
This mistake is not a trick for this lesson. It was already in the program of 1984.

A template, as in lesson 7, would not have found it. It finds fields that don't exist, and `value` does exist. It's just that this reading doesn't use it.

## 6. Repair it

What did the author mean? There are two ways to make the rule work. The control room could measure the **level** of the containment pressure, or the rule could look at its **trend**. Only somebody who knows reactors can say which is right. A test can't. Here, we have to take what the control room has, so the rule should run if the pressure is **increasing**.

### Exercise 5: a rule that can run

This is the old `rule_4`. Change it.
"""

# ╔═╡ 8cab9a28-a9c2-4096-80ec-07297a497afd
my_rule_4 = let
	rules = Ruleset()
	@rule (rule_4, rules) begin
		task(goal=diagnose)
		reading(system=containment, name=radiation, value=high)
		reading(system=containment, name=pressure, value=high)
	=>
		@posit finding(system=containment, problem=integrity)
	end
	rules
end;

# ╔═╡ 2c855189-4de8-4aa3-9cad-5a3715793103
solution(md"""
```julia
@rule (rule_4, rules) begin
	task(goal=diagnose)
	reading(system=containment, name=radiation, value=high)
	reading(system=containment, name=pressure, trend=increasing)
=>
	@posit finding(system=containment, problem=integrity)
end
```

Only the last field of one pattern is different. `rule_7` doesn't have to change at all.
""")

# ╔═╡ 1a2f7f75-dbb4-42b1-90c8-da92a4460249
md"""
### Has anything else changed?

A repair can also break something. So run all 4,374 cases again, with the repaired rule, and compare what the program says:
"""

# ╔═╡ 1722495e-6e54-4692-a058-e40ef2c0d940
md"""
In 36 cases, the program used to say that it didn't know, and now it says that the reactor is losing its coolant. Everything else is as it was. That is what you want to see after a repair.

## 7. Two accidents at once

But look at this case. The repaired `rule_4` is in place, and the readings fit **two** accidents, a loss of coolant and a tube rupture:
"""

# ╔═╡ 6c9dcef1-5129-4702-a5d0-2b7440a1ecb6
md"""
After `rule_1`, both `rule_7` and `rule_8` are ready. The engine takes one of them, and that one finishes the task. So the other one leaves the agenda, and nobody hears of a loss of coolant. The patterns of `rule_7` fit in 81 cases. In 36 of them, that is what the program says. In the other 45, it reports another accident.

Your test of exercise 3 would not have told you, as all of the rules do run. You find it if you ask another question: **does the program say everything that it knows?** It is easy to repair, if you let the accident rules leave the task alone. That is the first task under "If you want more".

## 8. Three common mistakes

**Taking silence for good news.** Before the repair, this is what the program did with a loss of coolant:
"""

# ╔═╡ faefe17b-0966-4c96-8445-e94182f6efb5
md"""
"Unknown" looks like a careful answer. But one rule was broken, and nobody could see it. If a program can say "I don't know", look at when it says so.

**Believing that a rule is right because it runs.** Somebody has mixed up two flows in `rule_9`:

```julia
@rule (rule_9, rules) begin
	_task = task(goal=diagnose)
	finding(system=sg, problem=inventory)
	reading(system=feedwater, name=flow, value=high)
=>
	@posit accident(steam_line_break)
	@modify _task goal=finished
end
```

It runs in many cases, so a table like the one in part 4 looks fine. But here are the readings of exercise 1 again:
"""

# ╔═╡ 41e63417-f9c8-46a2-8e8d-91202c69fa19
md"""
The steam line has broken, and the program doesn't know it. So for each rule, you need a case where you know the right answer **before** you run it.

**Making a rule run at any price.** Somebody just deletes the pattern with the pressure from `rule_4`. Now it runs, and it finds the loss of coolant. But it also runs here, where the radiation is high and the pressure of the building is normal:
"""

# ╔═╡ 5cb8788b-338f-4572-b9f6-c5de28b1a515
md"""
That is a false alarm. Test when a rule should run, and also when it should **not**.

## Summary

- Rules fail silently. One that can't run gives no error, and the program just says less.
- So count which rules run in your tests. If one never does, find out why.
- Ask of each pattern: which fact, or which rule, could make this true? A rule that waits for a broken one never runs either.
- If there are only so many different cases, try all of them.
- After a repair, compare all results with those from before.
- Running isn't the same as being right. That needs cases with known answers, and somebody who knows the subject.

## If you want more

1. Let the program report **all** accidents that fit, and not only the first. Which rules do you have to change, and when is the program finished? Take care that it doesn't say `unknown` as well.
2. Find suspicious rules without running them. Write down which fields each reading has, and which findings each rule adds. Then write a function that compares every pattern with these lists. `diagnosis.rules` is the list of rules, each rule has `preconditions`, and each of those has a `match_pattern`.
3. Turn rules 1 to 9 into backward rules, as in lesson 9. Then you can ask `@check accident(tube_rupture)`. Does the broken `rule_4` show up sooner?

**That was the last lesson of this course.** You can write rules, control when they run, ask them questions, and find out which of them don't work. Now take a problem of your own: something with many exceptions, that you would otherwise write with a lot of `if`. **Next:** the third course, *Why are software projects late?*, joins rules with a simulation: the rules decide who works on what.
"""

# ╔═╡ 1d88b1d0-a979-4a58-8420-258570cf150c
# The rules of the first phase
classification = let
	rules = Ruleset()
	@rule (low, rules) begin
		task(goal=classify)
		_reading = reading(number=_number < 33, value=unknown)
	=>
		@modify _reading value=low
	end
	@rule (increasing, rules) begin
		task(goal=classify)
		_reading = reading(change=_change > 3, trend=unknown)
	=>
		@modify _reading trend=increasing
	end
	@rule (nominal, rules) begin
		task(goal=classify)
		_reading = reading(number=33 <= _number <= 66, value=unknown)
	=>
		@modify _reading value=nominal
	end
	@rule (high, rules) begin
		task(goal=classify)
		_reading = reading(number=_number > 66, value=unknown)
	=>
		@modify _reading value=high
	end
	@rule (decreasing, rules) begin
		task(goal=classify)
		_reading = reading(change=_change < -3, trend=unknown)
	=>
		@modify _reading trend=decreasing
	end
	@rule (steady, rules) begin
		task(goal=classify)
		_reading = reading(change=-3 <= _change <= 3, trend=unknown)
	=>
		@modify _reading trend=steady
	end
	@rule (classified, rules, priority = -10) begin
		_task = task(goal=classify)
	=>
		@modify _task goal=diagnose
	end
	rules
end;

# ╔═╡ 6ad481ce-384d-444f-8605-dd721b78758d
# The rules of the second phase
diagnosis = let
	rules = Ruleset()
	@rule (rule_1, rules) begin
		task(goal=diagnose)
		reading(system=pcs, name=pressure, trend=decreasing)
		reading(system=hpis, name=status, value=on)
	=>
		@posit finding(system=pcs, problem=integrity)
	end
	@rule (rule_2, rules) begin
		task(goal=diagnose)
		reading(system=pcs, name=temperature, trend=increasing)
	=>
		@posit finding(system=pcs, problem=heat_transfer)
	end
	@rule (rule_3, rules) begin
		task(goal=diagnose)
		reading(system=sg, name=level, trend=decreasing)
	=>
		@posit finding(system=sg, problem=inventory)
	end
	@rule (rule_4, rules) begin
		task(goal=diagnose)
		reading(system=containment, name=radiation, value=high)
		reading(system=containment, name=pressure, value=high)
	=>
		@posit finding(system=containment, problem=integrity)
	end
	@rule (rule_5, rules) begin
		_task = task(goal=diagnose)
		finding(system=pcs, problem=heat_transfer)
		reading(system=feedwater, name=flow, value=low)
	=>
		@posit accident(loss_of_feedwater)
		@modify _task goal=finished
	end
	@rule (rule_6, rules) begin
		_task = task(goal=diagnose)
		finding(system=sg, problem=inventory)
		reading(system=feedwater, name=flow, value=low)
	=>
		@posit accident(loss_of_feedwater)
		@modify _task goal=finished
	end
	@rule (rule_7, rules) begin
		_task = task(goal=diagnose)
		finding(system=pcs, problem=integrity)
		finding(system=containment, problem=integrity)
	=>
		@posit accident(loss_of_coolant)
		@modify _task goal=finished
	end
	@rule (rule_8, rules) begin
		_task = task(goal=diagnose)
		finding(system=pcs, problem=integrity)
		reading(system=sg, name=level, trend=increasing)
	=>
		@posit accident(tube_rupture)
		@modify _task goal=finished
	end
	@rule (rule_9, rules) begin
		_task = task(goal=diagnose)
		finding(system=sg, problem=inventory)
		reading(system=steam, name=flow, value=high)
	=>
		@posit accident(steam_line_break)
		@modify _task goal=finished
	end
	@rule (no_diagnosis, rules, priority = -10) begin
		_task = task(goal=diagnose)
	=>
		@posit accident(unknown)
		@modify _task goal=finished
	end
	rules
end;

# ╔═╡ d0a45546-c6ff-4dda-8d45-5e5b0a8900e4
program = (classification, diagnosis);

# ╔═╡ 46df1185-2c83-4c56-a640-da3aa076be1f
show_steps(program; pcs_pressure = -12, hpis = :on, sg_level = 9, feedwater_flow = 20)

# ╔═╡ 9ba8c16e-7a63-49a3-9fad-4c394634b6c7
check_cases(program, my_cases)

# ╔═╡ 922875e5-9de6-4a82-b7d1-b8e699347ad0
show_coverage(program, my_cases)

# ╔═╡ 4366c75d-4364-4d3e-9f0d-5f51d304109e
check_repair(program, my_rule_4)

# ╔═╡ 7aad43e8-c2f0-4074-a39e-a65a189ef13e
show_steps(program; pcs_pressure = -10, hpis = :on, containment_radiation = 90, containment_pressure = 10)

# ╔═╡ 1c01a565-e04e-4905-8167-e5468e2fb658
# The repaired rule
new_rule_4 = let
	rules = Ruleset()
	@rule (rule_4, rules) begin
		task(goal=diagnose)
		reading(system=containment, name=radiation, value=high)
		reading(system=containment, name=pressure, trend=increasing)
	=>
		@posit finding(system=containment, problem=integrity)
	end
	rules
end;

# ╔═╡ 47cb6ca5-10d6-4d71-8fb6-6b8eb27002f1
# The second common mistake
mixed_rule_9 = let
	rules = Ruleset()
	@rule (rule_9, rules) begin
		_task = task(goal=diagnose)
		finding(system=sg, problem=inventory)
		reading(system=feedwater, name=flow, value=high)
	=>
		@posit accident(steam_line_break)
		@modify _task goal=finished
	end
	rules
end;

# ╔═╡ 378bd727-551d-4973-87d9-70cbd128f2c5
# The third one
short_rule_4 = let
	rules = Ruleset()
	@rule (rule_4, rules) begin
		task(goal=diagnose)
		reading(system=containment, name=radiation, value=high)
	=>
		@posit finding(system=containment, problem=integrity)
	end
	rules
end;

# ╔═╡ 2008e9fc-9b54-442d-9368-01e6ca8b5896
begin
	repaired = with_rule(program, :rule_4, new_rule_4)
	mixed_up = with_rule(program, :rule_9, mixed_rule_9)
	too_eager = with_rule(program, :rule_4, short_rule_4)
end;

# ╔═╡ 4e460f49-522e-4a3a-b9ab-11ee181f4554
show_steps(repaired; pcs_pressure = -10, hpis = :on, sg_level = 10, containment_radiation = 90, containment_pressure = 10)

# ╔═╡ 7134ad21-d30f-40a4-82f4-c4e1fb5a5288
show_steps(mixed_up; pcs_pressure = -12, pcs_temperature = 2, sg_level = -8, steam_flow = 80)

# ╔═╡ ea27a036-3d0e-4d21-9de2-1839ffded5e5
show_steps(too_eager; pcs_pressure = -10, hpis = :on, containment_radiation = 90)

# ╔═╡ d553ae65-d850-4056-897d-7f5bed24b2a6
# All of the cases, with the old rules
before = run_all(program, all_cases());

# ╔═╡ 57a3bc2e-ec05-446a-913d-6d6636f4258d
show_all(before)

# ╔═╡ e3f5bb22-0fc0-44ff-9156-1a9a4ee5b311
# The same, with the repaired rule
after = run_all(repaired, all_cases());

# ╔═╡ d49d7a8e-76eb-4322-8fa5-270995742f6e
show_effect(before, after)

# ╔═╡ Cell order:
# ╟─d50d289a-fd51-4dab-ba87-b37c30f75ca6
# ╟─f41141f0-45e8-486d-9238-72c36fdfba13
# ╟─4130c02f-eb9f-4382-91a8-d36b87b44cad
# ╟─a5571bcb-6dd9-4907-8fea-d63bc95849c3
# ╟─00f0851a-03ed-4a3d-b2f2-874be20652c3
# ╠═8c9b5906-6ba0-43c2-8c51-a95091a1844b
# ╟─5398e0e1-25d6-4b28-9a82-b1b796dbf339
# ╟─7677520f-d8e8-4811-ad8d-70dcffa8c15a
# ╟─9beaa41b-2e21-45c1-b885-95e05a63da92
# ╟─e8600986-d56b-4b1f-9a8b-2aed7e7550a5
# ╟─46df1185-2c83-4c56-a640-da3aa076be1f
# ╟─598c3551-6d4f-4c96-aa05-1bb1c53eaf98
# ╠═70f0decd-46b3-42e7-8142-131a7a2653c0
# ╟─1ca09113-c637-4fb4-b6a6-165f3007228c
# ╟─8efe6e64-a656-47e7-bdd3-5dae3838bfdd
# ╟─71889675-5ffd-45f5-bcdb-96a0bdb6c5d5
# ╠═a4a6f944-2441-48da-ba2a-c8bf0df45bd1
# ╟─9ba8c16e-7a63-49a3-9fad-4c394634b6c7
# ╟─922875e5-9de6-4a82-b7d1-b8e699347ad0
# ╟─3f663add-6b80-4fc3-ad59-6d9258ad3c67
# ╟─bf483b15-f049-4584-8f0e-09c41b9ad867
# ╟─57a3bc2e-ec05-446a-913d-6d6636f4258d
# ╟─9d60f23f-2f5c-4396-b6d7-b49cdee4124d
# ╠═9d706678-8d0d-4b84-bac0-34c4c35080cd
# ╟─1283a0b0-2ebd-4551-ac05-c536540d6458
# ╟─bbe07432-08ff-4eb7-bb90-6d3e649c3413
# ╟─ecec59a5-03f5-4367-9bf8-ff29eeacefe5
# ╠═8cab9a28-a9c2-4096-80ec-07297a497afd
# ╟─4366c75d-4364-4d3e-9f0d-5f51d304109e
# ╟─2c855189-4de8-4aa3-9cad-5a3715793103
# ╟─1a2f7f75-dbb4-42b1-90c8-da92a4460249
# ╟─d49d7a8e-76eb-4322-8fa5-270995742f6e
# ╟─1722495e-6e54-4692-a058-e40ef2c0d940
# ╟─4e460f49-522e-4a3a-b9ab-11ee181f4554
# ╟─6c9dcef1-5129-4702-a5d0-2b7440a1ecb6
# ╟─7aad43e8-c2f0-4074-a39e-a65a189ef13e
# ╟─faefe17b-0966-4c96-8445-e94182f6efb5
# ╟─7134ad21-d30f-40a4-82f4-c4e1fb5a5288
# ╟─41e63417-f9c8-46a2-8e8d-91202c69fa19
# ╟─ea27a036-3d0e-4d21-9de2-1839ffded5e5
# ╟─5cb8788b-338f-4572-b9f6-c5de28b1a515
# ╟─1a3d12d2-52ea-491e-9dc4-d404240cc191
# ╟─1d88b1d0-a979-4a58-8420-258570cf150c
# ╟─6ad481ce-384d-444f-8605-dd721b78758d
# ╟─d0a45546-c6ff-4dda-8d45-5e5b0a8900e4
# ╟─1c01a565-e04e-4905-8167-e5468e2fb658
# ╟─47cb6ca5-10d6-4d71-8fb6-6b8eb27002f1
# ╟─378bd727-551d-4973-87d9-70cbd128f2c5
# ╟─2008e9fc-9b54-442d-9368-01e6ca8b5896
# ╟─d553ae65-d850-4056-897d-7f5bed24b2a6
# ╟─e3f5bb22-0fc0-44ff-9156-1a9a4ee5b311
