### A Pluto.jl notebook ###
# v1.1.2

#> [frontmatter]
#> title = "Processes that talk to each other"
#> description = "Lesson 10 of Simulation with EventLoom: a harbor whose ships share cranes, built with interruptions and again with messages"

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

# ╔═╡ ad68780e-4314-426c-a0d5-566610840438
begin
	import Pkg
	Pkg.activate(joinpath(@__DIR__, ".."); io = devnull)
	using EventLoom
	using Random: Xoshiro
	# Not all of PlutoUI, as it has a Resource too
	using PlutoUI: ExperimentalLayout, Slider, TableOfContents
	include(joinpath(@__DIR__, "..", "tools.jl"))
	include(joinpath(@__DIR__, "10-checks.jl"))
	using .Tools, .Checks
end;

# ╔═╡ 8e38db1a-55ee-4144-95d9-5bee42abaa75
md"""
# Processes that talk to each other

*Simulation with EventLoom, lesson 10 of 12. About an hour.*

A harbor has two cranes, and a dock with room for two ships. A ship that is alone gets both cranes. When a second one docks, they share, with one crane each. The owners say that their ships stay too long. **Should the harbor buy a third crane, build a third berth, or do something that costs nothing?**

By the end you will be able to:

- describe work so that its speed can change in the middle;
- let one process change another, by interrupting it;
- let processes send each other messages, and wait for whichever comes first, a message or the end of the work;
- check a model by building it a second time in another way.

**Before you start:** do lesson 9. From lesson 6, you need `interrupt` and `resume`.
"""

# ╔═╡ 1a517cb6-cbaf-445e-9e40-0a85d2e68bf7
TableOfContents(title = "Lesson 10")

# ╔═╡ f9b17413-5563-425a-aa26-5873e7b4cb24
md"""
## 1. Work isn't time

So far, a customer needed some minutes, and that was that. A ship is different. How long it takes depends on how many cranes it has, and that can change while it is being unloaded.

So don't say how long a ship takes. Say how much **work** it is, in **crane-hours**. A ship of 24 crane-hours takes 24 hours with one crane, or 12 hours with two.

### Exercise 1: two ships by hand

- Ship A comes at hour 0, with 24 crane-hours of work.
- Ship B comes at hour 6, with 20 crane-hours.

When does each one finish? Go from one change to the next, and write down how much work is left. Remember that a ship gets both cranes again when the other one leaves.
"""

# ╔═╡ f505c2aa-5fde-4f9c-b7f1-6b871c01baec
my_finish = [missing, missing]          # ship A, ship B

# ╔═╡ bdebce3c-b7b0-4c7e-974a-6149cd537932
check_finish(my_finish)

# ╔═╡ 461def5e-3a1a-44ae-89f7-9b85fc43e0f9
solution(md"""
| Hour | What happens | A has left | B has left |
|--:|:--|--:|--:|
| 0 | A docks, with two cranes | 24 | |
| 6 | B docks, and they share | 12 | 20 |
| 18 | A is done, and B gets both cranes | 0 | 8 |
| 22 | B is done | | 0 |

```julia
my_finish = [18, 22]
```
""")

# ╔═╡ cb6db4fe-7140-4739-ba75-39dab38202cb
md"""
The trouble for a simulation is ship A. When it docks, it looks as if it will be done at hour 12. That is what `work(12)` would put on the list of events. At hour 6, this turns out to be wrong, and the reason is **another process**.

There are two ways to deal with that. You will build both.

## 2. The first way: change it from outside

You know `interrupt(process)`. It takes a process out of its `work`, and returns a notice with the time that was left. In lesson 6, `resume` let it go on with the same time. But you may **change** `notice.time` first.

### Exercise 2: another number of cranes

`ship` had `old` cranes, and gets `new` ones. Interrupt it, change the time that it has left, and resume it.
"""

# ╔═╡ 837e6ed5-6c23-4e09-9372-35b66c910fab
function my_change(ship, old, new)
	return nothing
end

# ╔═╡ 2e16ba2e-929a-4e92-8984-c47cfb4864a4
solution(md"""
```julia
function my_change(ship, old, new)
	notice = interrupt(ship)
	notice.time = notice.time * old / new
	resume(ship, notice)
end
```

The work that is left is `notice.time * old`. Divided by the new number of cranes, that is the new time.
""")

