"""
Checks the exercises of lesson 4, "Inside an engine". They are here so that the notebook doesn't
give the answers away.

The learner's functions get an engine that is made here. It looks like the lesson's own, but
stops a main loop that would never end.
"""
module Checks

using ..Tools

export check_order, check_run, check_letters, check_work, check_give_back

struct Endless <: Exception end

"A list that gives up when it has been used far too often."
mutable struct LimitedList <: AbstractVector{Any}
    items::Vector{Any}
    uses::Int
end

use!(list) = (list.uses += 1) > 10_000 ? throw(Endless()) : list.items

Base.size(list::LimitedList) = size(use!(list))
Base.getindex(list::LimitedList, i::Int) = use!(list)[i]
Base.setindex!(list::LimitedList, x, i::Int) = use!(list)[i] = x
Base.insert!(list::LimitedList, i::Integer, x) = (insert!(use!(list), i, x); list)
Base.push!(list::LimitedList, x) = (push!(use!(list), x); list)
Base.popfirst!(list::LimitedList) = popfirst!(use!(list))
Base.pop!(list::LimitedList) = pop!(use!(list))
Base.deleteat!(list::LimitedList, i::Integer) = (deleteat!(use!(list), i); list)

mutable struct TestEngine
    clock::Float64
    events::LimitedList
    main::Task
end

TestEngine(clock = 0.0) = TestEngine(clock, LimitedList([], 0), current_task())

# Looking at the engine counts too, for a loop that only ever looks at the clock
function Base.getproperty(engine::TestEngine, name::Symbol)
    name === :main || use!(getfield(engine, :events))
    getfield(engine, name)
end

function add!(engine, time, action)
    place = count(event -> event.time <= time, engine.events.items) + 1
    insert!(engine.events, place, (; time = Float64(time), action))
end

mutable struct TestTellers
    free::Int
    waiting::Vector{Task}
end

"The first line of an error's message."
reason(error) = first(split(sprint(showerror, error), '\n'))

function failed(error, when = "")
    error isa MethodError && error.f === convert && first(error.args) === Function &&
        return not_yet("An action has to be a function that can be called later. Write `() -> ` in front of what it should do.")
    not_yet("Your function stopped with an error$when:\n\n```\n$(reason(error))\n```")
end

short(x) = isinteger(x) ? string(Int(x)) : string(round(x; digits = 3))

# Exercise 1

const ORDER = ["Ann arrives", "Bob arrives", "Cy arrives", "Bob leaves", "Ann leaves", "Cy leaves"]

function check_order(order)
    order isa AbstractVector && length(order) == 6 ||
        return not_yet("Keep `my_order` a list of six events.")
    all(ismissing, order[3:6]) && return unanswered("Replace each `missing` with an event, such as `\"Bob leaves\"`.")
    for (i, answer) in enumerate(ORDER)
        ismissing(order[i]) && return unanswered("Good so far. What is event number $i?")
        event = order[i] isa AbstractString ? join(split(lowercase(order[i])), " ") : ""
        event in lowercase.(ORDER) ||
            return not_yet("Event number $i needs to be a name in quotes and what they do, such as `\"Bob leaves\"`.")
        event == lowercase(answer) && continue
        i <= 2 && return not_yet("The first two were already right: Ann arrives, and then Bob arrives.")
        i == 3 && event == "bob leaves" &&
            return not_yet("Bob leaves at 3, and Cy arrives at 3. Which of the two events was put on the list first?")
        i == 5 && event == "cy leaves" &&
            return not_yet("Ann and Cy both leave at 6. Which of the two events was put on the list first?")
        return not_yet("Event number $i isn't right yet. Write down the time of each event, and look for the earliest one that is left.")
    end
    correct("When the times are the same, the event that was scheduled first goes first: Cy arrives before Bob leaves.")
end

# Exercise 2

function check_run(f)
    f isa Function || return not_yet("Keep `my_run!` a function.")
    engine = TestEngine()
    happened = Tuple{Int,Float64}[]
    action(time) = () -> push!(happened, (time, getfield(engine, :clock)))
    # The first one adds another, which comes before those that are on the list already
    add!(engine, 1, () -> (action(1)(); add!(engine, 2, action(2))))
    add!(engine, 4, action(4))
    add!(engine, 9, action(9))
    endless = false
    try
        # Called directly, Julia can take it for a function that never fails, and leave out the try
        Base.invokelatest(f, engine)
    catch error
        error isa Endless || return failed(error)
        endless = true
    end
    left = getfield(engine, :events).items
    endless && return not_yet("Your loop never ends. Does it take each event **off** the list, with `popfirst!`?")
    if isempty(happened)
        length(left) == 3 && return unanswered("Write the loop below the comments, or in their place.")
        return not_yet("The events come off the list, but nothing happens. Call the action, with `event.action()`.")
    end
    times = first.(happened)
    if times == [1, 2, 4, 9]
        for (time, clock) in happened
            clock == time && continue
            return not_yet("When the event of time $time happens, the clock says $(short(clock)). Before each action, set `engine.clock` to the time of the event.")
        end
        isempty(left) || return not_yet("All of the events happen, but they are still on the list. Take each one off, with `popfirst!`.")
        return correct("The clock jumps from 1 to 2, 4 and 9, and an event that is added during the run gets its turn too.")
    end
    length(times) == 1 && return not_yet("Only one event happens. Repeat the three steps with `while`, until the list is empty.")
    issorted(times) && return not_yet("Some events are left out. An action can add an event while the loop runs, so look at the list again each time, with `while !isempty(engine.events)`.")
    not_yet("The events happen in the order $(join(times, ", ")). The list is in order of time, so always take the first one, with `popfirst!`.")
