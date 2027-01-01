# Plays back the bouncing balls of lesson 2. 02-playback.js draws the picture.

module Playback

export playback

include(joinpath(@__DIR__, "..", "playback.jl"))

"How high a ball gets between the first and the second time that it is on the ground."
function first_bounce(heights)
    down = findfirst(==(0), heights)
    again = something(findnext(==(0), heights, down + 1), length(heights))
    return maximum(heights[down:again])
end

"""
    playback(exact_height, runs; from = 4.5)

Show 10 seconds of a ball beside the exact one. `exact_height` gives the height of that one after some
seconds. A run is the size of a step, and the times and heights that came out.
"""
function playback(exact_height, runs; from = 4.5)
    exact = exact_height.(0:0.01:10)
    name(dt) = "steps of $dt s"
    plans = ["{name:$(quoted(name(dt))),step:$dt,heights:$(numbers(heights))}" for (dt, (_, heights)) in runs]
    top = 5 * ceil(Int, maximum(maximum(heights) for (_, (_, heights)) in runs) / 5)
    meters(x) = string(round(x; digits = 1))
    return player(joinpath(@__DIR__, "02-playback.js"); names = [name(dt) for (dt, _) in runs], plans, alone = true, choose = "Ball in",
        people = "{top:$top,exact:$(numbers(exact))}", start = from, finish = 10, tick = 0.05,
        speed = 0.5, speeds = [(0.25, "a quarter of real time"), (0.5, "half of real time"), (1, "real time")],
        table = [("Ball", "First bounce reaches, in meters"); ("exact", "11.25"); [(name(dt), meters(first_bounce(heights))) for (dt, (_, heights)) in runs]],
        blue = "in steps", orange = "exact",
        description = "Two balls that bounce, side by side: the exact one, and one that was simulated in steps.")
end

end