# ╔═╡ 83df53a3-3f7d-4b94-b78b-dd08eace9700
md"""
Now the ships. Each one looks after the dock itself, when it comes and when it goes. `harbor` is a named tuple with what they share: the list of ships at the `dock`, the `queue` of those who wait outside, and the function `change`.
"""

# ╔═╡ 8d642379-35a3-4509-873c-c4c6b566039c
function enter_dock(harbor, me)
	if length(harbor.dock) == 2
		push!(harbor.queue, me)
		suspend()                               # until a ship that leaves wakes me
		return 1
	end
	push!(harbor.dock, me)
	length(harbor.dock) == 1 && return 2        # I am alone
	harbor.change(harbor.dock[1], 2, 1)         # the other one gives me a crane
	return 1
end

# ╔═╡ 98194509-afc9-4124-9882-b683784a4155
function leave_dock(harbor, me)
	filter!(!=(me), harbor.dock)                # take me off the list
	if !isempty(harbor.queue)
		next = popfirst!(harbor.queue)          # the next one takes my place, and my crane
		push!(harbor.dock, next)
		@schedule now next
	elseif !isempty(harbor.dock)
		harbor.change(harbor.dock[1], 1, 2)     # the other one gets my crane
	end
end

# ╔═╡ 23bd395d-9383-4540-a646-f7867a05e19f
@process ship(i, hours, harbor) begin
	cranes = enter_dock(harbor, harbor.ships[i])
	work(hours / cranes)
	leave_dock(harbor, harbor.ships[i])
	harbor.finished[i] = current_time()
end

# ╔═╡ 2e9c5bd9-d6e8-4390-a6b4-7c30e15148b9
md"""
- `suspend()` stops the process that calls it. It stays stopped until somebody else schedules it again, as `leave_dock` does.
- `filter!(!=(me), list)` keeps everything in the list that isn't `me`.

The two ships of exercise 1, in this harbor:
"""

# ╔═╡ f8573586-6260-44c1-afc9-fcf038631911
two_ships = (; arrivals = [0, 6], work = [24, 20])

# ╔═╡ a9600f1d-1c4d-45f2-b5fc-6b23c031f576
md"""
That is right. But look at how the model does it. Each ship reaches **into another ship** and changes its clock. It has to know that the other one is working, how many cranes it had, and how `work` counts time. If ships get more complicated, every function that touches them has to know about it.

## 3. The second way: tell it

In a real harbor, nobody turns a ship's clock. There is a harbor master, who says: "From now on, you have one crane." What that means for the ship is the ship's own business.

EventLoom's processes can talk like that. `@send` sends a message to a process, and `@accept` accepts one. Here somebody asks an office whether a ship may come in:
"""

# ╔═╡ e942beda-ffdc-4a72-ba47-846e6bc19786
@process office() begin
	work(10)                                    # paperwork
	while true
		@accept ship may_i_enter(meters) begin
			work(1)                             # look it up
			meters <= 200 ? "yes" : "no"
		end
	end
end

# ╔═╡ 50efcf93-db41-4567-8f76-bd7e33c83a66
@process captain(meters, office) begin
	println(current_time(), ": asks")
	answer = @send office may_i_enter(meters)
	println(current_time(), ": the answer is ", answer)
end

# ╔═╡ 0a6f4f7e-a8a9-4647-a115-8aa409742f59
md"""
- `@send office may_i_enter(meters)` sends the message `may_i_enter`, with a number, to the process `office`. Then the sender **waits** for the answer.
- `@accept ship may_i_enter(meters) begin … end` waits for such a message. `ship` becomes the process that sent it. The last value of the block is the answer.

**Predict first:** the captain asks at hour 2. When does the answer come?
"""

# ╔═╡ e1018aa2-6156-4edf-b31b-485b507f1188
@simulation begin
	the_office = office()
	@schedule at 0 the_office
	@schedule at 2 captain(180, the_office)
	start_simulation()
end

