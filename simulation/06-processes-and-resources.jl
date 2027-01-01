### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Processes and resources"
#> description = "Lesson 6 of Simulation with EventLoom: priorities, several units, interruptions, and processes that wait for each other for ever"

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

# ╔═╡ c60d186d-cdb0-43ef-95cb-7aab2c7abe50
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "06-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 35ed18fd-df3f-4538-abb2-ba12b8ef876a
md"""
# Processes and resources

*Simulation with EventLoom, lesson 6 of 12. About an hour.*

A small clinic has one doctor, three nurses and one treatment room. An emergency comes in. **Who has to wait longer because of it? And can two people who both follow the rules block the whole clinic for ever?**

By the end you will be able to:

- serve some processes before others, with a **priority**;
- take **several units** of a resource, or several resources;
- **interrupt** a process, and let it go on later;
- recognize processes that are **stuck**, and prevent it.

**Before you start:** do lesson 3, for `@process`, `work` and `@with_resource`. Lesson 4 helps you to see why things happen as they do.
"""

# ╔═╡ dcf88491-2526-4c82-b9a3-602c221f9300
TableOfContents(title = "Lesson 6")

# ╔═╡ e82bd597-6ac3-44a5-a8be-6a167e29f999
md"""
## 1. Urgent patients first

These six patients come to see the one doctor. The urgent ones have a 1:

| Patient | Arrives | Needs | Urgent |
|:--|--:|--:|--:|
| P1 | 0 | 10 | 0 |
| P2 | 2 | 6 | 0 |
| P3 | 4 | 4 | 0 |
| P4 | 5 | 8 | 1 |
| P5 | 9 | 5 | 0 |
| P6 | 12 | 3 | 1 |
"""

# ╔═╡ 69a84e34-857d-40e8-b9da-34c2860585b2
begin
	arrivals = [0, 2, 4, 5, 9, 12]
	minutes = [10, 6, 4, 8, 5, 3]
	urgent = [0, 0, 0, 1, 0, 1]
end;

# ╔═╡ e64f6d8e-d364-4a69-9ee6-fa15306cc731
md"""
So far, whoever came first was served first. With a **priority**, a resource serves the highest number first, and equal ones in the order in which they came:

```julia
@with_resource doctors priority=2 begin
	...
end
```

Without one, the priority is 0.

### Exercise 1: triage

This patient waits like everybody else. Let `urgency` decide who goes first.
"""

# ╔═╡ 2547b76b-f1a4-4dbc-9942-37f361bfbdc6
@process my_patient(i, urgency, minutes, doctors, starts) begin
	@with_resource doctors begin
		starts[i] = current_time()
		work(minutes)
	end
end

# ╔═╡ 04678624-ffbb-4722-ba91-ce8ff02f1330
check_patient(my_patient)

# ╔═╡ 6a278b43-255b-46f0-958c-f95d97ff2e32
solution(md"""
```julia
@process my_patient(i, urgency, minutes, doctors, starts) begin
	@with_resource doctors priority=urgency begin
		starts[i] = current_time()
		work(minutes)
	end
end
```
""")

# ╔═╡ b4d37129-1a43-4816-876c-acccab7c58ab
md"""
### Who pays for it?

**Predict first:** the two urgent patients will wait less. What happens to the mean wait of all six? Does it go down, go up, or stay the same?
"""

# ╔═╡ 927c609d-5a6b-455f-9583-11de0e5ad86f
md"Doctors: $(@bind n_doctors Slider(1:3; default = 1, show_value = true))"

# ╔═╡ 8b61d4be-3c5e-4308-b07c-4fc7cc7b5c55
solution(md"""
With one doctor, the urgent patients wait 5.5 minutes instead of 18. The others wait 16 instead of 9.75. And the mean of all six is **12.5 minutes both times**.

A priority doesn't create any time. The doctor works just as long as before, and somebody has to wait. The priority only decides who.

The mean isn't always exactly the same. With two doctors, it even goes up a little, from 2.83 to 3 minutes. If short visits go first, it goes down. But no order makes a doctor work faster. For that, you need a second doctor, and with three, there is hardly anything left for a priority to do.
"""; summary = "Show the answer")

