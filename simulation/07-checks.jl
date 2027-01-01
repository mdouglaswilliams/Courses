"""
Checks the exercises of lesson 7, "Random arrivals, and customers who give up". They are here so
that the notebook doesn't give the answers away. Those with random numbers leave room for more
than five standard errors, so that a right answer isn't refused by chance.
"""
module Checks

using EventLoom
using ..Tools

export check_gap, check_next_arrival, check_customer, check_best, check_absence

# A process that never ends would stop the notebook
const LIMIT = 1000.0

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

failed(error, what) =
    not_yet("Your $what stopped with an error:\n\n```\n$(first(split(sprint(showerror, cause(error)), '\n')))\n```")

short(x) = isinteger(x) ? string(Int(x)) : string(round(x; digits = 2))
number(x) = x isa Real && !(x isa Bool)

# Exercise 1

function check_gap(f)
    f isa Function || return not_yet("Keep `my_gap` a function.")
    n = 100_000
    for mean in (5, 0.5)
        gaps = try
            [Base.invokelatest(f, mean) for _ in 1:n]
        catch error
            return failed(error, "function")
        end
        all(number, gaps) || return not_yet("`my_gap($mean)` should return a number.")
        allequal(gaps) && return not_yet("`my_gap($mean)` returns $(short(gaps[1])) every time. Use the line above, with `rand()`.")
        minimum(gaps) < 0 && return not_yet("Some of the gaps are negative. The logarithm of a number below 1 is negative, so it needs a minus sign in front.")
        average = sum(gaps) / n
        isapprox(average, mean; rtol = 0.03) ||
            return not_yet("The mean of 100,000 gaps from `my_gap($mean)` is $(short(average)), and it should be $mean." *
                           (isapprox(average, 1; rtol = 0.03) ? " The line above has a mean of 1. How do you make every gap `mean` times as long?" : ""))
        below = count(<(mean), gaps) / n
        isapprox(below, 1 - exp(-1); atol = 0.01) ||
            return not_yet("The mean is right, but the distribution isn't exponential: $(round(Int, 100 * below))% of the gaps are shorter than the mean, and it should be 63%.")
    end
    correct("The mean is right, and 63% of the gaps are shorter than it.")
end

# Exercise 2

function check_next_arrival(f)
    f isa Function || return not_yet("Keep `my_next_arrival` a function.")
    # A quiet hour, a rush, and a quiet hour
    gaps, days, counts = [60, 2, 60], 3_000, zeros(3)
    try
        Base.invokelatest(f, 180.0, gaps) == Inf || return not_yet("After the last hour, the function should return `Inf`. Keep the first `if` as it was.")
        for day in 1:days
            time = 0.0
            for customer in 1:1_000
                next = Base.invokelatest(f, time, gaps)
                number(next) && !isnan(next) || return not_yet("The function should return a time, and it returns `$(repr(next))`.")
                next < time && return not_yet("At minute $(short(time)), the next customer comes at $(short(next)). That is in the past.")
                time = next
                time >= 180 && break
                counts[floor(Int, time / 60) + 1] += 1
            end
            time < 180 && return not_yet("In a day with three hours, there is no end to the customers. If the gap reaches beyond the hour, go on from the **end of the hour**, and not from `time`.")
        end
    catch error
        error isa StackOverflowError && return not_yet("The function calls itself for ever. If the gap reaches beyond the hour, go on from the **end of the hour**, and not from `time`.")
        return failed(error, "function")
    end
    counts ./= days
    test = "With mean gaps of 60, 2 and 60 minutes, about 1, 30 and 1 customers should come in the three hours. "
    found = join(round.(counts; digits = 1), ", ", " and ")
    # The means have standard errors of 0.02 and 0.1
    abs(counts[1] - 1) < 0.12 && abs(counts[2] - 30) < 0.7 && abs(counts[3] - 1) < 0.12 &&
        return correct("With mean gaps of 60, 2 and 60 minutes, $found customers come in the three hours. It should be 1, 30 and 1.")
    counts[2] < 1 && return not_yet(test * "On average, $found come, so the second hour is skipped. Hour number `hour` ends at `60 * hour`. Is that what you compare `next` with, and where you start again?")
    counts[2] < 20 && counts[1] < 1.12 && return not_yet(test * "On average, $found come. Many of the gaps from the first hour reach far into the second. If `next` is at or after `60 * hour`, start again from there.")
    not_yet(test * "On average, $found come. If `next` is at or after `60 * hour`, call the function again with `60 * hour` as the time.")
