# Lesson 9, one queue or several?

random(body) = "function my_random_choice(tellers, day, i)\n$body\nend"
picked(rng) = random("\trng = $rng\n\treturn rand(rng, tellers)")
shortest(people; choose = "argmin(my_people, tellers)") =
    "begin\n\tmy_people(teller) = $people\n\tmy_shortest(tellers, day, i) = $choose\nend"
mover(body) = "function my_mover(teller, customers)\n$body\nend"
const IF_FREE = "\tpeople(teller) > 0 && return nothing\n"
overtaken_by(condition; list = "eachindex(starts)") = "function my_overtaken(starts)\n\treturn count(i -> $condition, $list)\nend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_9 = [
    ("function my_random_choice(", "check_random(", picked("Xoshiro(seed(day.run, 3, i))"),
     [random("\treturn rand(tellers)") => "other choices the second time", picked("Xoshiro(seed(day.run, 2, i))") => "That seed is taken",
      picked("Xoshiro(seed(day.run, 3))") => "all customers go to the same teller", picked("Xoshiro(seed(3, i))") => "the same on every day",
      picked("Xoshiro(seed(day.run, 4, i))") => "Use these three numbers", random("\treturn rand(Xoshiro(seed(day.run, 3, i)), 1:2)") => "a number",
      picked("Xoshiro(sed(day.run, 3, i))") => "stopped with an error"]),
    ("begin\n\tmy_people", "check_shortest(", shortest("teller.queue_length[] + teller.allocated[]"),
     [shortest("teller.queue_length[]") => "as good as a free one", shortest("teller.allocated[]") => "as good as a short one",
      shortest("-teller.queue_length[] - teller.allocated[]") => "where more people are", shortest("0"; choose = "tellers[2]") => "to the same teller", shortest("0"; choose = "tellers[isodd(i) ? 1 : 2]") => "add them up",
      shortest("teller.queue_length[] + teller.allocated[]"; choose = "1") => "a number", shortest("teller.queue[]") => "stopped with an error"]),
    ("function my_mover(", "check_mover(", mover(IF_FREE * "\treturn findlast(p -> p.state === :delayed, customers)"),
     [mover(IF_FREE * "\treturn findfirst(p -> p.state === :delayed, customers)") => "should be the last",
      mover("\treturn findlast(p -> p.state === :delayed, customers)") => "still at this teller",
      mover(IF_FREE * "\treturn length(customers)") => "isn't waiting",
      mover("\treturn findlast(p -> true, customers)") => "isn't waiting",
      mover(IF_FREE * "\tj = findlast(p -> p.state === :delayed, customers)\n\treturn isnothing(j) ? nothing : customers[j]") => "and not the process",
      mover("\tpeople(teller) == 0 && return nothing\n\treturn findlast(p -> p.state === :delayed, customers)") => "at the wrong time",
      mover("\treturn findlast(p -> p.stat === :delayed, customers)") => "stopped with an error"]),
    ("function my_overtaken(", "check_overtaken(", overtaken_by("any(s -> s < starts[i], starts[i+1:end])"),
     [overtaken_by("starts[i+1] < starts[i]"; list = "1:length(starts)-1") => "only at the next customer",
      "function my_overtaken(starts)\n\treturn sum(count(<(starts[i]), starts[i+1:end]) for i in eachindex(starts))\nend" => "only once",
      overtaken_by("any(s -> s > starts[i], starts[1:i-1])") => "were",
      overtaken_by("any(s -> s > starts[i], starts[i+1:end])") => "the answer should be",
      overtaken_by("starts[i+1] < starts[i]") => "stopped with an error",
      "function my_overtaken(starts)\n\treturn nothing\nend" => "return a number"]),
    ("my_designs", "check_designs(", "my_designs = [\"own queues\", \"one queue\", \"can't tell\", \"one queue\"]",
     ["my_designs = [\"one queue\", missing, missing, missing]" => "question 1 again",
      "my_designs = [\"own queues\", \"own queues\", \"can't tell\", \"one queue\"]" => "which row matters",
      "my_designs = [\"own queues\", \"one queue\", \"one queue\", \"one queue\"]" => "Is 0 inside",
      "my_designs = [\"own queues\", \"one queue\", \"can't tell\", \"own queues\"]" => "Only the last row",
      "my_designs = [\"both\", missing, missing, missing]" => "in quotes", "my_designs = [1]" => "four answers"]),
]

shown(start) = replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#37;" => "%", "&#43;" => "+")
mean_of(name, measure) = in_notebook(:(average($name.$measure)))

open_lesson("09-one-queue-or-several.jl")

@testset "Lesson 9, one queue or several?" begin

test_untouched()
test_exercises(LESSON_9; not_yet = ["check_random(", "check_shortest(", "check_mover(", "check_overtaken("])