# ╔═╡ 56f8d83e-2d4b-409d-bd82-84475d3d0cd4
md"""
Look at P4 as well. P4 is urgent, comes at minute 5, and still waits until 10. A priority changes the order of the **queue**. It doesn't take the doctor away from P1, who is already there. Part 3 does that.

## 2. More than one unit

The clinic has three nurses. Some jobs need two at once, such as lifting a patient. The number goes after the resource:

```julia
@with_resource nurses 2 begin
	...
end
```

The process waits until it can have **all** of them.

### Exercise 2: two nurses at once

This job always takes one nurse. Let it take as many as it needs.
"""

# ╔═╡ 4c2c970d-a2fb-433f-846e-3af86185858b
@process my_job(i, needed, minutes, nurses, starts) begin
	@with_resource nurses begin
		starts[i] = current_time()
		work(minutes)
	end
end

# ╔═╡ a6aeb663-53d2-4b62-a3a4-3f0c1ee64d95
check_job(my_job)

# ╔═╡ af8b9fb5-2ab5-48f6-917f-1774ba8ce1bd
solution(md"""
```julia
@process my_job(i, needed, minutes, nurses, starts) begin
	@with_resource nurses needed begin
		starts[i] = current_time()
		work(minutes)
	end
end
```
""")

# ╔═╡ a2361ce4-d8ec-4f7f-943a-b481e7cd3907
md"""
### A free nurse, and nothing to do

Three jobs of 4 minutes each, for the three nurses:

| Job | Comes at | Nurses needed |
|:--|--:|--:|
| 1 | 0 | 2 |
| 2 | 1 | 2 |
| 3 | 2 | 1 |

**Predict first:** when job 3 comes, one nurse is free, and job 3 needs only one. When does it start? The lesson's own copy of your process is called `job`:
"""

# ╔═╡ ab8f80f1-3c56-4096-af7b-d5ce1e65fe0a
md"""
Job 3 starts at 4, together with job 2. It doesn't overtake job 2, which asked first. For two minutes, a nurse stands around while two jobs wait.

That looks like a waste, but the other way is worse. If small jobs could always slip past, a steady stream of them could keep the big job waiting for ever. If that is what you want, give the small jobs a priority.

## 3. Interrupting somebody

A real emergency doesn't wait until the doctor is done with P1. The doctor leaves P1, looks after the emergency, and comes back. Three functions do that:

- `notice = interrupt(process)` stops a process in the middle of its `work`. The `notice` remembers how much time was left, in `notice.time`.
- `resume(process, notice)` lets it go on with the time that it had left.
- To have a process to interrupt, give it a name: `p = check_up()` makes one, and `@schedule at 0 p` starts it.
"""

# ╔═╡ 502d6b4b-763d-4ca3-84dc-4fef06edb3bf
@process check_up() begin
	println(current_time(), ": the check-up starts")
	work(10)
	println(current_time(), ": the check-up is done")
end

# ╔═╡ 3999df5e-02ab-4b67-aded-a34aebf923b8
md"""
### Exercise 3: the emergency

`patient` is the process that the doctor is busy with. As it is, the emergency takes its time, and the check-up goes on as if nothing had happened: one doctor treats two people. Interrupt the patient first, and let them go on afterwards.
"""

# ╔═╡ 7f3c2d55-5641-4081-b330-3b92f133a336
@process my_emergency(patient, minutes) begin
	work(minutes)
end

# ╔═╡ 5b43bd3c-bca2-44db-aea7-ff569de8cd70
check_emergency(my_emergency)

# ╔═╡ 872d91de-f676-472b-8365-2bf24b8fd655
solution(md"""
```julia
@process my_emergency(patient, minutes) begin
	notice = interrupt(patient)
	work(minutes)
	resume(patient, notice)
end
```
""")

# ╔═╡ e2e5bdee-0ade-4192-bae6-7d616c20a0c3
md"""
Here is an emergency of 3 minutes at minute 4. **Predict first:** when is the check-up done?
"""

