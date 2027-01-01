"""
Checks the exercises of lesson 11, "Quantities that change all the time". They are here so that the
notebook doesn't give the answers away.
"""
module Checks

using ..Tools
using EventLoom

export check_minutes, check_coffee, check_formula, check_milk, check_ingot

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

failed(error, what = "Your process") =
    not_yet("$what stopped with an error:\n\n```\n$(first(split(sprint(showerror, cause(error)), '\n')))\n```")

short(x) = replace(string(round(x; digits = 2)), "-" => "−")
number(x) = x isa Real && !(x isa Bool)
# The engine is this close, or closer
close_to(a, b) = all(isapprox.(a, b; atol = 1e-3))

exact(start, limit; room = 20, rate = 0.1) = log((start - room) / (limit - room)) / rate

# Exercise 1

function check_minutes(minutes)
    ismissing(minutes) && return unanswered("How far is the coffee from the 20 degrees of the room, at 90, at 55 and at 37.5?")
    number(minutes) || return not_yet("The answer needs to be a number.")
    13.5 <= minutes <= 14.5 && return correct("Every 7 minutes, the difference to the room is halved: 70, 35, 17.5.")
    10 <= minutes <= 11 && return not_yet("From 90 to 55 are 35 degrees, and from 55 to 37.5 only half as many. But the coffee is also cooler by then, so it cools more slowly.")
    6.5 <= minutes <= 7.5 && return not_yet("That is how long it takes from 55 to 37.5. Count from the beginning.")
    not_yet("The difference to the room is 70 degrees at first, and 35 after 7 minutes. What is it at 37.5 degrees?")
end

# Exercise 2

function check_coffee(coffee)
    coffee isa Function || return not_yet("Keep `my_coffee` a process.")
    cases = [(90, 40), (60, 30)]
    found = try
        map(cases) do (start, limit)
            ready = [NaN]
            @simulation begin
                @schedule at 0 Base.invokelatest(coffee, start, limit, ready)
                start_simulation(until = 60)
            end
            ready[1]
        end
    catch error
        return failed(error)
    end
    close_to(found, [exact(case...) for case in cases]) &&
        return correct("From 90 to 40 degrees, it takes $(short(found[1])) minutes.")
    all(isnan, found) && return not_yet("After an hour, the coffee still isn't down to 40 degrees. Does it cool at all? At 90 degrees, `temp.dt` should be −7. The sign says whether it falls.")
    any(isnan, found) && return not_yet("The coffee that starts at $(cases[findfirst(isnan, found)][1]) degrees is never down to $(cases[findfirst(isnan, found)][2]). The rate has to depend on `temp[]`.")
    close_to(found, [exact(case...; room = 0) for case in cases]) && return not_yet("Your coffee cools as if the room had 0 degrees. What counts is the **difference** to the 20 degrees of the room.")
    close_to(found, [(start - limit) / 7 for (start, limit) in cases]) && return not_yet("Your coffee always cools by 7 degrees a minute. That is right only at 90 degrees. Use `temp[]`.")
    not_yet("From 90 to 40 degrees, it should take $(short(exact(90, 40))) minutes, and yours takes $(short(found[1])). At 90 degrees, `temp.dt` should be −7, and at 30 degrees −1.")
end

# Exercise 3

function check_formula(f)
    f isa Function || return not_yet("Keep `my_formula` a function.")
    cases = [(90, 40), (60, 30), (80, 50)]
    found = try
        [Base.invokelatest(f, start, limit) for (start, limit) in cases]
    catch error
        return failed(error, "Your function")
    end
    all(ismissing, found) && return unanswered("The formula is above. In Julia, ÷ is `/` here, and × is `*`.")
    all(number, found) || return not_yet("The function should return a number.")
    right = [exact(case...) for case in cases]
    found ≈ right && return correct("For 90 and 40 degrees, that is $(short(right[1])) minutes, as in the simulation.")
    test = "From 90 to 40 degrees, it should be $(short(right[1])), and yours is $(short(found[1])). "
    found ≈ -right && return not_yet(test * "The fraction is upside down.")
    found ≈ 0.1 .* right && return not_yet(test * "Divide by 0.1 in the end.")
    found ≈ 0.01 .* right && return not_yet(test * "You multiply by 0.1. Divide by it.")
    found ≈ [log(start / limit) / 0.1 for (start, limit) in cases] && return not_yet(test * "Take the difference to the room, `start - 20` and `limit - 20`.")
    found ≈ [log(start - 20 / (limit - 20)) / 0.1 for (start, limit) in cases] && return not_yet(test * "`start - 20` needs parentheses, or only the 20 is divided.")
    not_yet(test * "Look at the parentheses.")
