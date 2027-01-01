# Lesson 7, random arrivals, and customers who give up

const NEXT_START = "function my_next_arrival(time, gaps)\n\thour = floor(Int, time / 60) + 1\n\tif hour > length(gaps)\n\t\treturn Inf\n\tend\n\tnext = time + random_gap(gaps[hour])\n"
next_with(body) = NEXT_START * body * "\treturn next\nend"
again(from; when = "next >= 60 * hour") = next_with("\tif $when\n\t\treturn my_next_arrival($from, gaps)\n\tend\n")
customer(; with = " patience=patience", last = "\n\t\ttrue", ask = "isnothing(served)", note = "push!(lost, current_time())") =
    "@process my_customer(minutes, patience, tellers, lost) begin\n\tserved = @with_resource tellers$with begin\n\t\twork(minutes)$last\n\tend\n\tif $ask\n\t\t$note\n\tend\nend"
absence(with; work = "until - current_time()") =
    "@process my_absence(until, tellers) begin\n\t@with_resource tellers$with begin\n\t\twork($work)\n\tend\nend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_7 = [
    ("my_gap(mean)", "check_gap(", "my_gap(mean) = -mean * log(1 - rand())",
     ["my_gap(mean) = mean * log(1 - rand())" => "minus sign", "my_gap(mean) = -log(1 - rand())" => "as long",
      "my_gap(mean) = 2 * mean * rand()" => "50% of the gaps", "my_gap(mean) = -log(1 - rand()) / mean" => "should be 5",
      "my_gap(mean) = -men * log(1 - rand())" => "stopped with an error", "my_gap(mean) = \"5\"" => "return a number"]),
    ("function my_next_arrival(", "check_next_arrival(", again("60 * hour"),
     [again("time") => "end of the hour", again("60 * hour"; when = "next >= 60") => "hour is skipped",
      again("60 * (hour + 1)") => "hour is skipped",
      next_with("") => "reach far into the second",
      next_with("\tif next >= 60 * hour\n\t\treturn 60 * hour\n\tend\n") => "call the function again",
      next_with("\tif next >= 60 * hour\n\t\treturn nothing\n\tend\n") => "return a time",
      "function my_next_arrival(time, gaps)\n\thour = min(floor(Int, time / 60) + 1, 3)\n\treturn time + random_gap(gaps[hour])\nend" => "first if"]),
    ("@process my_customer(", "check_customer(", customer(),
     [customer(with = "") => "All three are served", customer(last = "") => "All three are written down",
      customer(ask = "!isnothing(served)") => "the ones who were served", customer(note = "nothing") => "isn't written down",
      customer(with = " patience=5") => "The third gives up too", customer(note = "push!(lost, minutes)") => "at 10",
      customer(note = "push!(lots, current_time())") => "stopped with an error"]),
    ("best_tellers", "check_best(", "best_tellers = 2",
     ["best_tellers = 1" => "about 610", "best_tellers = 3" => "about 500", "best_tellers = 0" => "all 118",
      "best_tellers = 9" => "far more", "best_tellers = 2.5" => "whole number"]),
    ("@process my_absence(", "check_absence(", absence(" priority=1"),
     [absence("") => "behind the customers", absence(" priority=1"; work = "until") => "served at 110",
      absence(" priority=1"; work = "Inf") => "never comes back", absence(" priority=1"; work = "untill") => "stopped with an error"]),
]

table(start) = [parse(Float64, m[1]) for m in eachmatch(r"<td[^>]*>(?:<strong>)?(\d+(?:\.\d+)?)(?:</strong>)?</td>", string(find_cell(start).output.body))]

open_lesson("07-random-arrivals.jl")

@testset "Lesson 7, random arrivals" begin

test_untouched()
test_exercises(LESSON_7; not_yet = ["check_gap(", "check_next_arrival(", "check_customer(", "check_absence("])