# ╔═╡ ac59f9d4-db15-4510-9cdd-e4494c0debc7
md"""
It comes at 11, and not at 3. **A message doesn't disturb a process that is working.** It waits until the other process gets to an `@accept`.

That is a problem for our ships. If a ship says `work(12)`, it hears nothing for 12 hours. It has to be able to do two things at once: work, **and** listen. `@select` does that. It waits for whichever comes first:

```julia
@select begin
	@accept master cranes(new) begin
		# a message came: I have `new` cranes now
	end
	@else in left / n begin
		# no message for that long: I am done
	end
end
```

There is no `work` in it any more. Being unloaded is waiting for the time `left / n`, unless a message comes first. Here is the whole ship. It keeps an account of its own work:
"""

# ╔═╡ 1d293c88-437b-4eaf-bdd1-13714b422199
@process listening_ship(i, hours, master, finished) begin
	left = hours                                        # crane-hours
	@send master arrive()
	n = @accept caller cranes(first_number) begin first_number end
	since = current_time()
	while left > 0
		@select begin
			@accept caller cranes(new) begin
				left -= n * (current_time() - since)    # what the old cranes did
				n = new
				since = current_time()
			end
			@else in left / n begin
				left = 0
			end
		end
	end
	finished[i] = current_time()
	@send master leave()
end

# ╔═╡ 3887dfd0-af75-4b76-a2b9-eae1e8f528d6
md"""
- `cranes(number)` comes from the harbor master. The first one means "come in", so before that, the ship waits outside.
- `since` is the time of the last change. When news comes, the ship first works out what is done, and then takes the new number.

### Exercise 3: the harbor master

The harbor master is a process too. It has the lists `dock` and `queue` for itself, and nobody else can touch them. It accepts `arrive()` and `leave()`, and tells ships their number of cranes.

It doesn't send its messages at once. It puts them on the list `changes`, as pairs `(ship, number)`, and sends them in the end. (Section 7 says why.)

What happens when a ship arrives is ready. Write what happens when one leaves: if somebody is in the queue, the first one docks and gets one crane. Otherwise, if a ship is still at the dock, it gets two. `leave_dock` in section 2 shows how to take somebody out of the queue.
"""

# ╔═╡ 41a9e3f1-1199-443d-9ca8-f79498046c91
@process my_master() begin
	dock, queue = [], []
	while true
		changes = []
		@select begin
			@accept ship arrive() begin
				if length(dock) == 2
					push!(queue, ship)
				elseif length(dock) == 1
					push!(dock, ship)
					push!(changes, (dock[1], 1), (ship, 1))
				else
					push!(dock, ship)
					push!(changes, (ship, 2))
				end
			end
			@accept ship leave() begin
				filter!(!=(ship), dock)
				# Your turn
			end
		end
		for (ship, n) in changes
			@send ship cranes(n)
		end
	end
end

# ╔═╡ 24cbe083-8f96-4cda-81c3-85a2f8a2ad72
solution(md"""
Replace the comment with this:

```julia
				if !isempty(queue)
					next = popfirst!(queue)
					push!(dock, next)
					push!(changes, (next, 1))
				elseif !isempty(dock)
					push!(changes, (dock[1], 2))
				end
```
""")

# ╔═╡ 5317fdf1-891c-4960-8e9e-1dbf2b10f136
md"""
## 4. Do they agree?

You now have two models of one harbor, which work in quite different ways. That is worth a lot. If both give the same answer, a mistake would have to be in both, and in the same way.

So give them the same traffic: 100 ships, one every 32 hours on average, each with 24 to 60 crane-hours of work.
"""

# ╔═╡ 84bd502f-7c73-482e-b61b-61b5958443e5
function traffic(run; n = 100, gap = 32)
	rng = Xoshiro(seed(run, 1))
	gaps = [-gap * log(1 - rand(rng)) for i in 1:n-1]
	work = [24 + 36 * rand(Xoshiro(seed(run, 2, i))) for i in 1:n]
	return (; arrivals = cumsum([0; gaps]), work)
end

# ╔═╡ a78f96a9-d7f5-42ae-87c1-306749005f9c
md"""
`false`? Don't panic. The two models do their sums in a different order, and a computer rounds after every step. (Remember lesson 2.) So the question isn't whether they are **equal**, but how far they are apart.

### Exercise 4: how far apart?

Return the largest difference between two lists of the same length, no matter in which direction. `abs(x)` drops the sign of a number, and `.` applies something to each item, as in `a .- b`.
"""