end

# Exercise 4

@process cup(start, milk, temps) begin
    temp = Variable(start; continuous = true)
    @schedule now milk(temp)
    hold(1)                      # it doesn't cool meanwhile
    temps[1] = temp[]
end

function check_milk(milk)
    milk isa Function || return not_yet("Keep `my_milk` an event.")
    starts = [90, 50]
    found = try
        map(starts) do start
            temps = [NaN]
            @simulation begin
                @schedule at 0 cup(start, temp -> Base.invokelatest(milk, temp), temps)
                start_simulation()
            end
            temps[1]
        end
    catch error
        return failed(error, "Your event")
    end
    found ≈ 0.8 .* starts .+ 1 && return correct("Coffee of 90 degrees has $(short(found[1])) with the milk.")
    found ≈ starts && return not_yet("The milk doesn't change anything yet. The mixture is 200 parts of 250 coffee, and 50 parts milk with 5 degrees.")
    test = "Coffee of 90 degrees should have 73 with the milk, and yours has $(short(found[1])). "
    found ≈ (starts .+ 5) ./ 2 && return not_yet(test * "That would be as much milk as coffee.")
    found ≈ 0.8 .* starts && return not_yet(test * "The milk has 5 degrees, and not 0.")
    found ≈ 0.2 .* starts .+ 4 && return not_yet(test * "You have the parts the wrong way round. There is more coffee than milk.")
    found ≈ 0.8 .* starts .+ 5 && return not_yet(test * "The 5 degrees of the milk count only for its part, 50 of 250.")
    found ≈ starts .+ 5 && return not_yet(test * "Temperatures don't add up. The mixture is between the two.")
    not_yet(test * "Multiply each temperature by its part of the mixture, and add them up.")
end

# Exercise 5

# Three ingots for two pits, so that the third has to wait
const BATCH = (; arrivals = [0.0, 1.0, 2.0], cold = [100.0, 200.0, 150.0], hot = [800.0, 1000.0, 900.0], speed = [0.10, 0.14, 0.12])

function check_ingot(ingot)
    ingot isa Function || return not_yet("Keep `my_ingot` a process.")
    log = (; waits = fill(NaN, 3), heats = fill(NaN, 3))
    try
        @simulation begin
            pits = Resource(2, "pits")
            for i in 1:3
                @schedule at BATCH.arrivals[i] Base.invokelatest(ingot, i, BATCH, pits, log)
            end
            start_simulation(until = 200)
        end
    catch error
        return failed(error)
    end
    heats = [Base.log((1500 - cold) / (1500 - hot)) / speed for (cold, hot, speed) in zip(BATCH.cold, BATCH.hot, BATCH.speed)]
    leaves = [heats[1], 1 + heats[2]]
    waits = [0, 0, minimum(leaves) - 2]
    if close_to(log.heats, heats)
        close_to(log.waits, waits) && return correct("An ingot stays in its pit for as long as it takes, here for $(join(short.(heats), ", ", " and ")) hours.")
        return not_yet("The ingots take the right time to heat, but they don't wait for a pit. Keep the heating inside `@with_resource`.")
    end
    all(iszero, log.heats) && return not_yet("The ingots leave at once, as cold as they came. Heat them in the place of the comment. If you do, look at the condition: it should be true only when the ingot is hot **enough**.")
    any(isnan, log.heats) && return not_yet("Ingot $(findfirst(isnan, log.heats)) is never hot enough. Does it get warmer? `temp.dt` should be positive, as the furnace is hotter than the ingot.")
    not_yet("Ingot 1 goes from 100 to 800 degrees with a speed of 0.10. It should take $(short(heats[1])) hours, and yours takes $(short(log.heats[1])). Use `batch.speed[i]` and `batch.hot[i]`, and the 1500 degrees of the furnace.")
end

end
