"""
Checks the exercises of lesson 9, "One queue or several?". They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using ..Tools
using EventLoom: Process, Resource, seed
using Random: Xoshiro

export check_random, check_shortest, check_mover, check_overtaken, check_designs

"The error inside the ones that Julia and EventLoom wrap it in."
function cause(error)
    while true
        if error isa TaskFailedException
            error = error.task.exception
        elseif error isa CompositeException
            error = first(error.exceptions)
        elseif hasproperty(error, :exception) && error.exception isa Exception
            error = error.exception
        else
            return error
        end
    end
end

"An answer that can't be used, with the hint that says why."
struct Unusable <: Exception
    hint::String
end

failed(error) = failed_with(cause(error))
failed_with(error::Unusable) = not_yet(error.hint)
failed_with(error) =
    not_yet("Your function stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")

short(x) = replace(string(round(x; digits = 2)), "-" => "−")
people(teller) = teller.queue_length[] + teller.allocated[]

const RUNS = 1:5
const DAYS_TO_PICK = 1:20       # more, as customers who all go to one teller might pick the same one on a few days

"Call the learner's choice, and make sure that it returns one of the tellers."
function guarded_choice(f)
    function (tellers, day, i)
        teller = Base.invokelatest(f, tellers, day, i)
        any(t -> t === teller, tellers) ||
            throw(Unusable("The function should return one of the `tellers`, and it returned something else$(teller isa Integer ? ", a number. `tellers[k]` is teller number `k`" : "")."))
        return teller
    end
end

# Exercise 1

function check_random(f, bank_waits, busy_day, own_queues)
    f isa Function || return not_yet("Keep `my_random_choice` a function.")
    choice = guarded_choice(f)
    picks(run) = (tellers = own_queues(); [choice(tellers, (; busy_day(run)...), i) === tellers[1] ? 1 : 2 for i in 1:100])
    right(kind...) = [(tellers = [1, 2]; rand(Xoshiro(seed(run, kind..., i)), tellers)) for run in DAYS_TO_PICK for i in 1:100]
    first_time, second_time = try
        reduce(vcat, picks.(DAYS_TO_PICK)), reduce(vcat, picks.(DAYS_TO_PICK))
    catch error
        return failed(error)
    end
    first_time == second_time ||
        return not_yet("The choice is random, but the same day gives other choices the second time. Use `rand(rng, tellers)`, with an `rng` that you make from a seed.")
    allequal(first_time) && return not_yet("Every customer goes to teller $(first(first_time)). Pick one with `rand(rng, tellers)`.")
    first_time == right(3) &&
        return correct("Each customer picks one at random, and the same customer picks the same teller every time.")
    first_time == right(2) &&
        return not_yet("That seed is taken: it makes the minutes of the customer. The choice would depend on them. Use 3 in place of 2.")
    all(run -> allequal(first_time[100 * (run - 1) + 1:100 * run]), DAYS_TO_PICK) &&
        return not_yet("On each day, all customers go to the same teller. The seed needs the number of the customer, `i`, too.")
    first_time[1:100] == first_time[101:200] &&
        return not_yet("The choices are the same on every day. The seed needs the number of the run, `day.run`, too.")
    not_yet("The choices are random and can be repeated, but they aren't those of `seed(day.run, 3, i)`. Use these three numbers, in this order, and pick once.")
end

# Exercise 2

function check_shortest(f, bank_waits, busy_day, own_queues)
    f isa Function || return not_yet("Keep `my_shortest` a function.")
    waits(choose) = [bank_waits(busy_day(run), own_queues(), choose) for run in RUNS]
    found = try
        waits(guarded_choice(f))
    catch error
        return failed(error)
    end
    like(measure) = found ≈ waits((tellers, day, i) -> argmin(measure, tellers))
    like(people) && return correct("The customers go where the fewest people are, and see the difference between a free teller and one without a queue.")
    like(t -> 0) && return not_yet("Everybody goes to the same teller. Either `my_people` is the same for both tellers, or it is smaller where **more** people are. Count the people.")
    like(t -> t.queue_length[]) &&
        return not_yet("You count those who wait, but not the one who is being served. So a busy teller without a queue looks as good as a free one.")
    like(t -> t.allocated[]) &&
        return not_yet("You count the one who is being served, but not those who wait. So a long queue looks as good as a short one.")
    not_yet("Some customers don't go to the teller with the fewest people. Count those who wait and those who are being served, and add them up.")
end

# Exercise 3

"Call the learner's mover, and make sure that whoever it names can change."
function guarded_mover(f)
    function (teller, customers)
        j = Base.invokelatest(f, teller, customers)
        isnothing(j) && return nothing
        j isa Process && throw(Unusable("Return the **number** of the customer, and not the process. `findlast` gives you the number."))
        j isa Integer && !(j isa Bool) && j in eachindex(customers) ||
            throw(Unusable("The function should return the number of a customer, or `nothing`."))
        customers[j].state === :delayed ||
            throw(Unusable("Customer $j should change, but isn't waiting. Take only those whose `state` is `:delayed`."))
        return j
    end
end

function check_mover(f, changing_waits, busy_day)
    f isa Function || return not_yet("Keep `my_mover` a function.")
    waits(mover) = [changing_waits(busy_day(run), mover) for run in RUNS]
    found = try
        waits(guarded_mover(f))
    catch error
        return failed(error)
    end
    waiting(p) = p.state === :delayed
    if_free(find) = (teller, customers) -> people(teller) > 0 ? nothing : find(waiting, customers)
    found ≈ waits(if_free(findlast)) && return correct("As soon as a teller has nobody left, the last of those who wait comes over.")
    found ≈ waits((teller, customers) -> nothing) && return not_yet("Nobody changes yet. If `people(teller)` is 0, find somebody who waits.")
    found ≈ waits(if_free(findfirst)) && return not_yet("Here the first of the waiting customers changes. It should be the last one.")
    found ≈ waits((teller, customers) -> findlast(waiting, customers)) &&
        return not_yet("Customers change although somebody is still at this teller. Return `nothing` if `people(teller)` isn't 0.")
    not_yet("Some customers change at the wrong time, or the wrong ones do. If `people(teller)` is 0, it should be the last of those who wait, and otherwise nobody.")
end

# Exercise 4

# The starts, and how many were overtaken. In the first, 9 and 10 were. In the second, only 9 was,
# but by two customers
const DAYS = [[0, 3, 9, 10, 4, 15] => 2, [0, 1, 9, 5, 6, 12] => 1, [0, 1, 2] => 0, [8, 1, 7, 2, 6, 3] => 3]

function check_overtaken(f)
    f isa Function || return not_yet("Keep `my_overtaken` a function.")
    found = try
        [Base.invokelatest(f, copy(starts)) for (starts, _) in DAYS]
    catch error
        return failed(error)
    end
    all(x -> x isa Real && !(x isa Bool), found) || return not_yet("The function should return a number.")
    right = last.(DAYS)
    found == right && return correct("For the starts `$(first(DAYS[1]))`, that makes 2: those who started at 9 and at 10, as somebody after them started at 4.")
    pairs(s) = count(s[j] < s[i] for i in eachindex(s) for j in i+1:length(s))
    passing(s) = count(j -> any(>(s[j]), s[1:j-1]), eachindex(s))
    neighbors(s) = count(i -> s[i+1] < s[i], 1:length(s)-1)
    all(iszero, found) && return not_yet("You count nobody. Replace `false` with a question about customer `i`: did anybody after them start earlier?")
    like(g) = found == [g(starts) for (starts, _) in DAYS]
    like(pairs) && return not_yet("You count a customer once for each person who overtook them. Count each customer only once.")
    like(neighbors) && return not_yet("You look only at the next customer. Somebody further back can overtake too.")
    like(passing) && return not_yet("You count those who overtook somebody. Count those who **were** overtaken.")
    k = findfirst(found .!= right)
    not_yet("For the starts `$(first(DAYS[k]))`, the answer should be $(right[k]), and yours is $(found[k]).")
end

# Exercise 5

const DESIGNS = ["own queues", "one queue", "can't tell", "one queue"]
const REASONS = ["Set the slider to 10 seconds, and look at the mean wait. The interval is for one minus own, so what does it mean if it is above 0?",
                 "Set the slider to 10 seconds. For people who mustn't wait very long, which row matters?",
                 "Set the slider to 6 seconds, and look at the interval of the mean wait. Is 0 inside?",
                 "Only the last row matters to this office. Which design has the lower number there?"]

function check_designs(designs)
    designs isa AbstractVector && length(designs) == 4 || return not_yet("Keep `my_designs` a list of four answers.")
    all(ismissing, designs) && return unanswered("Set the slider to the walk of each question, and look at the row that matters.")
    tidy(x) = x isa AbstractString ? replace(lowercase(strip(x)), "’" => "'", "cannot" => "can't", "cant" => "can't") : ""
    for i in 1:4
        ismissing(designs[i]) && return unanswered("Good so far. What about question $i?")
        design = tidy(designs[i])
        design in DESIGNS || return not_yet("The answer to question $i needs to be `\"one queue\"`, `\"own queues\"` or `\"can't tell\"`, in quotes.")
        design == DESIGNS[i] || return not_yet("Look at question $i again. $(REASONS[i])")
    end
    correct("The same two banks, and the answer depends on what you want.")
end

end