# ╔═╡ 0dc9f51a-db65-425a-92bb-8caf61a7b2e9
md"""
It takes 4 minutes before the emergency, 3 minutes of waiting, and the other 6 minutes after it, which makes 13.

`check_up` doesn't say anything about emergencies. Its code is just stopped inside `work`. If you did lesson 4, you know how: the event that would switch back to it is taken off the list, and put back later.

## 4. Stuck for ever

Now two people need the same two things: the one **doctor** and the one treatment **room**.

- An **operation** takes the room and gets it ready for 5 minutes. Then it takes the doctor too, for 20 minutes.
- A **consultation** takes the doctor, to talk for 5 minutes. Then it takes the room too, for an examination of 10 minutes.
"""

# ╔═╡ 266e0d4d-b6b4-4480-a75d-b3169b9e5e52
@process operation(room, doctor) begin
	@with_resource room begin
		work(5)               # get the room ready
		@with_resource doctor begin
			work(20)          # operate
		end
	end
end

# ╔═╡ a86383e8-f8df-4cac-8edd-cd333bb8912c
@process consultation(room, doctor) begin
	@with_resource doctor begin
		work(5)               # talk
		@with_resource room begin
			work(10)          # examine
		end
	end
end

# ╔═╡ f6377c73-9ce9-475c-b6d6-97a76b27db74
md"""
The operation comes at 0. This function lets the consultation come at any minute, and returns when the run ended, and which processes hadn't finished:
"""

# ╔═╡ de8731b8-758b-4ced-af01-5d6433e3771f
function run_morning(consultation, minute)
	room, doctor = Resource(1, "room"), Resource(1, "doctor")
	@simulation begin
		@schedule at 0 operation(room, doctor)
		@schedule at minute consultation(room, doctor)
		start_simulation()
		(; ended = current_time(), unfinished = waiting_processes())
	end
end

# ╔═╡ 1a22cfb5-00b3-464a-8b2b-d295a7a84c30
run_morning(consultation, 10)

# ╔═╡ edf22167-7c9a-4be8-8ac5-c68dd62a3d79
md"""
The operation is done at 25, the consultation at 40, and nobody is left. Everything is fine.

### Exercise 4: find the trouble

It isn't always fine. Find a minute at which the consultation can come so that **neither of the two ever finishes**. Think about who holds what before you try.
"""

# ╔═╡ f7b2f9cd-e2a6-48c6-a7c2-dc839cd134df
bad_minute = missing

# ╔═╡ 11df0b07-65cb-493b-8a81-66957fd15c6b
check_bad_minute(bad_minute)

# ╔═╡ 3e037e70-e8e6-42e0-84be-6450c0fe995b
solution(md"""
Any time from 0 to 5 will do, for example:

```julia
bad_minute = 3
```

The operation has the room from minute 0. The consultation takes the doctor at 3. At 5, the operation needs the doctor, and waits. At 8, the consultation needs the room, and waits too. Each one has what the other needs, and neither gives anything back before it is done.
""")

# ╔═╡ 0c511afc-1c9e-4848-8a41-aca01cc554cd
md"""
This is called a **deadlock**. You may know it from threads or databases. Look at what EventLoom says about it:
"""

# ╔═╡ 6e5bfe6d-3d2a-4229-9c61-cc56e0a543d4
run_morning(consultation, 3)

# ╔═╡ d563372c-36b1-4658-ade9-6cf1baa22ee6
md"""
There is no error, and no endless loop. The run just **ends**, at minute 8, because nothing is left that could happen. In a real model, with a thousand patients, you would get statistics as usual, from a clinic that stopped working in the morning.

So look at `waiting_processes()` after a run. It lists the processes that have started and not finished. `[delayed]` means that a process is waiting for a resource. If the list should be empty and isn't, something is stuck.

### Exercise 5: repair it

Change the consultation so that this can't happen, **whenever** it comes. The patient still needs the doctor for all 15 minutes, and the room for the examination.
"""

# ╔═╡ a54237c4-86e2-42bc-aa90-f6744940a415
@process my_consultation(room, doctor) begin
	@with_resource doctor begin
		work(5)               # talk
		@with_resource room begin
			work(10)          # examine
		end
	end
end

# ╔═╡ 13cf6ac5-21d5-4455-a186-cdf0654b1b72
check_consultation(my_consultation)