"The interval in a row of the table under the slider."
function interval(row)
    text = replace(shown("show_walk("), "−" => "-")
    low, high = match(Regex("$row.*?(-?[\\d.]+) to\\s+(-?[\\d.]+)", "s"), text).captures
    parse(Float64, low), parse(Float64, high)
end

@testset "the slider agrees with exercise 5" begin
    # The walk, and whether one queue has less (-1), more (1), or can't be told apart (0)
    for (i, (walk, mean, longest)) in enumerate([(0, -1, -1), (3, -1, -1), (6, 0, -1), (10, 1, -1), (15, 1, -1), (20, 1, 0), (30, 1, 1)])
        set_control!(:walk, i)
        @test isempty(red_cells())
        side((low, high)) = low > 0 ? 1 : high < 0 ? -1 : 0
        println(walk, " seconds: mean ", interval("Mean wait"), ", longest ", interval("Longest wait"))
        @test side(interval("Mean wait")) == mean
        @test side(interval("Longest wait")) == longest
        @test side(interval("Overtaken")) == -1
    end
    set_control!(:walk, 1)
end

@testset "the numbers in the text are right" begin
    @test in_notebook(:(bank_waits(small_day, one_queue(), the_only_one))) == [0, 0, 2, 6]
    @test in_notebook(:(bank_waits(small_day, own_queues(), shortest_queue))) == [0, 0, 8, 1]
    for name in (:one, :blind, :shortest, :changing, :tangled)
        println(rpad(name, 10), join((round(mean_of(name, m); digits = 2) for m in (:mean, :longest, :passed)), "  "))
    end
    one, blind, short, changing = mean_of.((:one, :blind, :shortest, :changing), :mean)
    @test blind > 2one
    @test 60 * (short - one) ≈ 22 atol = 1
    low, high = in_notebook(:(let d = changing.mean .- one.mean; average(d) - margin(d), average(d) + margin(d) end))
    println("changing - one, in seconds: ", 60low, " to ", 60high)
    @test low < 0 < high && 60 * max(-low, high) < 1.2
    @test mean_of(:changing, :longest) - mean_of(:one, :longest) ≈ 2 atol = 0.3
    @test round(Int, mean_of(:changing, :passed)) == 12
    @test in_notebook(:(maximum(one.passed))) == 0
    @test mean_of(:tangled, :mean) > 1.5blind
    # The two mistakes, and the claim that a teller is never free while somebody waits
    @test find_cell("let\n\ttellers = fill").output.body == "true"
    @test in_notebook(:(overtaken([0, 3, 9, 10, 4, 15]), overtaken([0, 1, 9, 5, 6, 12]))) == (2, 1)
end

@testset "the playback" begin
    # What is recorded is what the model does, and nobody is served by a teller who is busy
    for day in (33, 1, 7), (recorded, waits) in (
            :(record(day, the_only_one; tellers = one_queue())) => :(bank_waits(day, one_queue(), the_only_one)),
            :(record(day, random_choice)) => :(bank_waits(day, own_queues(), random_choice)),
            :(record(day, shortest_queue)) => :(bank_waits(day, own_queues(), shortest_queue)),
            :(record(day, shortest_queue; changes = true)) => :(changing_waits(day)))
        same, alone, moved = in_notebook(quote
            let day = busy_day($day), r = $recorded
                mine(k) = sort([(r.starts[i], r.starts[i] + day.minutes[i]) for i in eachindex(r.starts) if r.teller[i] == k])
                (r.starts == day.arrivals .+ $waits,
                 r.queues == 1 || all(all(a[2] <= b[1] + 1e-9 for (a, b) in zip(mine(k), mine(k)[2:end])) for k in 1:2),
                 count(r.joined .!= r.teller))
            end
        end)
        @test same
        @test alone
        @test (moved > 0) == occursin("changes", string(recorded))
    end
    cells = [string(c.output.body) for c in notebook.cells if startswith(c.code, "playback(")]
    println("size of the playbacks: ", sizeof.(cells))
    @test length(cells) == 2
    for (html, designs) in zip(cells, ((:one, :blind), (:one, :changing, :shortest)))
        rows = [parse.(Float64, m.captures) for m in eachmatch(r"</td><td>([\d.]+)</td><td>([\d.]+)</td><td>(\d+)</td><td>(\d+)</td></tr>", html)]
        println("mean, longest, overtaken, free while somebody waits: ", rows)
        @test length(rows) == length(designs)
        for (shown_row, design) in zip(rows, designs)
            @test shown_row[1:3] == round.(in_notebook(:([$design.mean[33], $design.longest[33], $design.passed[33]])); digits = 1)
            # "its waits are close to the means of all 500 days"
            @test shown_row[1] ≈ mean_of(design, :mean) atol = 0.4
            # A teller is free while somebody waits, unless there is one queue or customers change
            @test (shown_row[4] == 0) == (design in (:one, :changing))
        end
    end
end

end

close_lesson()