# ╔═╡ 0a7f3eba-b884-4763-8815-9bd77bce32c4
function my_largest_difference(a, b)
	return missing
end

# ╔═╡ 35b5542d-f9c8-4c67-afc2-3e7d9873a0e1
check_largest(my_largest_difference)

# ╔═╡ 473a2ab8-ff38-435a-895d-2e4607c696d7
solution(md"""
```julia
function my_largest_difference(a, b)
	return maximum(abs.(a .- b))
end
```
""")

# ╔═╡ b156cb65-77ab-4ad1-8203-1eb9c07ffc84
md"""
That is nothing but rounding. The models agree.

So which way is better? They cost about the same to write, and they differ in who knows what:

| | Interrupt | Messages |
|:--|:--|:--|
| Who works out the new time? | whoever interrupts | the ship itself |
| Who may look at the dock? | everybody | only the harbor master |
| Does the ship have to be ready for it? | no | yes, it has to listen |
| Good for | a breakdown, an emergency | people and machines who work together |

## 5. A master for any harbor

Now for the question of the beginning. What if there are three cranes? Two ships can't share them equally, so the one who has been there longer gets the extra one.

### Exercise 5: share the cranes

Return a list with the number of cranes for each of the ships at the dock. Everybody gets the same number, and what is left over goes to the first ones, one each. So 3 cranes for 2 ships make `[2, 1]`.

`div(7, 3)` is 2, as 3 goes into 7 twice, and `rem(7, 3)` is what is left over, 1.
"""

# ╔═╡ fc46ef3e-2abb-4569-9efd-a938c6457156
function my_shares(cranes, ships)
	return [cranes for k in 1:ships]
end

# ╔═╡ 5a5be650-067e-453e-ade3-c3d55347ee44
check_shares(my_shares)

# ╔═╡ 939ba0ee-125f-4278-b4fc-98887e82dc37
solution(md"""
```julia
function my_shares(cranes, ships)
	extra = rem(cranes, ships)
	return [div(cranes, ships) + (k <= extra ? 1 : 0) for k in 1:ships]
end
```
""")

# ╔═╡ b69d72be-50fe-4e60-bc40-58f468aad621
md"""
With that, the harbor master gets **shorter**, although it can now do more. It keeps one list of ships, in the order in which they came. The first ones are at the dock, and the others wait. After every message, it works out all the shares, and tells those whose share has changed:
"""

# ╔═╡ 00a98e61-4495-47b8-ae7a-58c8f5939f14
md"""
A `Dict` is a table to look things up in, here a number for each ship. And note what did **not** have to change: the ship. It never knew how many cranes there are in the harbor.

## 6. What would help?

This is the time that a ship stays in the harbor, from its arrival until it is unloaded. The table has the mean of 300 runs with 100 ships each. Both harbors get the same ships.

**Predict first,** for each of these, how much shorter the stay gets:

1. a third crane;
2. a third berth, with two cranes;
3. **one berth fewer**, with two cranes.
"""

# ╔═╡ 8a780c81-5123-4bf4-a57c-2272531ef94f
md"Berths: $(@bind berths Slider(1:4; default = 2, show_value = true))   Cranes: $(@bind cranes_owned Slider(2:4; default = 2, show_value = true))"

# ╔═╡ 0f327b1f-b2c8-4b85-a555-cbb99c7794ff
md"""
Try them before you read on.

**A third crane** more than halves the stay. The cranes work only one and a half times as fast, but much of the stay was waiting for other ships.

**A third berth** does nothing at all, down to the last digit. With two cranes, the third ship at the dock has none. It waits at the dock and not outside. The cranes were short, and not the berths.

**One berth fewer** makes the stay about 6 hours **shorter**, and costs nothing. How can that be? Take two equal ships that come together, with 24 crane-hours each:

| | First ship done | Second ship done | Mean |
|:--|--:|--:|--:|
| They share | 24 | 24 | 24 |
| One after the other, with both cranes | 12 | 24 | 18 |

The second ship loses nothing, and the first one gains 12 hours. Sharing looks friendly, but it makes the first ship late and doesn't make the second one early. You don't even have to close the berth. It is enough to give both cranes to the ship that came first.

### Is that always so?

No. Here is a harbor with the same amount of work, but of another kind. Nine of ten ships are small, with 20 crane-hours, and one in ten is huge, with 240:
"""