# ╔═╡ ad6ac752-6f60-496c-a4e4-41c534d19f2a
solution(md"""
Take the room first, as the operation does:

```julia
@process my_consultation(room, doctor) begin
	@with_resource room begin
		@with_resource doctor begin
			work(5)               # talk
			work(10)              # examine
		end
	end
end
```

Now whoever has the room can always get the doctor in the end, as nobody who has the doctor is still waiting for the room.
""")

# ╔═╡ 4adad6d9-d1db-430c-bbec-d14c6b21128c
md"""
The rule behind it is simple, and it works for any number of processes and resources:

> **Everybody takes things in the same order.** First the room, then the doctor.

It has a price: the patient now also needs the room while they only talk. Here are both versions, for every minute from 0 to 30:
"""

# ╔═╡ 80e8f87c-b6c4-4b9f-8c57-5fa835d004d6
md"""
The first version works in most of the cases. If you had tried it only at minute 10, you would have believed that it is right. It is like the bug in lesson 5: whether it shows depends on the exact timing. This time you can prevent it by a rule, without having to find the moment.

## 5. Three common mistakes

**Taking units one after the other.** Two jobs need two nurses each, and there are two nurses. Each job takes one, and then asks for another:
"""

# ╔═╡ 832c51cc-17a0-44b7-bba9-4366065c14ac
@process one_by_one(name, nurses) begin
	@with_resource nurses begin
		println(current_time(), ": ", name, " has one nurse")
		work(1)
		@with_resource nurses begin
			println(current_time(), ": ", name, " has two nurses")
			work(4)
		end
	end
end

# ╔═╡ 4b870c25-222b-4ebb-9f7e-b44c40ab49a5
@simulation begin
	nurses = Resource(2, "nurses")
	@schedule at 0 one_by_one("Job A", nurses)
	@schedule at 0 one_by_one("Job B", nurses)
	start_simulation()
	println("Not finished: ", length(waiting_processes()))
end

# ╔═╡ 009ab762-cdff-444a-ad0a-b12b1b628bfe
md"""
It is a deadlock with only one resource, and the order can't help. Take both at once, with `@with_resource nurses 2`.

**Forgetting to give something back.** `@with_resource` is made of two halves, `request(nurses)` and `release(nurses)`. You can use them by themselves, when one process takes something and another gives it back. But if you forget the `release`, the next process waits for ever. `@with_resource` can't forget, even if there is an error inside.

**Interrupting somebody who isn't working.** If the check-up is over before the emergency comes, `interrupt` stops the run with an error. Ask first: `patient.state === :working` is true while a process is inside `work`.

## Summary

- `priority=p` changes the order of the queue. It moves the waiting from some to others, but doesn't make it disappear.
- `@with_resource nurses 2` takes two units at once, or waits. Nobody overtakes a big job that asked first.
- `interrupt` stops a process that is working, and `resume` lets it go on with the time that it had left.
- In a **deadlock**, each process has what another one needs. The run ends without an error, so look at `waiting_processes()`.
- To prevent it, take several units at once, and take several resources always in the same order.

## If you want more

1. Give urgency three levels in part 1, and let P2 be the most urgent. Predict the starts by hand, and then run it with `clinic_starts`, which the lesson uses for its table.
2. Suppose that urgent patients come so often that the others never get their turn. How could the priority of a patient grow while they wait? What would you need that you don't have yet?
3. Let the consultation give the doctor back while it waits for the room, and ask for the doctor again. Can it get stuck now? What does the patient think of it?
4. Let two emergencies come while the same check-up is going on, at minutes 4 and 5. What goes wrong, and who should wait for whom? (Hint: the doctor could be a resource as well.)

**Next:** in lesson 7, customers no longer come with a timetable. You draw their arrivals at random, let more of them come at lunchtime, and see what happens when they lose patience.
"""

# ╔═╡ 836866d6-e483-4234-ab61-2fe14cbd0eb0
@process clinic_patient(i, urgency, minutes, doctors, starts) begin
	@with_resource doctors priority=urgency begin
		starts[i] = current_time()
		work(minutes)
	end
end

# ╔═╡ eceb84e4-0a9b-4332-a7a3-263aa77e8843
@process job(i, needed, minutes, nurses, starts) begin
	@with_resource nurses needed begin
		starts[i] = current_time()
		work(minutes)
	end
