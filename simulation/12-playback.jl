# Plays back what was recorded at the airport of lesson 12. 12-playback.js draws the picture.

module Playback

export playback

include(joinpath(@__DIR__, "..", "playback.jl"))

"For how many minutes the lanes wait for a search officer, all of them together."
function standing_still(morning, record)
    get(record.plan, :table, false) && return 0.0
    searched = findall(>(0), morning.search)
    return sum(record.search_start[i] - record.lane_start[i] - morning.xray[i] for i in searched; init = 0.0)
end

"How many lanes stand still at a time, as a bag waits or is searched."
blocked(time, morning, record) =
    count(i -> morning.search[i] > 0 && record.lane_start[i] + morning.xray[i] <= time < record.done[i], eachindex(record.done))

"""
    playback(morning, records; from = 120)

Show the records of one morning. A record is the name of a plan, and what `record` returned for it. The
picture starts at the first minute after `from` at which most lanes of the first plan stand still.
"""
function playback(morning, records; from = 120)
    minutes = from:0.25:240
    stays(record) = record.done .- morning.arrivals
    plans = map(records) do (name, record)
        plan = record.plan
        times = [numbers((record.passport_start[i], record.lane[i], record.lane_start[i], record.search_start[i])) for i in eachindex(record.done)]
        "{name:$(quoted(name)),officers:$(plan.officers),lanes:$(plan.lanes),searchers:$(plan.searchers)," *
            "table:$(get(plan, :table, false)),late:$(list(findall(>(20), stays(record)))),times:$(list(times))}"
    end
    return player(joinpath(@__DIR__, "12-playback.js"); names = first.(records), plans,
        people = list(numbers((morning.arrivals[i], morning.passport[i], morning.xray[i], morning.search[i])) for i in eachindex(morning.arrivals)),
        start = minutes[argmax([blocked(t, morning, last(first(records))) for t in minutes])],
        finish = ceil(Int, maximum(maximum(record.done) for (_, record) in records)) + 1,
        table = [("This morning", "Late", "Minutes that lanes wait for a search officer");
                 [(name, "$(count(>(20), stays(record))) of $(length(record.done))", round(Int, standing_still(morning, record))) for (name, record) in records]],
        blue = "passenger", orange = "passenger whose bag has to be searched",
        description = "Two airports on the same morning, one above the other. Passengers are dots that go from the passport check to the lanes.")
end

end
