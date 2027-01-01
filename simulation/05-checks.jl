"""
Checks the exercises of lesson 5, "Events, and the bug when two happen at once". They are here so
that the notebook doesn't give the answers away.

The learner's events get a bank that is made here. It looks like the lesson's own, but stops
events that would go on for ever.
"""
module Checks

using EventLoom
using ..Tools

export check_arrive, check_leave, check_minute_six, check_careful_leave, check_form

struct Endless <: Exception end

mutable struct TestBank
    arrivals::Vector{Float64}
    services::Vector{Float64}
    walk::Float64
    free::Int
    queue::Vector{Int}
    starts::Vector{Float64}
    uses::Int
end

# Nobody is done before the check is
TestBank(customers; walk = 0.5, free = 2, queue = Int[]) =
    TestBank(1.0:customers, fill(1000.0, customers), walk, free, queue, zeros(customers), 0)

function Base.getproperty(bank::TestBank, name::Symbol)
    setfield!(bank, :uses, getfield(bank, :uses) + 1)
    getfield(bank, :uses) > 10_000 && throw(Endless())
    getfield(bank, name)
end

"The error inside the ones that Julia and EventLoom wrap it in."
function cause(error)
    while true
        if error isa TaskFailedException
            error = error.task.exception
        elseif error isa CompositeException
            error = first(error.exceptions)
        elseif hasproperty(error, :error) && error.error isa Exception
            error = error.error
        else
            return error
        end
    end
end

function failed(error, what = "event")
    error = cause(error)
    error isa Endless && return not_yet("Your $what goes on for ever.")
    not_yet("Your $what stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")
end

@event look(bank, seen) begin
    push!(seen, bank.free)
end

"""
Run one event of a bank at time 10, and return how many tellers are free at 10.25, which is while
the next customer walks to the teller.
"""
function try_event(f, bank)
    seen = Int[]
    @simulation begin
        @schedule at 10 f(bank, 1)
        @schedule at 10.25 look(bank, seen)
        start_simulation(until = 100.0)
    end
    only(seen)
end

short(x) = isinteger(x) ? string(Int(x)) : string(round(x; digits = 2))
names(queue) = isempty(queue) ? "nobody" : join(("C$i" for i in queue), ", ")

const REMINDER = "(If you have written something already: an event only happens when it is scheduled, so `start(bank, i)` needs `@schedule` in front of it.)"

# Exercise 1

function check_arrive(f, start)
    f isa Function || return not_yet("Keep `my_arrive` an event.")
    # Four customers, a minute apart, and nobody leaves
    bank = TestBank(4)
    try
        @simulation begin
            @schedule at 1 f(bank, 1)
            start_simulation(until = 100.0)
        end
    catch error
        return failed(error)
    end
    (; starts, queue, free) = bank
    started = findall(>(0), starts)
    isempty(started) && isempty(queue) &&
        return unanswered("Customers arrive, but none of them gets to a teller or into the queue. $REMINDER")
    if started == [1, 2] && queue == [3, 4] && free == 0
        starts[1:2] ≈ [1.5, 2.5] || return not_yet("C1 arrives at 1 and starts at $(short(starts[1])). The walk took half a minute in this test, so schedule `start` in `bank.walk`.")
        return correct("The first two go to a teller, and the next two into the queue, in the right order.")
    end
    length(started) + length(queue) == 1 &&
        return not_yet("Only the first customer arrives. Keep the lines that schedule the next one.")
    1 in queue && return not_yet("C1 joins the queue, although both tellers are free. Ask first whether `bank.free` is more than 0.")
    3 in started && return not_yet("C3 goes to a teller, although both are busy.")
    started == [1] && 2 in queue &&
        return not_yet("C2 finds no teller, although one is free. Does your event change `bank.free`? By the rule, `start` does that.")
    started == [1, 2] && queue == [4, 3] && return not_yet("C4 is in front of C3. Join the **end** of the queue, with `push!`.")
    started == [1, 2] && isempty(queue) && return not_yet("The first two go to a teller, but the next two are lost. Put them into `bank.queue`.")
    not_yet("Four customers arrive at a bank with two tellers. C1 and C2 should start, and C3 and C4 should wait. But $(names(started)) started, and $(names(queue)) waited.")
end

# Exercise 2