end

# Exercise 3

const LETTERS = "EAFCBGD"

function check_letters(letters)
    letters isa AbstractString || return not_yet("Keep `my_letters` a text in quotes, such as `\"EA?????\"`.")
    mine = filter(c -> isletter(c) || c == '?', uppercase(letters))
    mine = first(split(mine, '?'))
    for (i, letter) in enumerate(mine)
        i > 7 && return not_yet("There are only seven letters.")
        letter == LETTERS[i] && continue
        i == 1 && return not_yet("The main code runs first. It only makes the two tasks, and doesn't start them.")
        start = "`$(LETTERS[1:i-1])` is right. "
        return not_yet(start * (
            i == 2 ? "Then the main code switches to Ann, who starts at her beginning." :
            i == 3 ? "Then Ann switches to the main code, which goes on after its first `yieldto`." :
            i == 4 ? "Then the main code switches to Bob, who starts at his beginning." :
            i == 5 ? "Then Bob switches to Ann. She has started before, so where does she go on?" :
            i == 6 ? "Then Ann switches. Look at which task she switches to." :
                     "Then the main code switches to Bob again. Where did he stop?"))
    end
    length(mine) == 7 && return correct("Each task goes on where it stopped, whoever switches to it.")
    length(mine) <= 1 ? unanswered("Replace each `?` with a letter.") :
        unanswered("Good so far. What is letter number $(length(mine) + 1)?")
end

# Exercise 4

function check_work(f)
    f isa Function || return not_yet("Keep `my_work` a function.")
    engine = TestEngine(10.0)
    main, back, problem = current_task(), false, nothing
    task = Task() do
        try
            Base.invokelatest(f, engine, 0.25)
            back = true
        catch error
            problem = error
        finally
            yieldto(main)
        end
    end
    yieldto(task)
    isnothing(problem) || return failed(problem)
    events = getfield(engine, :events).items
    if isempty(events)
        back && return unanswered("There is no event on the list yet, so no simulated time passes.")
        return not_yet("The process stops, but there is no event on the list that would bring it back. Schedule one **before** you switch to the main loop.")
    end
    back && return not_yet("The event is on the list, but the process doesn't stop. Switch to the main loop, with `yieldto(engine.main)`.")
    length(events) == 1 || return not_yet("One event is enough. Your function schedules $(length(events)).")
    event = only(events)
    event.time ≈ 10.25 || return not_yet("At time 10, `my_work(engine, 0.25)` schedules an event at $(short(event.time)). " *
        (event.time ≈ 0.25 ? "The time has to count from now, so add `engine.clock`." : "It should be at 10.25."))
    empty!(events)
    engine.clock = event.time
    try
        Base.invokelatest(event.action)
    catch error
        return failed(error, " when the event happened")
    end
    isnothing(problem) || return failed(problem, " when the process went on")
    back || return not_yet("The event happens, but the process doesn't go on. The action should switch to `me`. (Inside the action, `current_task()` is the main loop, as that is what calls it.)")
    correct("The process stops at 10, and goes on at 10.25. In between, the main loop is free to do other events.")
end

# Exercise 5

function check_give_back(f)
    f isa Function || return not_yet("Keep `my_give_back!` a function.")

    engine, tellers = TestEngine(10.0), TestTellers(0, [])
    try
        Base.invokelatest(f, engine, tellers)
    catch error
        return failed(error, " when nobody was waiting")
    end
    tellers.free == 1 && isempty(getfield(engine, :events).items) ||
        return not_yet("When nobody is waiting, one more teller should be free, and there is nothing to schedule. Ask first whether `tellers.waiting` is empty.")

    engine, main, woken = TestEngine(10.0), current_task(), Int[]
    waiting = [Task(() -> (push!(woken, i); yieldto(main))) for i in 1:2]
    tellers = TestTellers(0, copy(waiting))
    try
        Base.invokelatest(f, engine, tellers)
    catch error
        return failed(error, " when two customers were waiting")
    end
    events = getfield(engine, :events).items
    isempty(woken) || return not_yet("You switch to the next customer directly. Then the one who is leaving stops in the middle of this function, and nothing brings them back. Schedule the switch instead.")
    if isempty(events)
        length(tellers.waiting) == 2 && return not_yet("It works when nobody is waiting. But when two customers are, neither of them is woken.")
        return not_yet("The first customer is out of the queue, but there is no event that wakes them.")
    end
    length(events) == 1 || return not_yet("One teller is free for one customer, but you schedule $(length(events)) events.")
    event = only(events)
    event.time == 10 || return not_yet("The clock says 10, and the next customer is woken at $(short(event.time)). It should be now, at `engine.clock`.")
    tellers.free == 0 || return not_yet("The next customer gets this teller, but `tellers.free` has changed as well. Then somebody else could take the same teller.")
    length(tellers.waiting) == 1 || return not_yet("Take the customer whom you wake out of the queue, and only that one. `popfirst!` does it.")
    try
        Base.invokelatest(event.action)
    catch error
        return failed(error, " when the event happened")
    end
    isempty(woken) && return not_yet("The event happens, but it doesn't switch to the customer. Its action should be `() -> yieldto(...)`, with the task from the queue.")
    woken == [1] && tellers.waiting == waiting[2:2] ||
        return not_yet("The wrong customer goes next. Whoever has waited longest is the **first** in the queue.")
    correct("The teller goes straight from one customer to the next, without being free in between.")
end

end
