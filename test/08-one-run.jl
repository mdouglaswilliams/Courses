# Lesson 8, one run is not an answer

interval(margin; result = "average(results) - margin, average(results) + margin") =
    "function my_interval(results)\n\tmargin = $margin\n\treturn $result\nend"
difference(new, old) = "my_difference(run) = mean_wait($new) - mean_wait($old)"
steady(; between = "", first = "\t\tstart_simulation(until = warm_up)\n", second = "\t\tstart_simulation(until = warm_up + measure)\n", after = "") =
    "function my_steady_queue(run, warm_up, measure)\n\ttellers = Resource(2, \"tellers\"; history = false)\n\t@simulation begin\n" *
    "\t\t@schedule at 0 endless_arrivals(run, tellers)\n$first$between$second$after\tend\n\treturn tellers.queue_length.stats.mean\nend"
const RESET = "\t\treset_stats!(tellers)\n"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_8 = [
    ("function my_interval(", "check_interval(", interval("1.96 * deviation(results) / sqrt(length(results))"),
     [interval("1.96 * deviation(results)") => "single result", interval("1.96 * deviation(results) / length(results)") => "square root",
      interval("deviation(results) / sqrt(length(results))") => "1.96 is missing", interval("2") => "your margin is 2.0",
      interval("1.96 * deviation(results) / sqrt(length(results))"; result = "average(results) + margin, average(results) - margin") => "wrong way round",
      interval("1.96 * deviation(results) / sqrt(length(results))"; result = "average(results), average(results) + margin") => "in the middle",
      interval("1"; result = "margin") => "two numbers", interval("1.96 * deviation(result)") => "stopped with an error"]),
    ("runs_needed", "check_runs(", "runs_needed = 2_500",
     ["runs_needed = 500" => "0.22", "runs_needed = 1_000" => "still too large", "runs_needed = 10_000" => "more than enough",
      "runs_needed = 0" => "no run", "runs_needed = \"many\"" => "to be a number"]),
    ("my_verdicts", "check_verdicts(", "my_verdicts = [\"better\", \"can't tell\", \"worse\", \"better\"]",
     ["my_verdicts = [\"worse\", missing, missing, missing]" => "idea 1 again", "my_verdicts = [\"better\", \"worse\", \"worse\", \"better\"]" => "just as well",
      "my_verdicts = [\"better\", \"can't tell\", \"better\", \"better\"]" => "longer",
      "my_verdicts = [\"better\", \"can't tell\", \"worse\", \"can't tell\"]" => "very close",
      "my_verdicts = [\"good\", missing, missing, missing]" => "in quotes", "my_verdicts = [1]" => "four answers"]),
    ("my_difference(run)", "check_difference(", difference("run; saved = 0.3", "run"),
     [difference("run", "run; saved = 0.3") => "new minus old", difference("run", "run") => "always 0",
      difference("run + 1; saved = 0.3", "run") => "same run number", difference("run; saved = 0.3", "ran") => "stopped with an error",
      "my_difference(run) = missing" => "return a number"]),
    ("function my_steady_queue(", "check_steady(", steady(between = RESET),
     [steady(after = RESET) => "Nothing is counted", steady(first = RESET * "\t\tstart_simulation(until = warm_up)\n") => "everything from the start",
      steady(second = "") => "only the warm-up", steady(between = RESET, second = "\t\tstart_simulation(until = warm_up + 2 * measure)\n") => "Only add a line",
      steady(between = "\t\treset_stats!(teller)\n") => "stopped with an error"]),
]

shown(start) = replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#37;" => "%", "&#43;" => "+")
percent(start) = parse(Int, match(r"(\d+)\s*%", replace(shown(start), r"^.*?(such pairs|such intervals)" => ""))[1])

open_lesson("08-one-run.jl")

@testset "Lesson 8, one run is not an answer" begin

test_untouched()
test_exercises(LESSON_8; not_yet = ["check_interval(", "check_difference(", "check_steady("])

@testset "the controls" begin
    seen = Set{String}()
    for number in 1:40
        set_control!(:number, number)
        @test isempty(red_cells())
        push!(seen, match(r"By this, the\s+(new|old)", shown("show_pair("))[1])
    end
    @test seen == Set(["new", "old"])
    set_control!(:number, 17)
    # The lesson opens with a pair that gives the wrong answer, like the manager's
    @test occursin(r"By this, the\s+old", shown("show_pair("))
    for (i, inside) in enumerate((false, false, false, missing, true, true))
        set_control!(:warm_up, i)
        @test isempty(red_cells())
        text = shown("show_warm_up(")
        println("warm-up ", (0, 50, 100, 200, 400, 800)[i], ": ", strip(text))
        ismissing(inside) || @test occursin("is inside", text) == inside
    end
end

@testset "the numbers in the text are right" begin
    ten = in_notebook(:ten_runs)
    @test minimum(ten) < 2 && maximum(ten) > 8 && maximum(ten) < 12
    println("wrong with one run of each: ", percent("how_often_wrong("), "%, one-run intervals: ", percent("one_run_intervals("), "%")
    @test 36 <= percent("how_often_wrong(") <= 42
    @test 20 <= percent("one_run_intervals(") <= 40
    (old, new, spread, spread_same, spread_other, few, many) = in_notebook(quote
        let old = [mean_wait(run) for run in 1:15_000], new = [mean_wait(run; saved = 0.3) for run in 1:15_000]
            catches(n) = average([abs(average(old[k+1:k+n]) - 4.0) < margin(old[k+1:k+n]) for k in 0:n:15_000-n])
            average(old), average(new), deviation(old), deviation(new .- old), deviation(circshift(new, 1) .- old), catches(10), catches(100)
        end
    end)
    println("true means ", old, " and ", new, ", intervals from 10 and 100 runs catch ", few, " and ", many)
    @test old ≈ 4.0 atol = 0.1
    @test new - old ≈ -0.8 atol = 0.06
    @test (old - new) / old ≈ 0.2 atol = 0.02
    @test 1.96 * spread / sqrt(100) ≈ 0.5 atol = 0.04
    @test (spread_other / spread_same)^2 > 20
    @test few ≈ 0.87 atol = 0.04
    @test many > 0.88
    # The chart of 40 intervals
    chart = string(find_cell("show_intervals(").output.body)
    missed = count("misses</text>", chart)
    println(missed, " of the 40 intervals miss")
    @test 1 <= missed <= 5
    # The bank that never closes
    long = in_notebook(:(let r = [steady_queue(run, 2_000, 20_000) for run in 1:60]; average(r), margin(r), any(isnan, steady_queue(run, 0, 500) for run in 1:1000) end))
    println("in the long run ", long)
    @test long[1] ≈ 2.75 atol = 0.15
    @test !long[3]
end

end

close_lesson()