@testset "a right answer is never refused by chance" begin
    @test in_notebook(:(all(1:15) do i
        f = check_next_arrival(next_arrival)
        occursin("Correct", repr("text/html", f)) && occursin("Correct", repr("text/html", check_gap(random_gap)))
    end))
end

@testset "the controls" begin
    # What theory says about the last two rows
    for (i, service) in enumerate((2.0, 3.0, 4.0, 4.5))
        set_control!(:service, i)
        @test isempty(red_cells())
        waits = table("show_randomness(service)")
        busy = service / 5
        @test waits[1] == 0
        @test waits[2] ≈ service * busy / (1 - busy) / 2 rtol = 0.2
        @test waits[3] ≈ service * busy / (1 - busy) rtol = 0.25
    end
    for n in 1:4
        set_control!(:n_tellers, n)
        @test isempty(red_cells())
    end
    before = string(find_cell("show_day(").output.body)
    # Two random days have the same numbers about once in 200 times, so press the button up to five times
    @test any(1:5) do press
        set_control!(:another_day, press)
        string(find_cell("show_day(").output.body) != before
    end
    # The part-time tellers are the cheapest unless a customer is worth very little or very much
    for (i, value) in enumerate((2, 5, 10, 20, 50))
        set_control!(:value, i)
        @test isempty(red_cells())
        bold = match(r"<tr>\s*<td[^>]*>([^<]*)</td>(?:\s*<td[^>]*>[^<]*</td>)*\s*<td[^>]*><strong>", string(find_cell("show_costs(").output.body))[1]
        println("a customer worth ", value, ": ", bold)
        value in (5, 10, 20) && @test startswith(bold, "1 all day, 2")
    end
end

@testset "the numbers in the text are right" begin
    @test in_notebook(:(sum(60 ./ day_gaps))) == 118
    @test 480 / 118 ≈ 4.1 atol = 0.05
    @test 1 - exp(-1) ≈ 0.63 atol = 0.005
    staff = in_notebook(:([(d.lost, d.served, d.wait) for d in staff]))
    println("lost, served and mean wait: ", [round.(d; digits = 1) for d in staff])
    @test all(abs.(first.(staff) .- (45.4, 13.4, 2.2, 0.2)) .< (3, 2, 0.8, 0.3))
    @test staff[1][3] < 2                                   # "less than 2 minutes"
    @test 0.34 < staff[1][1] / sum(staff[1][1:2]) < 0.43    # "more than a third"
    @test argmin([160n + 10d[1] for (n, d) in enumerate(staff)]) == 2
    # A teller at lunchtime isn't there at other times, and is counted right
    days = in_notebook(:([(d = run_day(; tellers = 1, lunch_tellers = 2); (d.served, d.desk.wait.stats.n)) for _ in 1:50]))
    @test all(served == n - 4 for (served, n) in days)
    # Nearly all of the customers are lost at lunchtime
    @test in_notebook(:(let all = Float64[]
        for _ in 1:200
            desk, lost = Resource(2, "tellers"), Float64[]
            @simulation begin
                @schedule at 0 open_doors(day_gaps, 3, 5, desk, lost)
                start_simulation()
            end
            append!(all, lost)
        end
        count(t -> 180 <= t <= 310, all) / length(all)
    end)) > 0.93
    village = reshape(table("show_village("), 3, :)
    println("village: ", village)
    @test 0.42 < village[2, 4] / 40 < 0.58                  # "about half" are lost
    @test all(abs.(village[3, :] .- village[1, :]) .< 0.8)
    flat = table("show_flat_day(")
    println("lunch hour and flat: ", flat)
    @test flat[4] < 0.35 * flat[2]
    times, queue = in_notebook(:(mean_queue(2)))
    println("longest mean queue ", maximum(queue), " at ", times[argmax(queue)])
    @test 4.5 <= times[argmax(queue)] <= 5.2
end

end

close_lesson()
