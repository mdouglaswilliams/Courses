"""
Checks the exercises of lesson 12, "Project: airport security". They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using ..Tools
using Random: Xoshiro

export check_done, check_passenger, check_late, check_plan, check_effect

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

failed(error, what = "Your function") =
    not_yet("$what stopped with an error:\n\n```\n$(first(split(sprint(showerror, cause(error)), '\n')))\n```")

short(x) = replace(string(round(x; digits = 2)), "-" => "−")
number(x) = x isa Real && !(x isa Bool)
together(list) = join(short.(list), ", ", " and ")

# Exercise 1

const DONE = [6, 7, 8]

function check_done(done)
    done isa Union{Tuple,AbstractVector} && length(done) == 3 || return not_yet("Keep `my_done` a list of three numbers.")
    all(ismissing, done) && return unanswered("Start with passenger 1, who doesn't have to wait for anything.")
    all(x -> ismissing(x) || number(x), done) || return not_yet("The answers need to be numbers.")
    for i in 1:3
        x = done[i]
        ismissing(x) && return unanswered("Good so far. What about passenger $i?")
        x ≈ DONE[i] && continue
        i == 1 && x == 2 && return not_yet("At minute 2, the bag of passenger 1 has been X-rayed. But then it is searched.")
        i == 1 && return not_yet("Passenger 1 never waits. Add up the passport, the X-ray and the search.")
        i == 2 && x == 3 && return not_yet("Passenger 2 gets to the lane at minute 2. But the bag of passenger 1 is still on the belt.")
        i == 2 && return not_yet("Passenger 2 has to wait at the passport check until minute 1, and then at the lane. When is the lane free?")
        return not_yet("Passenger 3 comes to the lane after passenger 2. When is passenger 2 done there?")
    end
    correct("One search holds up everybody behind it.")
end

# Exercise 2

const SMALL = (; arrivals = [0, 0.5, 1.5], premium = [false, false, false], passport = [1, 1, 1], xray = [1, 1, 1], search = [4, 0, 0])
const SMALL_PLAN = (; officers = 1, lanes = 1, searchers = 1)

"A random morning for the test, with many searches."
function test_morning(k)
    rng = Xoshiro(k)
    n = 60
    (; arrivals = cumsum(rand(rng, n)), premium = rand(rng, n) .< 0.3, passport = 0.3 .+ 0.6 .* rand(rng, n),
       xray = 0.4 .+ 0.6 .* rand(rng, n), search = [rand(rng) < 0.3 ? 2 + 3 * rand(rng) : 0.0 for _ in 1:n])
end
const TEST_PLANS = [(; officers = 2, lanes = 3, searchers = 1), (; officers = 1, lanes = 2, searchers = 2)]

function check_passenger(passenger, run_airport)
    passenger isa Function || return not_yet("Keep `my_passenger` a process.")
    new_passenger(args...) = Base.invokelatest(passenger, args...)
    small, large = try
        first(run_airport(SMALL, SMALL_PLAN, new_passenger)),
        [first(run_airport(test_morning(k), plan, new_passenger)) for k in 1:3 for plan in TEST_PLANS]
    catch error
        return failed(error, "The airport")
    end
    right = [first(run_airport(test_morning(k), plan)) for k in 1:3 for plan in TEST_PLANS]
    test = "The three passengers of step 1 should be done at 6, 7 and 8. "
    if !(small ≈ DONE)
        any(isnan, small) && return not_yet(test * "In your airport, passenger $(findfirst(isnan, small)) is never done.")
        small ≈ [1, 2, 3] && return not_yet(test * "In your airport, they leave right after the passport check, at 1, 2 and 3.")
        small ≈ [2, 3, 4] && return not_yet(test * "In your airport, it is 2, 3 and 4, as nobody's bag is searched.")
        small ≈ [6, 3, 4] && return not_yet(test * "In your airport, it is 6, 3 and 4: the lane goes on during the search. Put the search **inside** the block of the lane.")
        small ≈ [5, 6, 7] && return not_yet(test * "In your airport, it is 5, 6 and 7. Does the X-ray come before the search, and does each take its own time?")
        return not_yet(test * "In your airport, it is $(together(small)).")
    end
    all(large .≈ right) && return correct("The three passengers of step 1 are done at 6, 7 and 8, and in larger airports, everybody chooses the shortest lane.")
    not_yet("The three passengers of step 1 are right. But in an airport with several lanes, some passengers go to the wrong one. Choose with `argmin(people, airport.lanes)`, **after** the passport check.")
end

# Exercise 3

function check_late(f)
    f isa Function || return not_yet("Keep `my_late` a function.")
    cases = [[5, 25, 10, 30] => 50, [20, 3, 4, 21, 7] => 20, [1, 2] => 0]
    found = try
        [Base.invokelatest(f, copy(stays)) for (stays, _) in cases]
    catch error
        return failed(error)
    end
    all(ismissing, found) && return unanswered("`count(f, list)` says for how many items `f` is true.")
    all(number, found) || return not_yet("The function should return a number.")
    found ≈ last.(cases) && return correct("Somebody who needs exactly 20 minutes is still in time.")
    test = "For the stays `[5, 25, 10, 30]`, it should be 50, and yours is $(short(found[1])). "
    found ≈ [2, 1, 0] && return not_yet(test * "You return how many are late. Turn that into a percentage.")
    found ≈ [0.5, 0.2, 0] && return not_yet(test * "Multiply by 100 to get a percentage.")
    found ≈ [50, 40, 0] && return not_yet("Somebody who needs exactly 20 minutes isn't late. Use `>`, and not `>=`.")
    found ≈ [50, 80, 100] && return not_yet("You count those who are in time.")
    not_yet(test * "Count those with more than 20 minutes, divide by the length of the list, and multiply by 100.")
end

# Exercise 4

const BEST = (; officers = 2, lanes = 3, searchers = 2)

function check_plan(plan, late_shares, extra_cost)
    plan isa NamedTuple && all(k -> haskey(plan, k), (:officers, :lanes, :searchers)) ||
        return not_yet("Keep `my_plan` as it was, with `officers`, `lanes` and `searchers`.")
    plan = (; plan.officers, plan.lanes, plan.searchers)
    all(x -> x isa Integer && !(x isa Bool) && 1 <= x <= 10, values(plan)) || return not_yet("Each number needs to be a whole number, from 1 to 10.")
    plan == (; officers = 2, lanes = 3, searchers = 1) && return unanswered("This is the airport of today. Try other plans with the sliders, and write the best one here.")
    plan == BEST && return correct("One more search officer, for 150. Nothing cheaper gets there.")
    shares = late_shares(plan)
    late = sum(shares) / length(shares)
    if late > 2
        plan.lanes > 3 && plan.searchers == 1 && return not_yet("With this plan, $(short(late))% are late. More lanes help less than you would think. What are the people at the head of the queue waiting for?")
        plan.officers > 2 && plan.searchers == 1 && return not_yet("With this plan, $(short(late))% are late. Hardly anybody waits at the passport check, so more officers there don't help.")
        return not_yet("With this plan, $(short(late))% are late. That is more than 2%.")
    end
    cost, best = extra_cost(plan), extra_cost(BEST)
    not_yet("This plan reaches the target, with $(short(late))% late. It costs $cost more than today. But there is a cheaper one. Change one thing at a time, and see what you can leave out.")
end

# Exercise 5

function check_effect(f)
    f isa Function || return not_yet("Keep `my_effect` a function.")
    old = repeat([10.0, 20.0, 6.0, 12.0], 10)
    new = old .- repeat([4.0, 6.0, 2.0, 4.0], 10)
    middle(x) = sum(x) / length(x)
    half(x) = 1.96 * sqrt(sum(abs2, x .- middle(x)) / (length(x) - 1)) / sqrt(length(x))
    found = try
        Base.invokelatest(f, copy(new), copy(old))
    catch error
        return failed(error)
    end
    found isa Union{Tuple,AbstractVector} && length(found) == 2 && all(number, found) || return not_yet("The function should return two numbers, the lower and the upper end.")
    low, high = found
    d = new .- old
    right = (middle(d) - half(d), middle(d) + half(d))
    ≈(a, b) = isapprox(collect(a), collect(b); atol = 1e-9)
    (low, high) ≈ right && return correct("If the whole interval is below 0, the new plan has fewer late passengers.")
    (low, high) ≈ (0, 0) && return not_yet("Take the difference of the two lists first, with `new .- old`.")
    (low, high) ≈ reverse(right) && return not_yet("The lower end comes first.")
    (low, high) ≈ (-right[2], -right[1]) && return not_yet("That is *old − new*. Take *new − old*, so that a negative number means fewer late passengers.")
    test = "For a test with 40 mornings, it should be $(short(right[1])) to $(short(right[2])), and yours is $(short(low)) to $(short(high)). "
    if isapprox((low + high) / 2, middle(d); atol = 1e-9)
        isapprox(abs(high - low) / 2, abs(half(new) - half(old)); atol = 1e-9) && return not_yet(test * "Margins can't be subtracted. Take the margin of the differences.")
        high - low > right[2] - right[1] && return not_yet(test * "The middle is right, but the margin is too large. Take the margin of the **differences**, so that it uses that the mornings are the same.")
        return not_yet(test * "The middle is right. Use `margin(difference)` on both sides.")
    end
    not_yet(test * "Work out `new .- old` first. Then take its average, minus and plus its margin.")
end

end
