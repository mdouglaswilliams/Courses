# Plays back what was recorded at the furnaces of lesson 11. 11-playback.js draws the picture.

module Playback

export playback

include(joinpath(@__DIR__, "..", "playback.jl"))

"""
    playback(batch, records; from = 20)

Show the records of one batch. A record is the name of a furnace, and what `record` or `record_simple`
returned for it. The picture starts when the furnace at the top is coldest.
"""
function playback(batch, records; from = 20)
    step = last(first(records)).step
    whole(temps) = round.(Int, temps)
    plans = map(records) do (name, r)
        ingots = [list([short(r.starts[i]); short(r.done[i]); r.first[i]; whole(r.seen[i])]) for i in eachindex(r.done)]
        "{name:$(quoted(name)),pits:$(r.pits),furnace:$(list(whole(r.furnace))),ingots:$(list(ingots))}"
    end
    ingots = list(numbers((batch.arrivals[i], round(batch.cold[i]), round(batch.hot[i]))) for i in eachindex(batch.arrivals))
    first_furnace = last(first(records)).furnace
    early = round(Int, from / step) + 1
    mean(list) = string(round(sum(list) / length(list); digits = 1))
    return player(joinpath(@__DIR__, "11-playback.js"); names = first.(records), plans,
        people = "{step:$step,ingots:$ingots}",
        start = step * (early + argmin(first_furnace[early:end]) - 2),
        finish = ceil(Int, maximum(maximum(r.done) for (_, r) in records)) + 1,
        speed = 2, speeds = [(0.5, "half an hour per second"), (2, "2 hours per second"), (8, "8 hours per second")],
        table = [("This batch", "Wait, in hours", "Time to heat", "Stay", "Coldest furnace");
                 [(name, mean(r.starts .- batch.arrivals), mean(r.done .- r.starts), mean(r.done .- batch.arrivals), "$(round(Int, minimum(r.furnace)))°") for (name, r) in records]],
        blue = "cold ingot", orange = "ingot that is hot enough to be rolled",
        description = "Two furnaces with the same ingots, one above the other. Ingots are dots that wait, and heat up in the pits.")
end

end