# ╔═╡ ddf043f9-513d-42e0-8239-ded82dabe158
md"""
Now sharing is better. If a small ship comes after a huge one, it doesn't have to wait five days until the huge one is done. So the advice depends on the ships, and you should look at yours before you give it. (The model also leaves out the time that it takes to move a crane.)

## 7. Three common mistakes

**Sending a message to somebody who waits for you.** A sender waits for its answer. If the harbor master sends the ship its cranes **inside** the block that accepts its `arrive()`, the master waits for the ship, and the ship waits for the master:
"""

# ╔═╡ adb61fee-a36a-4407-bd67-a2b6d99fd036
@process eager_master() begin
	@accept ship arrive() begin
		@send ship cranes(2)         # but it still waits for my answer
	end
end

# ╔═╡ 98e26abd-1718-4243-9c1a-64a3aea73a27
@process patient_ship(master) begin
	@send master arrive()
	n = @accept caller cranes(number) begin number end
	println("This never happens")
end

# ╔═╡ d7cd0958-74e4-4e36-846a-13f16009af98
@simulation begin
	stuck_master = eager_master()
	@schedule at 0 stuck_master
	@schedule at 0 patient_ship(stuck_master)
	start_simulation()
	waiting_processes()
end

# ╔═╡ 7783bbb4-2ccc-4030-9a8d-3c1d452b4813
md"""
It is the deadlock of lesson 6, with messages. That is why the harbor master makes a list, and sends when the block is over.

**Forgetting the work that is done.** When its cranes change, a ship first has to work out what the **old** cranes did since the last change, and only then take the new number. If you change `n` first, the past is counted with the new cranes.

**Interrupting somebody who isn't working.** `interrupt` stops the run with an error if the ship is already done, or was never started. With messages, that can happen too: sending to a process that has ended is an error.

## Summary

- If the speed can change, describe the work, and not the time. The time left is the work left, divided by the speed.
- `interrupt`, change `notice.time`, `resume`: this changes a process from outside, without its knowledge.
- `@send` and `@accept` let two processes meet. The sender waits for the answer. A process that is working doesn't hear anything.
- `@select` with `@else in time` waits for a message, but not longer than that.
- Two models that were built in different ways, and agree, are a strong check. Compare them with a tolerance, and not with `==`.
- Find out what is short before you buy more of anything. And ask whether another **rule** would do.

## If you want more

1. Moving a crane takes an hour, in which it can't work. How much does that change for a harbor that shares, and for one that doesn't? (In `listening_ship`, every change adds some work.)
2. Give both cranes to the ship with the **least work left**. The ship has to say how much work it brings, so `arrive()` needs an argument.
3. What does the shortest stay cost the unluckiest ship? Compare the **longest** stay of a run, for one and for two berths, for both kinds of traffic.
4. Now and then, a crane breaks down for 10 hours. Write a process that tells the harbor master so. Which messages do you need?

The harbor is based on a model in Edward C. Russell, *Building Simulation Models with SIMSCRIPT II.5* (CACI, 1999), example 4. There, the ships are interrupted, as in section 2. The messages of section 3, with `@send`, `@accept` and `@select`, are based on the *rendezvous* of the programming language Ada. The [Ada Reference Manual](http://www.ada-auth.org/standards/22rm/html/RM-TOC.html) describes it in sections 9.5.2 and 9.7.

**Next:** the cranes changed the speed of the work now and then. In lesson 11, it changes **all the time**: a cup of coffee cools, quickly at first and then more slowly, and an ingot heats up in a furnace.
"""

# ╔═╡ 58e85e32-44e0-43a4-81f0-c9309293d7fc
"The mean of a list."
average(list) = sum(list) / length(list)

# ╔═╡ fe8218e2-8436-44b4-bd97-3f39328f0e6c
"The margin of the mean, for a 95% confidence interval."
function margin(results)
	middle = average(results)
	deviation = sqrt(sum(x -> (x - middle)^2, results) / (length(results) - 1))
	return 1.96 * deviation / sqrt(length(results))
end

