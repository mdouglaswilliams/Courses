# Plays back what was recorded in the banks of lesson 9. 09-playback.js draws the picture.

module Playback

export playback

include(joinpath(@__DIR__, "..", "playback.jl"))

"How many people wait at a time, and how many of the two tellers are busy."
function state(time, day, record)
    here = findall(<=(time), day.arrivals)
    return count(i -> time < record.starts[i], here), count(i -> record.starts[i] <= time < record.starts[i] + day.minutes[i], here)
end

"For how many minutes a teller is free while somebody waits."
function wasted(day, record)
    times = sort([day.arrivals; record.starts; record.starts .+ day.minutes])
    total = 0.0
    for (from, to) in zip(times, times[2:end])
        to - from > 1e-6 || continue                # a difference of rounding, and not of time
        waiting, busy = state((from + to) / 2, day, record)
        waiting > 0 && busy < 2 && (total += to - from)
    end
    return total
end

"How many of the people who wait at a time saw somebody go first who came later."
overtaken_now(time, day, record) = count(eachindex(record.starts)) do i
    day.arrivals[i] <= time < record.starts[i] && any(s -> s <= time, record.starts[i+1:end])
end

"How many customers were served after somebody who came later."
overtaken(record) = count(i -> any(<(record.starts[i]), record.starts[i+1:end]), eachindex(record.starts))

"""
    playback(day, records; from = 60, to = 240)

Show the records of one day. A record is the name of a design, and what `record` returned for it. The
picture starts at the minute between `from` and `to` when most goes wrong in the second one: a teller is free while many wait for the other, or
many who wait have been overtaken.
"""
function playback(day, records; from = 60, to = 240)
    minutes = from:0.5:to
    shown = last(records[2])
    trouble(t) = ((waiting, busy) = state(t, day, shown); (busy < 2 ? waiting : 0) + overtaken_now(t, day, shown))
    plans = map(records) do (name, record)
        times = [numbers((record.joined[i], record.teller[i], record.starts[i])) for i in eachindex(record.starts)]
        "{name:$(quoted(name)),queues:$(record.queues),times:$(list(times))}"
    end
    waits(record) = record.starts .- day.arrivals
    decimals(x) = string(round(x; digits = 1))
    return player(joinpath(@__DIR__, "09-playback.js"); names = first.(records), plans, speed = 4,
        people = list(numbers((day.arrivals[i], day.minutes[i])) for i in eachindex(day.arrivals)),
        start = minutes[argmax(trouble.(minutes))],
        finish = ceil(Int, maximum(maximum(record.starts .+ day.minutes) for (_, record) in records)) + 1,
        table = [("This day", "Mean wait", "Longest wait", "Overtaken", "Minutes with a free teller while others wait");
                 [(name, decimals(sum(waits(r)) / length(r.starts)), decimals(maximum(waits(r))), overtaken(r), round(Int, wasted(day, r))) for (name, r) in records]],
        blue = "customer", orange = "customer who was overtaken by somebody who came later",
        description = "Two banks on the same day, one above the other. Customers are dots that wait in a queue and go to one of two tellers.")
end

end