end

# ╔═╡ b06f4c29-9968-4230-bde4-2196f0e1bd09
let
	nurses = Resource(3, "nurses")
	starts = zeros(3)
	@simulation begin
		@schedule at 0 job(1, 2, 4, nurses, starts)
		@schedule at 1 job(2, 2, 4, nurses, starts)
		@schedule at 2 job(3, 1, 4, nurses, starts)
		start_simulation()
	end
	starts
end

# ╔═╡ fe251233-bfe3-4db1-ad3a-504e38a34196
@process emergency(patient, minutes) begin
	notice = interrupt(patient)
	work(minutes)
	resume(patient, notice)
end

# ╔═╡ ee8f4b21-44a8-42ff-87d5-607c6ec414c0
@simulation begin
	patient = check_up()
	@schedule at 0 patient
	@schedule at 4 emergency(patient, 3)
	start_simulation()
end

# ╔═╡ b2ec239d-dd62-4635-b12c-d85d8eec8f27
@process safe_consultation(room, doctor) begin
	@with_resource room begin
		@with_resource doctor begin
			work(5)
			work(10)
		end
	end
end

# ╔═╡ 75eaf98a-8882-4a04-8d1e-352be1a4eac1
"When each patient starts, if those with a higher urgency go first."
function clinic_starts(arrivals, minutes, urgency; doctors = 1)
	desk = Resource(doctors, "doctors")
	starts = zeros(length(arrivals))
	@simulation begin
		for i in eachindex(arrivals)
			@schedule at arrivals[i] clinic_patient(i, urgency[i], minutes[i], desk, starts)
		end
		start_simulation()
	end
	return starts
end

# ╔═╡ d4a4d1eb-daa6-4786-b3ce-9b53b25899bd
"Show the clinic with and without priorities."
function show_clinic(arrivals, minutes, urgent, doctors)
	in_order = clinic_starts(arrivals, minutes, zero(urgent); doctors)
	first_urgent = clinic_starts(arrivals, minutes, urgent; doctors)
	mean_wait(starts, who) = round(sum((starts .- arrivals)[who]) / count(who); digits = 2)
	row(name, who) = "| $name | $(mean_wait(in_order, who)) | $(mean_wait(first_urgent, who)) |\n"
	chart(starts, title) = timeline_chart(arrivals, starts, minutes; title, letter = "P", who = "patient")
	ExperimentalLayout.vbox([
		Markdown.parse("| Mean wait in minutes | In order | Urgent first |\n|:--|--:|--:|\n" *
			row("Urgent patients", urgent .== 1) * row("Other patients", urgent .== 0) * row("**All six**", urgent .>= 0)),
		chart(in_order, "In order."), chart(first_urgent, "Urgent first (P4 and P6).")])
end

# ╔═╡ e04cdd5e-99d9-45e2-ae78-26aaed40151a
show_clinic(arrivals, minutes, urgent, n_doctors)

# ╔═╡ 825ba630-efca-4001-84c2-b7f3d0f496ff
"In how many of the minutes the morning gets stuck, for two versions of the consultation."
function show_both(before, after; minutes = 0:30)
	stuck(consultation) = count(minute -> !isempty(run_morning(consultation, minute).unfinished), minutes)
	Markdown.parse("| | Doctor first | Room first |\n|:--|--:|--:|\n" *
		"| Runs that get stuck, of $(length(minutes)) | $(stuck(before)) | $(stuck(after)) |\n" *
		"| End of the run, if it comes at 10 | $(Int(run_morning(before, 10).ended)) | $(Int(run_morning(after, 10).ended)) |\n")
end

# ╔═╡ 85ec0714-d2e5-42b7-8d97-1281ef872e56
show_both(consultation, safe_consultation)