# ╔═╡ e8d400ad-383b-48d5-99fc-4924ca1dcad9
"A number for a table, with one decimal and a proper minus sign."
rounded(x) = replace(string(round(x; digits = 1) + 0.0), "-" => "−")      # + 0.0 makes -0.0 into 0.0

# ╔═╡ fc8bcc7b-ff77-4a99-9bf3-8109037854a0
"Give a ship that is being unloaded another number of cranes."
function change_cranes(ship, old, new)
	notice = interrupt(ship)
	notice.time *= old / new
	resume(ship, notice)
end

# ╔═╡ 62c8aa52-3f45-4493-94b5-f3257d2a9b42
"When each ship is done, in the harbor whose ships interrupt each other."
function run_interrupts(traffic; change = change_cranes)
	n = length(traffic.work)
	harbor = (; ships = Process[], dock = Process[], queue = Process[], finished = fill(NaN, n), change)
	@simulation begin
		for i in 1:n
			push!(harbor.ships, ship(i, traffic.work[i], harbor))
			@schedule at traffic.arrivals[i] harbor.ships[i]
		end
		start_simulation()
	end
	return harbor.finished
end

# ╔═╡ d89874d0-be92-48d9-a840-2d0f8ee67d89
check_change(my_change, run_interrupts)

# ╔═╡ d692439b-fb1c-4eb1-b7da-41a5a4369cb3
run_interrupts(two_ships)

# ╔═╡ e107f8c6-1244-45b9-8531-daad47890166
by_interrupts = run_interrupts(traffic(1))

# ╔═╡ eef4740f-c347-4c80-a551-01921527e176
"When each ship is done, in the harbor with messages. `new_master` makes the harbor master."
function run_messages(traffic, new_master)
	finished = fill(NaN, length(traffic.work))
	@simulation begin
		the_master = new_master()
		@schedule at 0 the_master
		for (i, time) in enumerate(traffic.arrivals)
			@schedule at time listening_ship(i, traffic.work[i], the_master, finished)
		end
		start_simulation()
	end
	return finished
end

# ╔═╡ 5fcb573b-279c-4cab-a7e5-171fe7c95e5a
check_master(my_master, run_messages)

# ╔═╡ ce05702a-89a8-4d91-8ebb-686beff4b28a
"The number of cranes for each ship: the same for all, and what is left over goes to the first ones."
shares(cranes, ships) = [div(cranes, ships) + (k <= rem(cranes, ships)) for k in 1:ships]

# ╔═╡ 768c9b2e-0bc2-4d5c-a73a-9bc0961378b8
@process general_master(berths, cranes) begin
	ships = []
	given = Dict()                              # how many cranes each ship has
	while true
		@select begin
			@accept ship arrive() begin
				push!(ships, ship)
			end
			@accept ship leave() begin
				filter!(!=(ship), ships)
			end
		end
		docked = first(ships, berths)           # at most so many
		for (ship, n) in zip(docked, shares(cranes, length(docked)))
			if n != get(given, ship, 0)         # 0 if it has none yet
				given[ship] = n
				@send ship cranes(n)
			end
		end
	end
end

# ╔═╡ 4ed7f6c4-a817-40d9-bf1c-26aee3386048
master() = general_master(2, 2)

# ╔═╡ 861fa355-dbe9-42db-974b-745a62bb0dac
by_messages = run_messages(traffic(1), master)

# ╔═╡ 480e4b1c-b8a2-42e6-8314-2364e994c73f
by_interrupts == by_messages

# ╔═╡ df03c69a-d61e-415d-9496-c412bf07f484
"Draw the work that is left on the two ships of exercise 1."
show_work_left() = line_chart(["ship A" => ([0, 6, 18], [24, 12, 0]), "ship B" => ([6, 18, 22], [20, 8, 0])];
                              x = "Hour", y = "Crane-hours left")

# ╔═╡ 78aae309-c4c3-4617-ace7-6597d2fc3e1b
solution(show_work_left(); summary = "Show it as a chart")

# ╔═╡ 7066e192-7c31-4478-8bb4-9d1e5bc964a8
"The largest difference between the two models, in many runs."
function show_agreement(; runs = 100)
	largest = maximum(1:runs) do run
		maximum(abs.(run_interrupts(traffic(run)) .- run_messages(traffic(run), master)))
	end
	below = largest < 1e-9 ? "less than a billionth of an hour" : "$largest hours"
	Markdown.parse("In $runs runs with 100 ships each, the largest difference is **$below**.")
