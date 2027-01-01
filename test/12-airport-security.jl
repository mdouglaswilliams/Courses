# Lesson 12, project: airport security

late(body) = "function my_late(stays)\n\treturn $body\nend"
effect(body) = "function my_effect(new, old)\n$body\nend"
const DIFFERENCE = "\tdifference = new .- old\n"
plan(officers, lanes, searchers) = "my_plan = (; officers = $officers, lanes = $lanes, searchers = $searchers)"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_12 = [
    ("my_done", "check_done(", "my_done = [6, 7, 8]",
     ["my_done = [2, missing, missing]" => "But then it is searched", "my_done = [5, 7, 8]" => "never waits", "my_done = [6, 3, 4]" => "still on the belt",
      "my_done = [6, 8, 9]" => "When is the lane free", "my_done = [6, 7, 9]" => "after passenger 2", "my_done = [\"six\", 7, 8]" => "need to be numbers", "my_done = 6" => "three numbers"]),
    ("function my_late(", "check_late(", late("100 * count(stay -> stay > 20, stays) / length(stays)"),
     [late("count(stay -> stay > 20, stays)") => "into a percentage", late("count(stay -> stay > 20, stays) / length(stays)") => "Multiply by 100", late("100 * count(stay -> stay >= 20, stays) / length(stays)") => "exactly 20",
      late("100 * count(stay -> stay <= 20, stays) / length(stays)") => "in time", late("sum(stays) / length(stays)") => "Count those", late("stays") => "return a number", late("count(stay > 20, stays)") => "stopped with an error"]),
    ("my_plan", "check_plan(", plan(2, 3, 2),
     [plan(2, 4, 1) => "head of the queue", plan(2, 5, 1) => "head of the queue", plan(3, 3, 1) => "Hardly anybody waits", plan(2, 2, 1) => "more than 2%", plan(2, 4, 2) => "cheaper", plan(3, 3, 2) => "cheaper",
      plan(2, 3, 3) => "cheaper", plan(0, 3, 1) => "whole number", "my_plan = 3" => "as it was"]),
    ("function my_effect(", "check_effect(", effect(DIFFERENCE * "\treturn average(difference) - margin(difference), average(difference) + margin(difference)"),
     [effect("\tdifference = old .- new\n\treturn average(difference) - margin(difference), average(difference) + margin(difference)") => "old − new",
      effect(DIFFERENCE * "\treturn average(difference) + margin(difference), average(difference) - margin(difference)") => "comes first",
      effect(DIFFERENCE * "\treturn average(difference) - margin(new) - margin(old), average(difference) + margin(new) + margin(old)") => "too large",
      effect(DIFFERENCE * "\treturn average(difference), average(difference)") => "on both sides", effect(DIFFERENCE * "\treturn average(difference)") => "two numbers",
      effect("\treturn average(new) - margin(new), average(new) + margin(new)") => "Work out", effect(DIFFERENCE * "\treturn average(diference), 0") => "stopped with an error"]),
]

shown(start) = replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#37;" => "%", "&#43;" => "+", "−" => "-")
share(plan) = in_notebook(:(average(late_shares($plan))))
const NOW = (; officers = 2, lanes = 3, searchers = 1)

open_lesson("12-airport-security.jl")

@testset "Lesson 12, airport security" begin

test_untouched()
test_exercises(LESSON_12; not_yet = ["check_effect("])