end

# Exercise 3

function check_customer(process)
    tellers, lost = Resource(1, "tellers"), Float64[]
    ended = try
        @simulation begin
            @schedule at 0 process(10, 5, tellers, lost)
            @schedule at 1 process(10, 5, tellers, lost)
            @schedule at 2 process(10, 20, tellers, lost)
            start_simulation(until = LIMIT)
        end
        tellers.wait.stats.n
    catch error
        return failed(error, "process")
    end
    test = "Three customers come to one teller at 0, 1 and 2, and each needs 10 minutes. The second has a patience of 5 minutes, and the third of 20. "
    gave_up = tellers.abandoned.stats.n
    ended == 3 && isempty(lost) && return not_yet(test * "All three are served, so nobody gives up. Put `patience=patience` between `tellers` and `begin`.")
    ended == 0 && gave_up == 0 && return not_yet(test * "None of them takes a teller.")
    gave_up == 2 && return not_yet(test * "The third gives up too. Use the `patience` of the customer, and not always the same one.")
    ended == 3 && return not_yet(test * "All three are served, but $(length(lost)) of them are written down as lost.")
    isempty(lost) && return not_yet(test * "The second one gives up, but isn't written down in `lost`.")
    length(lost) == 3 && return not_yet(test * "All three are written down as lost. Is `true` the last line inside `@with_resource`? And do you write somebody down only if `isnothing(served)`?")
    length(lost) == 2 && return not_yet(test * "Two are written down as lost, and they are the ones who were served. Write somebody down only if `isnothing(served)`.")
    lost ≈ [6] || return not_yet(test * "One is written down as lost, at $(short(lost[1])). It should be the second one, at 6. Write down `current_time()`.")
    correct("The second customer comes at 1 and gives up at 6. The third is patient, and is served at 10.")
end

# Exercise 4

const LOST = [45, 13, 2, 0, 0]

function check_best(n)
    ismissing(n) && return unanswered("Add up the pay and the lost customers for each row of the table.")
    n isa Integer && !(n isa Bool) || return not_yet("The number of tellers has to be a whole number.")
    n < 1 && return not_yet("Without tellers, all 118 customers are lost.")
    n == 2 && return correct("Two tellers cost 320, and about 13 lost customers cost 130. That is about 450 a day.")
    n > 5 && return not_yet("That is far more than the bank needs.")
    not_yet("With $n, the pay is $(160n), and the lost customers cost about $(10 * LOST[n]). That is about $(160n + 10 * LOST[n]) a day. Another number is cheaper.")
end

# Exercise 5

@process test_customer(i, tellers, starts) begin
    @with_resource tellers begin
        starts[i] = current_time()
        work(10)
    end
end

"One teller, who is wanted at 5 for an absence until 100, while one customer is there and another waits."
function try_absence(process)
    tellers, starts = Resource(1, "tellers"), zeros(3)
    @simulation begin
        @schedule at 0 test_customer(1, tellers, starts)
        @schedule at 1 test_customer(2, tellers, starts)
        @schedule at 5 process(100, tellers)
        @schedule at 200 test_customer(3, tellers, starts)
        start_simulation(until = LIMIT)
    end
    starts
end

function check_absence(process)
    starts = try
        try_absence(process)
    catch error
        return failed(error, "process")
    end
    test = "There is one teller, and a customer who is with them until 10. Another one waits. At 5, an absence until 100 begins. "
    starts[3] == 0 && return not_yet(test * "The teller never comes back.")
    starts[2] ≈ 100 && return correct("The teller finishes with the customer who is there, and leaves. The next one is served at 100, when the teller is back.")
    starts[2] == 10 && starts[3] == 200 &&
        return not_yet(test * "The customer who waits is served at 10, so the teller doesn't leave. " *
                       (took_teller(process) ? "Your absence takes a teller, but stands in the queue behind the customers. Give it a priority." :
                                               "Let the absence take a teller, with `@with_resource`."))
    not_yet(test * "The one who waits should be served at 100, and is served at $(short(starts[2])). Keep `work(until - current_time())` inside `@with_resource`.")
end

"Whether the process takes a teller at all."
function took_teller(process)
    tellers = Resource(1, "tellers")
    @simulation begin
        @schedule at 0 process(100, tellers)
        start_simulation(until = 50.0)
    end
    tellers.allocated[] > 0
end

end