# ╔═╡ Cell order:
# ╟─35ed18fd-df3f-4538-abb2-ba12b8ef876a
# ╟─dcf88491-2526-4c82-b9a3-602c221f9300
# ╟─e82bd597-6ac3-44a5-a8be-6a167e29f999
# ╠═69a84e34-857d-40e8-b9da-34c2860585b2
# ╟─e64f6d8e-d364-4a69-9ee6-fa15306cc731
# ╠═2547b76b-f1a4-4dbc-9942-37f361bfbdc6
# ╟─04678624-ffbb-4722-ba91-ce8ff02f1330
# ╟─6a278b43-255b-46f0-958c-f95d97ff2e32
# ╟─b4d37129-1a43-4816-876c-acccab7c58ab
# ╟─927c609d-5a6b-455f-9583-11de0e5ad86f
# ╟─e04cdd5e-99d9-45e2-ae78-26aaed40151a
# ╟─8b61d4be-3c5e-4308-b07c-4fc7cc7b5c55
# ╟─56f8d83e-2d4b-409d-bd82-84475d3d0cd4
# ╠═4c2c970d-a2fb-433f-846e-3af86185858b
# ╟─a6aeb663-53d2-4b62-a3a4-3f0c1ee64d95
# ╟─af8b9fb5-2ab5-48f6-917f-1774ba8ce1bd
# ╟─a2361ce4-d8ec-4f7f-943a-b481e7cd3907
# ╠═b06f4c29-9968-4230-bde4-2196f0e1bd09
# ╟─ab8f80f1-3c56-4096-af7b-d5ce1e65fe0a
# ╠═502d6b4b-763d-4ca3-84dc-4fef06edb3bf
# ╟─3999df5e-02ab-4b67-aded-a34aebf923b8
# ╠═7f3c2d55-5641-4081-b330-3b92f133a336
# ╟─5b43bd3c-bca2-44db-aea7-ff569de8cd70
# ╟─872d91de-f676-472b-8365-2bf24b8fd655
# ╟─e2e5bdee-0ade-4192-bae6-7d616c20a0c3
# ╠═ee8f4b21-44a8-42ff-87d5-607c6ec414c0
# ╟─0dc9f51a-db65-425a-92bb-8caf61a7b2e9
# ╠═266e0d4d-b6b4-4480-a75d-b3169b9e5e52
# ╠═a86383e8-f8df-4cac-8edd-cd333bb8912c
# ╟─f6377c73-9ce9-475c-b6d6-97a76b27db74
# ╠═de8731b8-758b-4ced-af01-5d6433e3771f
# ╠═1a22cfb5-00b3-464a-8b2b-d295a7a84c30
# ╟─edf22167-7c9a-4be8-8ac5-c68dd62a3d79
# ╠═f7b2f9cd-e2a6-48c6-a7c2-dc839cd134df
# ╟─11df0b07-65cb-493b-8a81-66957fd15c6b
# ╟─3e037e70-e8e6-42e0-84be-6450c0fe995b
# ╟─0c511afc-1c9e-4848-8a41-aca01cc554cd
# ╠═6e5bfe6d-3d2a-4229-9c61-cc56e0a543d4
# ╟─d563372c-36b1-4658-ade9-6cf1baa22ee6
# ╠═a54237c4-86e2-42bc-aa90-f6744940a415
# ╟─13cf6ac5-21d5-4455-a186-cdf0654b1b72
# ╟─ad6ac752-6f60-496c-a4e4-41c534d19f2a
# ╟─4adad6d9-d1db-430c-bbec-d14c6b21128c
# ╟─85ec0714-d2e5-42b7-8d97-1281ef872e56
# ╟─80e8f87c-b6c4-4b9f-8c57-5fa835d004d6
# ╠═832c51cc-17a0-44b7-bba9-4366065c14ac
# ╠═4b870c25-222b-4ebb-9f7e-b44c40ab49a5
# ╟─009ab762-cdff-444a-ad0a-b12b1b628bfe
# ╟─c60d186d-cdb0-43ef-95cb-7aab2c7abe50
# ╟─836866d6-e483-4234-ab61-2fe14cbd0eb0
# ╟─eceb84e4-0a9b-4332-a7a3-263aa77e8843
# ╟─fe251233-bfe3-4db1-ad3a-504e38a34196
# ╟─b2ec239d-dd62-4635-b12c-d85d8eec8f27
# ╟─75eaf98a-8882-4a04-8d1e-352be1a4eac1
# ╟─d4a4d1eb-daa6-4786-b3ce-9b53b25899bd
# ╟─825ba630-efca-4001-84c2-b7f3d0f496ff
