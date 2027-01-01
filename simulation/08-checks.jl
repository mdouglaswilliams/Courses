"""
Checks the exercises of lesson 8, "One run is not an answer". They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using ..Tools

export check_interval, check_runs, check_verdicts, check_difference, check_steady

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

failed(error) =
    not_yet("Your function stopped with an error:\n\n```\n$(first(split(sprint(showerror, cause(error)), '\n')))\n```")

short(x) = replace(string(round(x; digits = 2)), "-" => "−")
number(x) = x isa Real && !(x isa Bool)

# Exercise 1

# Their mean is 5, and their standard deviation 2
const RESULTS = [3.0, 7.0, 3.0, 7.0, 5.0]

function check_interval(f)
    f isa Function || return not_yet("Keep `my_interval` a function.")
    results = repeat(RESULTS, 20)
    interval = try
        Base.invokelatest(f, results)
    catch error
        return failed(error)
    end
    interval isa Union{Tuple,AbstractVector} && length(interval) == 2 && all(number, interval) ||
        return not_yet("The function should return two numbers, the lower and the upper end.")
    low, high = interval
    n, middle = length(results), 5.0
    spread = sqrt(sum(abs2, results .- middle) / (n - 1))
    right = 1.96 * spread / sqrt(n)
    test = "For 100 results with a mean of 5 and a deviation of $(short(spread)), "
    abs(high + low - 2middle) < 1e-9 || return not_yet(test * "you return $(short(low)) and $(short(high)). The mean should be in the middle.")
    found = (high - low) / 2
    found ≈ 0 && return not_yet(test * "the margin is still 0. Put the formula in its place.")
    found ≈ -right && return not_yet("The two ends are the wrong way round. The lower one comes first.")
    found ≈ right && return correct(test * "the interval goes from $(short(low)) to $(short(high)).")
    found ≈ 1.96 * spread && return not_yet(test * "your margin is $(short(found)). That is for a single result. The mean of many is better, so divide by `sqrt(length(results))`.")
    found ≈ 1.96 * spread / n && return not_yet(test * "your margin is $(short(found)), and it should be $(short(right)). Divide by the **square root** of the number of results.")
    found ≈ spread / sqrt(n) && return not_yet(test * "your margin is $(short(found)), and it should be $(short(right)). The 1.96 is missing.")
    not_yet(test * "your margin is $(short(found)), and it should be $(short(right)).")
end

# Exercise 2

function check_runs(n)
    ismissing(n) && return unanswered("By how much does the margin have to shrink? And what does the square root do?")
    number(n) || return not_yet("The answer needs to be a number.")
    2_400 <= n <= 2_800 && return correct("A margin that is 5 times smaller needs 25 times the runs.")
    n == 500 && return not_yet("That is 5 times as many runs. But the margin gets smaller only by the **square root** of that, to about 0.22.")
    n <= 0 && return not_yet("That is no run at all.")
    n < 2_400 && return not_yet("With $(round(Int, n)) runs, the margin is about $(short(0.5 * sqrt(100 / n))). That is still too large.")
    not_yet("That is more than enough: the margin would be about $(round(0.5 * sqrt(100 / n); digits = 3)). Fewer runs will do.")
end

# Exercise 3

const VERDICTS = ["better", "can't tell", "worse", "better"]
const REASONS = ["The whole interval is below 0. The new wait minus the old one is negative, so which one is shorter?",
                 "The difference could be −0.5, and it could just as well be 0.3.",
                 "The whole interval is above 0, so the new waits are longer.",
                 "The whole interval is below 0, although it is very close to it. The question is only whether there is a difference."]

function check_verdicts(verdicts)
    verdicts isa AbstractVector && length(verdicts) == 4 || return not_yet("Keep `my_verdicts` a list of four answers.")
    all(ismissing, verdicts) && return unanswered("Look at each interval. Is 0 inside it?")
    tidy(x) = x isa AbstractString ? replace(lowercase(strip(x)), "’" => "'", "cannot" => "can't", "cant" => "can't") : ""
    for i in 1:4
        ismissing(verdicts[i]) && return unanswered("Good so far. What about idea $i?")
        verdict = tidy(verdicts[i])
        verdict in VERDICTS || return not_yet("The answer for idea $i needs to be `\"better\"`, `\"worse\"` or `\"can't tell\"`, in quotes.")
        verdict == VERDICTS[i] || return not_yet("Look at idea $i again. $(REASONS[i])")
    end
    correct("Idea 4 is better too, but only by about a second. Being sure of a difference doesn't make it a large one.")
end

# Exercise 4

function check_difference(f, mean_wait)
    f isa Function || return not_yet("Keep `my_difference` a function.")
    runs = [3, 17, 58]
    found = try
        [Base.invokelatest(f, run) for run in runs]
    catch error
        return failed(error)
    end
    all(number, found) || return not_yet("The function should return a number.")
    old, new = mean_wait.(runs), mean_wait.(runs; saved = 0.3)
    found ≈ new .- old && return correct("Both banks now serve the same customers, so only the form makes a difference.")
    found ≈ old .- new && return not_yet("The customers are the same now. But the difference should be new minus old, so that it is negative if the new bank is better.")
    all(≈(0; atol = 1e-12), found) && return not_yet("The difference is always 0. Is `saved = 0.3` still there, for the new bank?")
    found ≈ mean_wait.(runs .+ 1000; saved = 0.3) .- old && return not_yet("The new bank still gets the customers of run `run + 1000`, and the old one those of `run`. Which number makes them the same?")
    not_yet("For run 3, the difference should be $(short(new[1] - old[1])), and yours is $(short(found[1])). Give both banks the same run number.")
end

# Exercise 5

function check_steady(f, steady_queue)
    f isa Function || return not_yet("Keep `my_steady_queue` a function.")
    cases = [(1, 300, 400), (2, 500, 200)]
    found = try
        [Base.invokelatest(f, case...) for case in cases]
    catch error
        return failed(error)
    end
    all(number, found) || return not_yet("The function should return a number, the average queue.")
    right = [steady_queue(case...) for case in cases]
    found ≈ right && return correct("It counts only what happens after the warm-up.")
    any(isnan, found) && return not_yet("Nothing is counted at all. The statistics have to start again **between** the two parts of the run, and not at the end.")
    found ≈ [steady_queue(run, 0, warm_up + measure) for (run, warm_up, measure) in cases] &&
        return not_yet("It still counts everything from the start. Forget the statistics of the warm-up, with `reset_stats!(tellers)`, when it is over.")
    found ≈ [steady_queue(run, 0, warm_up) for (run, warm_up, _) in cases] &&
        return not_yet("It counts only the warm-up. Keep the second `start_simulation`, after the reset.")
    not_yet("For run 1, with a warm-up of 300 and then 400 minutes, the average queue should be $(short(right[1])), and yours is $(short(found[1])). Only add a line between the two parts of the run.")
end

end