# The passenger is too long to write out here for each answer, so change its comment
@testset "check_passenger(" begin
    cell = find_cell("@process my_passenger(")
    untouched = cell.code
    @test occursin("right after the passport check", feedback("check_passenger(")[2])
    search = "if morning.search[i] > 0\n\t\t\t@with_resource airport.searchers begin\n\t\t\t\twork(morning.search[i])\n\t\t\tend\n\t\tend"
    answer(; lane = "argmin(people, airport.lanes)", inside = search, after = "") =
        "lane = $lane\n\t@with_resource lane begin\n\t\twork(morning.xray[i])\n\t\t$inside\n\tend$after"
    for (text, hint) in [answer(; inside = "") => "nobody's bag is searched", answer(; inside = "", after = "\n\t" * search) => "inside the block",
                         answer(; lane = "airport.lanes[1]") => "wrong one", answer(; lane = "argmin(l -> l.queue_length[], airport.lanes)") => "wrong one",
                         answer(; inside = "work(5)") => "In your airport, it is", answer(; lane = "argmin(people, airport.lane)") => "stopped with an error"]
        type!(cell, replace(untouched, "# Your turn" => text))
        title, said = feedback("check_passenger(")
        @test title == "Not yet"
        occursin(hint, said) || println("expected ", hint, ": ", said)
        @test occursin(hint, said)
        @test isempty(red_cells())
    end
    type!(cell, replace(untouched, "# Your turn" => answer()))
    @test first(feedback("check_passenger(")) == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(answer(), c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "the sliders" begin
    for (name, values) in ((:n_officers, (1, 4, 2)), (:n_lanes, (4, 1, 2)), (:n_searchers, (3, 2, 1))), value in values
        set_control!(name, value)
        @test isempty(red_cells())
        @test occursin("Late:", shown("show_plan(("))
    end
    @test occursin("as much as today", shown("show_plan(("))
end

@testset "the plans" begin
    @test occursin("nothing but rounding", shown("show_empty_airport(")) || occursin("no difference but rounding", shown("show_empty_airport("))
    costs = Dict()
    for officers in 2:3, lanes in 2:5, searchers in 1:3
        p = (; officers, lanes, searchers)
        costs[p] = (in_notebook(:(extra_cost($p))), share(p))
    end
    # With one officer, more than half are late whatever else there is
    @test share((; officers = 1, lanes = 5, searchers = 3)) > 50
    enough = [p => cost for (p, (cost, late)) in costs if late <= 2]
    cheapest = minimum(last, enough)
    @test [p for (p, cost) in enough if cost == cheapest] == [(; officers = 2, lanes = 3, searchers = 2)]
    today, officer, lane, lanes, search = share(NOW), share((; NOW..., officers = 3)), share((; NOW..., lanes = 4)), share((; NOW..., lanes = 5)), share((; NOW..., searchers = 2))
    table, fewer = share((; NOW..., table = true)), share((; NOW..., lanes = 2, table = true))
    println("late: ", (; today, officer, lane, lanes, search, table, fewer))
    @test today > 10
    @test search < 0.5 && lanes > 2 && lane > 2
    @test abs(officer - today) < 0.5
    @test in_notebook(:(let s = late_shares((; TODAY..., table = true)); average(s) + margin(s) end)) < 2
    @test in_notebook(:(let s = late_shares((; TODAY..., lanes = 2, table = true)); average(s) + margin(s) end)) < 2
    text = shown("show_today(")
    println(text)
    busy = [parse(Int, m[1]) for m in eachmatch(r"(\d+)%", last(split(text, "Busy")))]
    @test busy[3] < busy[2] && isapprox(busy[3], 70; atol = 3)
    # The queue is longest at the end of the rush
    slowest = in_notebook(quote
        let runs = runs_of(TODAY), bins = [Float64[] for _ in 1:24]
            for run in runs, (time, stay) in zip(run.arrivals, run.stays)
                push!(bins[floor(Int, time / 10) + 1], stay)
            end
            argmax(average.(bins))
        end
    end)
    println("slowest ten minutes start at ", 5 + (slowest - 1) / 6)
    @test 16 <= slowest <= 19
end

# The playback has its own passenger, who also writes down the times. It has to do the same as the model.
@testset "the playback" begin
    plans = [NOW, (; NOW..., searchers = 2), (; NOW..., lanes = 4), (; NOW..., table = true), (; NOW..., lanes = 2, table = true)]
    for plan in plans, run in (1, 17, 32)
        same, ordered, number = in_notebook(quote
            let morning = busy_morning($run), r = record($plan; morning), searched = morning.search .> 0
                starts = [morning.arrivals r.passport_start (r.passport_start .+ morning.passport) r.lane_start (r.lane_start .+ morning.xray)]
                (r.done == first(run_airport(morning, $plan)),
                 all(diff(starts; dims = 2) .>= -1e-9) && all(r.search_start[searched] .>= starts[searched, 5] .- 1e-9) &&
                     r.done ≈ ifelse.(searched, r.search_start .+ morning.search, starts[:, 5]),
                 extrema(r.lane))
            end
        end)
        @test same
        @test ordered
        @test number == (1, plan.lanes)
    end
    cells = [string(c.output.body) for c in notebook.cells if startswith(c.code, "playback(")]
    @test length(cells) == 2
    println("size of the playbacks: ", sizeof.(cells))
    @test all(<(80_000), sizeof.(cells))
    for (html, shown_plans) in zip(cells, (plans[1:3], plans[[1, 4, 5]]))
        rows = [(parse(Int, m[1]), parse(Int, m[2])) for m in eachmatch(r"<td>(\d+) of \d+</td><td>(\d+)</td>", html)]
        println("late, and minutes that lanes wait: ", rows)
        @test first.(rows) == [in_notebook(:(count(>(20), first(run_airport(busy_morning(1), $p)) .- busy_morning(1).arrivals))) for p in shown_plans]
        # What the text says: the lanes stand still today, and hardly or never with the better plans
        @test rows[1][2] > 60
        @test rows[2][2] < rows[1][2] / 5
    end
    # With a fourth lane, the lanes wait even longer
    let waits = [parse(Int, m[1]) for m in eachmatch(r"</td><td>(\d+)</td></tr>", cells[1])]
        @test waits[3] > waits[1]
    end
end

@testset "how much depends on the bags" begin
    table = Dict()
    for (k, percent) in enumerate(6:2:16)
        set_control!(:search_share, k)
        @test isempty(red_cells())
        table[percent] = [parse(Float64, m[1]) for m in eachmatch(r"([\d.]+)%", shown("show_sensitivity("))]
        println(percent, " of 100: ", table[percent])
    end
    # Today, a fourth lane, a second officer, a table, both
    @test table[8][2] <= 2 && table[8][3] <= 2 && table[8][4] <= 2 && table[8][1] > 2
    @test table[12][3] <= 2 && table[12][4] > 2
    @test table[14][3] > 2 && table[14][4] > 2
    @test all(row[5] <= 2 for row in values(table))
end

end

close_lesson()
