"""
Checks the exercises of lesson 3, "A bank by hand, then in code". They are here so that the
notebook doesn't give the answers away.
"""
module Checks

using EventLoom
using ..Tools

export check_starts, check_measures, check_ten, check_process, check_tellers

const STARTS = [0, 1, 5, 6, 10, 13, 14]
const FREED = Dict(5 => "Customer 3 is with a teller from minute 5, for 5 minutes. When is that teller free?",
                   6 => "Customer 5 took the first teller to become free. When does customer 5 leave, and is the other teller free any sooner?",
                   7 => "At which minute do customers 4 and 6 leave?")

near(x, y) = isapprox(x, y; atol = 0.006)
number(x) = x isa Real && !(x isa Bool)

# Exercise 1

function check_starts(starts)
    starts isa AbstractVector && length(starts) == 7 ||
        return not_yet("Keep `my_starts` a list of seven numbers.")
    all(ismissing, starts[5:7]) && return unanswered("Replace each `missing` with a minute.")
    for i in 1:7
        ismissing(starts[i]) && return unanswered("Good so far. Now customer $i.")
        number(starts[i]) || return not_yet("Customer $i needs a number, such as `10`.")
        starts[i] == STARTS[i] && continue
        i <= 4 && return not_yet("Customers 1 to 4 were already right. Put back `0, 1, 5, 6`.")
        return not_yet("Look at customer $i again. " * FREED[i])
    end
    correct("The waits are 0, 0, 2, 2, 4, 6 and 5 minutes, which is 19 minutes in all. So five of the seven wait. How close was your guess?")
end

# Exercise 2

function check_measures(wait, queue, utilization)
    answers = (wait, queue, utilization)
    all(ismissing, answers) && return unanswered()
    for (name, x) in zip(("my_mean_wait", "my_average_queue", "my_utilization"), answers)
        ismissing(x) && return unanswered("Now replace the `missing` of `$name`.")
        number(x) || return not_yet("`$name` needs a number, such as `19 / 7`.")
    end
    near(wait, 19 / 16) && return not_yet("`my_mean_wait` is for each customer. Divide by the number of customers.")
    near(wait, 19 / 5) && return not_yet("Count all seven customers in `my_mean_wait`, even the two who didn't wait.")
    near(wait, 19 / 7) || return not_yet("`my_mean_wait` isn't right. Add the seven waits, and divide by seven.")
    near(queue, 19 / 7) && return not_yet("`my_average_queue` is over time. Divide by the minutes, not by the customers.")
    near(queue, 19 / 16) || return not_yet("`my_average_queue` isn't right. All the waiting adds up to 19 minutes. How many minutes was the bank open?")
    near(utilization, 29 / 32) || isapprox(utilization, 0.91; atol = 0.001) ||
        return not_yet(near(utilization, 29 / 16) ?
            "There are two tellers, so there are twice as many teller minutes to share." :
            abs(utilization - 90.6) < 0.5 ?
            "That is the right share as a percentage. Give it as a number from 0 to 1." :
            "`my_utilization` isn't right. Add the seven service times, and divide by the minutes that two tellers have.")
    correct("A customer waits 2.71 minutes on average, 1.19 people are in the queue on average, and the tellers are busy 90.6% of the time.")
end

# Exercise 3

function check_ten(wait, longest)
    ismissing(wait) && ismissing(longest) && return unanswered()
    ismissing(wait) && return unanswered("Now replace the `missing` of `ten_mean_wait`.")
    ismissing(longest) && return unanswered("Now replace the `missing` of `ten_longest_queue`.")
    number(wait) && number(longest) || return not_yet("Both answers need to be numbers.")
    near(wait, 48) && return not_yet("48 minutes is all of the waiting. What is it for each customer?")
    near(wait, 4.8) || return not_yet("`ten_mean_wait` isn't right. The first five customers start at minutes 0, 1, 5, 7 and 10. Carry on from there.")
    longest == 5 || return not_yet("The mean wait is right, but the longest queue isn't. Look at minute 9.5, just after customer 9 arrives. Who has arrived but not started?")
    correct("The mean wait is 4.8 minutes. From minute 9.5 to minute 10, five people are in the queue.")
end

# Exercise 4

const ARRIVALS = [0, 1, 1.5, 2, 3.5, 6, 8, 8.5, 9.5, 10]
const MINUTES = [10, 4, 2, 3, 4, 3, 10, 4, 2, 3]

"Run the ten customers with the learner's process, and return the tellers."
function try_process(process)
    tellers = Resource(2, "tellers")
    @simulation begin
        for (a, m) in zip(ARRIVALS, MINUTES)
            @schedule at a process(m, tellers)
        end
        # A process that never ends would stop the notebook
        start_simulation(until = 1000.0)
    end
    tellers
end

"The message of the error inside the ones that EventLoom and Julia wrap it in."
function reason(error)
    while true
        if error isa TaskFailedException
            error = error.task.exception
        elseif error isa CompositeException
            error = first(error.exceptions)
        elseif hasproperty(error, :error) && error.error isa Exception
            error = error.error
        elseif hasproperty(error, :exception) && error.exception isa Exception
            error = error.exception
        else
            return first(split(sprint(showerror, error), '\n'))
        end
    end
end

function check_process(process)
    tellers = try
        try_process(process)
    catch error
        return not_yet("Your process stopped with an error:\n\n```\n$(reason(error))\n```")
    end
    (; wait, allocated) = tellers
    allocated[] > 0 && return not_yet("Some customers never give their teller back, so the others wait for ever.")
    wait.stats.n == 0 && return not_yet("Nobody takes a teller, so all ten customers are served at once. Put the work inside `@with_resource tellers begin` and `end`.")
    near(wait.stats.mean, 4.8) && return correct("Your process gives a mean wait of 4.8 minutes, the same as by hand.")
    # The minutes that the tellers were busy, which are none if the work is done outside
    busy = allocated.stats.n > 0 ? allocated.stats.mean * allocated.stats.n : 0.0
    busy < 0.01 && return not_yet("Everyone gets a teller, but gives it back at once. The work has to happen between `begin` and `end`.")
    not_yet("The mean wait is $(round(wait.stats.mean; digits = 2)) minutes, and by hand it was 4.8. Does each customer work for `minutes`?")
end

# Exercise 5

function check_tellers(n)
    ismissing(n) && return unanswered("Call `run_bank` with `ten_arrivals` and `ten_services` in a new cell. (The slider in part 5 is for the first morning.)")
    n isa Integer && !(n isa Bool) || return not_yet("The number of tellers has to be a whole number.")
    n < 1 && return not_yet("A bank without tellers serves nobody.")
    n < 3 && return not_yet("With $n, the mean wait is $(n == 1 ? 17.6 : 4.8) minutes.")
    n > 3 && return not_yet("That is enough, but fewer would do.")
    correct("With three tellers the mean wait is 0.8 minutes. They are busy 79% of the time, instead of 98%.")
end

end
