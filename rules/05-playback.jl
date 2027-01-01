# Plays back the rules of lesson 5 that move a tower. 05-playback.js draws the picture.

module Playback

export playback

include(joinpath(@__DIR__, "..", "playback.jl"))

"The ring and the peg in a fact such as `move(2, left, middle)`, as JavaScript, or null if there is none."
function goal_in(facts)
    for fact in facts
        m = match(r"^move\((\d+), (\w+), (\w+)\)$", fact)
        m === nothing || return "[$(m[1]),$(quoted(m[2])),$(quoted(m[3]))]"
    end
    return "null"
end

"""
    playback(runs)

Show the steps of the engine. A run has the number of rings, and the steps that `run_rules` gives.
"""
function playback(runs)
    name(rings) = "$rings rings"
    moves(steps) = count(s -> any(startswith("ring("), s.so), steps)
    plans = map(runs) do (rings, steps)
        # What each step did: the rule, the goal that it was about, the one that it has set, and if a ring has moved
        recorded = ["{rule:$(quoted(s.rule)),about:$(goal_in(s.because)),sets:$(goal_in(s.so)),moved:$(any(startswith("ring("), s.so))}" for s in steps]
        "{name:$(quoted(name(rings))),rings:$rings,steps:$(list(recorded))}"
    end
    return player(joinpath(@__DIR__, "05-playback.js"); names = [name(rings) for (rings, _) in runs], plans, alone = true, choose = "Tower of",
        people = "{}", start = 3.5, finish = maximum(length(steps) for (_, steps) in runs), tick = 0.05,
        speed = 1, speeds = [(0.5, "a step in 2 seconds"), (1, "1 step per second"), (3, "3 steps per second")],
        table = [("Tower", "Moves", "Steps of the engine"); [(name(rings), moves(steps), length(steps)) for (rings, steps) in runs]],
        blue = "rings", orange = "the ring that the goal is about",
        description = "Three pegs with rings. The text above them says which rule runs and what the goal is, and the rings move from the left peg to the right.")
end

end