end

# ╔═╡ 50501fcf-e803-4423-80c8-b3617573f94c
show_agreement()

# ╔═╡ 798bb59d-e91c-4a4f-b393-7e11c13e1277
"The mean stay of the ships in each of many runs, in hours."
stays(berths, cranes; runs = 300, traffic = traffic) = map(1:runs) do run
	ships = traffic(run)
	average(run_messages(ships, () -> general_master(berths, cranes)) .- ships.arrivals)
end

# ╔═╡ 7816c882-82a9-42d7-8b6f-badc5662b03b
today = stays(2, 2);

# ╔═╡ 3ede394b-f1f2-4dd6-8fb2-a4b6b4472734
"Compare a harbor with today's."
function show_harbor(berths, cranes)
	stay = stays(berths, cranes)
	d = stay .- today
	Markdown.parse("| | Berths | Cranes | Mean stay, in hours |\n|:--|--:|--:|--:|\n" *
		"| Today | 2 | 2 | $(rounded(average(today))) |\n| Your harbor | $berths | $cranes | $(rounded(average(stay))) |\n\n" *
		"Your harbor − today: **$(rounded(average(d)))** hours, interval $(rounded(average(d) - margin(d))) to $(rounded(average(d) + margin(d))).")
end

# ╔═╡ e99b8757-25c2-4a2a-b557-7d22fadfc90d
show_harbor(berths, cranes_owned)

# ╔═╡ 818b0d83-a2a3-4edc-be97-f274a4f9a12f
"Traffic with as much work, but with a few huge ships among many small ones."
function wild_traffic(run)
	(; arrivals, work) = traffic(run)
	return (; arrivals, work = [rand(Xoshiro(seed(run, 4, i))) < 0.1 ? 240.0 : 20.0 for i in eachindex(work)])
end

# ╔═╡ 19d6eccc-06f9-43b2-b485-10694c42581a
"Compare one berth and two, with a few huge ships."
function show_wild()
	one, two = stays(1, 2; traffic = wild_traffic), stays(2, 2; traffic = wild_traffic)
	d = one .- two
	Markdown.parse("| Two cranes, a few huge ships | Mean stay, in hours |\n|:--|--:|\n| Two berths, sharing | $(rounded(average(two))) |\n" *
		"| One berth, one after the other | $(rounded(average(one))) |\n\n" *
		"One berth − two: **$(rounded(average(d)))** hours, interval $(rounded(average(d) - margin(d))) to $(rounded(average(d) + margin(d))).")
end

# ╔═╡ 564fa804-eb3f-4821-a624-1b5df794cb7e
show_wild()