function check_leave(f, start)
    f isa Function || return not_yet("Keep `my_leave` an event.")
    empty, full = TestBank(4; free = 0), TestBank(4; free = 0, queue = [3, 4])
    before = try
        try_event(f, empty)
        try_event(f, full)
    catch error
        return failed(error)
    end
    empty.free == 0 && before == 0 && full.queue == [3, 4] &&
        return unanswered("Nothing has changed yet when a customer leaves.")
    empty.free == 1 || return not_yet("When nobody is waiting, one more teller should be free. Now there are $(empty.free).")
    full.queue == [3, 4] && return not_yet("The teller is free, but C3 and C4 still wait. Take the first one out of the queue, with `popfirst!`.")
    full.queue == [3] && return not_yet("C4 goes next, but C3 has waited longer. Take the **first** one out of the queue, with `popfirst!`.")
    full.queue == [4] || return not_yet("Only one customer can go to the teller, but two have left the queue.")
    full.starts[3] == 0 && return not_yet("C3 is out of the queue, but never starts. Schedule `start` for them, with `@schedule` in front.")
    full.starts[3] ≈ 10.5 || return not_yet("C1 leaves at 10, and C3 starts at $(short(full.starts[3])). The walk took half a minute in this test, so schedule `start` in `bank.walk`.")
    full.free == 0 || return not_yet("After C3 has started, $(replace(string(full.free), "-" => "−")) tellers are free, and it should be 0. By the rule, `start` takes a teller, so `leave` has to give one back **every time**.")
    correct("One teller comes free, and the first in the queue goes there.")
end

# Exercise 3

const MINUTE_SIX = ["C1 leaves", "C5 arrives", "C4 starts", "C5 starts"]

function check_minute_six(order)
    order isa AbstractVector && length(order) == 4 ||
        return not_yet("Keep `my_minute_six` a list of four events.")
    all(ismissing, order[2:4]) && return unanswered("Replace each `missing` with one of the three events.")
    tidy(x) = x isa AbstractString ? join(split(lowercase(x)), " ") : ""
    for (i, answer) in enumerate(MINUTE_SIX)
        ismissing(order[i]) && return unanswered("Good so far. What is event number $i?")
        event = tidy(order[i])
        event in lowercase.(MINUTE_SIX) || return not_yet("Event number $i needs to be one of the three, in quotes.")
        event == lowercase(answer) && continue
        i == 1 && return not_yet("The first event was already right: C1 leaves.")
        event == "c1 leaves" && return not_yet("C1 leaves only once.")
        i == 2 && event == "c4 starts" && return not_yet("C4's start is put on the list when C1 leaves, at minute 6. C5's arrival was put there when C4 arrived. Which one is in front?")
        event == "c5 starts" && i == 2 && return not_yet("C5 can't start before arriving.")
        i == 3 && event == "c5 starts" && return not_yet("Both starts are put on the list at minute 6: C4's when C1 leaves, and C5's when C5 arrives. Which was first?")
        return not_yet("Event number $i isn't right yet. Each event happens once.")
    end
    correct("C5 arrives between C1's leaving and C4's start, and finds a teller who seems to be free. Open the solution to see the whole morning.")
end

# Exercise 4

function check_careful_leave(f, start)
    f isa Function || return not_yet("Keep `my_careful_leave` an event.")
    empty, full = TestBank(4; free = 0), TestBank(4; free = 0, queue = [3, 4])
    walking = try
        try_event(f, empty)
        try_event(f, full)
    catch error
        return failed(error)
    end
    empty.free == 1 || return not_yet("When nobody is waiting, one more teller should be free. Now there are $(empty.free).")
    full.queue == [3, 4] && return not_yet("C3 and C4 still wait. The first one in the queue should get the teller.")
    full.queue == [4] || return not_yet("C3 should leave the queue, and only C3. Now $(names(full.queue)) is in it.")
    full.starts[3] == 0 && return not_yet("C3 is out of the queue, but never starts. Schedule `careful_start` for them.")
    walking == 1 && return not_yet("While C3 walks to the teller, the bank says that a teller is free. But that teller is promised to C3. When should `bank.free` go up, and when not?")
    walking == 0 && full.free == 0 || return not_yet("While C3 walks to the teller, $(replace(string(walking), "-" => "−")) tellers are free. It should be 0, as it was before.")
    full.starts[3] ≈ 10.5 || return not_yet("C1 leaves at 10, and C3 starts at $(short(full.starts[3])). The walk took half a minute in this test, so schedule `careful_start` in `bank.walk`.")
    correct("The teller goes straight from C1 to C3. There is no moment at which somebody else could take them.")
end

# Exercise 5

function check_form(process)
    tellers, starts = Resource(1, "tellers"), zeros(2)
    try
        @simulation begin
            @schedule at 0 process(1, 2, 5, tellers, starts)
            @schedule at 1 process(2, 2, 5, tellers, starts)
            start_simulation(until = 1000.0)
        end
    catch error
        return failed(error, "process")
    end
    test = "Two customers come to one teller at 0 and 1, fill in a form for 2 minutes, and need 5 minutes with the teller. "
    starts ≈ [2, 7] && return correct("The second customer fills in the form while the first one is with the teller, and starts at 7.")
    starts ≈ [0, 5] && return not_yet(test * "The first one starts at 0, so without filling in the form first.")
    starts ≈ [2, 9] && return not_yet(test * "The second one starts at 9, and it should be 7. The teller waits while the customer writes. Fill in the form **before** taking a teller.")
    starts ≈ [0, 7] && return not_yet(test * "The first one starts at 0, so the form comes too late.")
    not_yet(test * "They should start at 2 and 7, and they start at $(short(starts[1])) and $(short(starts[2])).")
end

end