# ╔═╡ Cell order:
# ╟─8e38db1a-55ee-4144-95d9-5bee42abaa75
# ╟─1a517cb6-cbaf-445e-9e40-0a85d2e68bf7
# ╟─f9b17413-5563-425a-aa26-5873e7b4cb24
# ╠═f505c2aa-5fde-4f9c-b7f1-6b871c01baec
# ╟─bdebce3c-b7b0-4c7e-974a-6149cd537932
# ╟─461def5e-3a1a-44ae-89f7-9b85fc43e0f9
# ╟─78aae309-c4c3-4617-ace7-6597d2fc3e1b
# ╟─cb6db4fe-7140-4739-ba75-39dab38202cb
# ╠═837e6ed5-6c23-4e09-9372-35b66c910fab
# ╟─d89874d0-be92-48d9-a840-2d0f8ee67d89
# ╟─2e16ba2e-929a-4e92-8984-c47cfb4864a4
# ╟─83df53a3-3f7d-4b94-b78b-dd08eace9700
# ╠═23bd395d-9383-4540-a646-f7867a05e19f
# ╠═8d642379-35a3-4509-873c-c4c6b566039c
# ╠═98194509-afc9-4124-9882-b683784a4155
# ╟─2e9c5bd9-d6e8-4390-a6b4-7c30e15148b9
# ╠═f8573586-6260-44c1-afc9-fcf038631911
# ╠═d692439b-fb1c-4eb1-b7da-41a5a4369cb3
# ╟─a9600f1d-1c4d-45f2-b5fc-6b23c031f576
# ╠═e942beda-ffdc-4a72-ba47-846e6bc19786
# ╠═50efcf93-db41-4567-8f76-bd7e33c83a66
# ╟─0a6f4f7e-a8a9-4647-a115-8aa409742f59
# ╠═e1018aa2-6156-4edf-b31b-485b507f1188
# ╟─ac59f9d4-db15-4510-9cdd-e4494c0debc7
# ╠═1d293c88-437b-4eaf-bdd1-13714b422199
# ╟─3887dfd0-af75-4b76-a2b9-eae1e8f528d6
# ╠═41a9e3f1-1199-443d-9ca8-f79498046c91
# ╟─5fcb573b-279c-4cab-a7e5-171fe7c95e5a
# ╟─24cbe083-8f96-4cda-81c3-85a2f8a2ad72
# ╟─5317fdf1-891c-4960-8e9e-1dbf2b10f136
# ╠═84bd502f-7c73-482e-b61b-61b5958443e5
# ╠═e107f8c6-1244-45b9-8531-daad47890166
# ╠═861fa355-dbe9-42db-974b-745a62bb0dac
# ╠═480e4b1c-b8a2-42e6-8314-2364e994c73f
# ╟─a78f96a9-d7f5-42ae-87c1-306749005f9c
# ╠═0a7f3eba-b884-4763-8815-9bd77bce32c4
# ╟─35b5542d-f9c8-4c67-afc2-3e7d9873a0e1
# ╟─473a2ab8-ff38-435a-895d-2e4607c696d7
# ╟─50501fcf-e803-4423-80c8-b3617573f94c
# ╟─b156cb65-77ab-4ad1-8203-1eb9c07ffc84
# ╠═fc46ef3e-2abb-4569-9efd-a938c6457156
# ╟─5a5be650-067e-453e-ade3-c3d55347ee44
# ╟─939ba0ee-125f-4278-b4fc-98887e82dc37
# ╟─b69d72be-50fe-4e60-bc40-58f468aad621
# ╠═768c9b2e-0bc2-4d5c-a73a-9bc0961378b8
# ╟─00a98e61-4495-47b8-ae7a-58c8f5939f14
# ╟─8a780c81-5123-4bf4-a57c-2272531ef94f
# ╟─e99b8757-25c2-4a2a-b557-7d22fadfc90d
# ╟─0f327b1f-b2c8-4b85-a555-cbb99c7794ff
# ╟─564fa804-eb3f-4821-a624-1b5df794cb7e
# ╟─ddf043f9-513d-42e0-8239-ded82dabe158
# ╠═adb61fee-a36a-4407-bd67-a2b6d99fd036
# ╠═98e26abd-1718-4243-9c1a-64a3aea73a27
# ╠═d7cd0958-74e4-4e36-846a-13f16009af98
# ╟─7783bbb4-2ccc-4030-9a8d-3c1d452b4813
# ╟─ad68780e-4314-426c-a0d5-566610840438
# ╟─58e85e32-44e0-43a4-81f0-c9309293d7fc
# ╟─fe8218e2-8436-44b4-bd97-3f39328f0e6c
# ╟─e8d400ad-383b-48d5-99fc-4924ca1dcad9
# ╟─fc8bcc7b-ff77-4a99-9bf3-8109037854a0
# ╟─62c8aa52-3f45-4493-94b5-f3257d2a9b42
# ╟─eef4740f-c347-4c80-a551-01921527e176
# ╟─ce05702a-89a8-4d91-8ebb-686beff4b28a
# ╟─4ed7f6c4-a817-40d9-bf1c-26aee3386048
# ╟─df03c69a-d61e-415d-9496-c412bf07f484
# ╟─7066e192-7c31-4478-8bb4-9d1e5bc964a8
# ╟─798bb59d-e91c-4a4f-b393-7e11c13e1277
# ╟─7816c882-82a9-42d7-8b6f-badc5662b03b
# ╟─3ede394b-f1f2-4dd6-8fb2-a4b6b4472734
# ╟─818b0d83-a2a3-4edc-be97-f274a4f9a12f
# ╟─19d6eccc-06f9-43b2-b485-10694c42581a
