# Lesson 11, quantities that change all the time

coffee(rate) = "@process my_coffee(start, limit, ready) begin\n\ttemp = Variable(start; continuous = true)\n\t@work_continuously until temp[] <= limit begin\n\t\ttemp.dt = $rate\n\tend\n\tready[1] = current_time()\nend"
formula(body) = "function my_formula(start, limit)\n\treturn $body\nend"
milk(body) = "@event my_milk(temp) begin\n\t$body\nend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_11 = [
    ("my_minutes", "check_minutes(", "my_minutes = 14",
     ["my_minutes = 10.5" => "more slowly", "my_minutes = 7" => "Count from the beginning", "my_minutes = 20" => "What is it at 37.5", "my_minutes = \"long\"" => "to be a number"]),
    ("@process my_coffee(", "check_coffee(", coffee("-0.1 * (temp[] - 20)"),
     [coffee("0.1 * (temp[] - 20)") => "Does it cool at all", coffee("-0.1 * temp[]") => "as if the room had 0", coffee("-7") => "always cools by 7",
      coffee("-0.2 * (temp[] - 20)") => "yours takes 6.26", coffee("-0.1 * (tmp[] - 20)") => "stopped with an error"]),
    ("function my_formula(", "check_formula(", formula("log((start - 20) / (limit - 20)) / 0.1"),
     [formula("log((limit - 20) / (start - 20)) / 0.1") => "upside down", formula("log((start - 20) / (limit - 20))") => "Divide by 0.1", formula("log((start - 20) / (limit - 20)) * 0.1") => "You multiply",
      formula("log(start / limit) / 0.1") => "difference to the room", formula("log(start - 20 / (limit - 20)) / 0.1") => "needs parentheses",
      formula("log((start - 20) / limit - 20) / 0.1") => "stopped with an error", formula("log((start - 20) / (limit - 20)) + 0.1") => "Look at the parentheses", formula("\"soon\"") => "return a number"]),
    ("@event my_milk(", "check_milk(", milk("temp[] = 0.8 * temp[] + 0.2 * 5"),
     [milk("temp[] = (temp[] + 5) / 2") => "as much milk", milk("temp[] = 0.8 * temp[]") => "and not 0", milk("temp[] = 0.2 * temp[] + 0.8 * 5") => "wrong way round",
      milk("temp[] = 0.8 * temp[] + 5") => "only for its part", milk("temp[] += 5") => "add up", milk("temp[] -= 15") => "Multiply each", milk("0.8 * temp[] + 0.2 * 5") => "doesn't change anything",
      milk("temp[] = 0.8 * tmp[]") => "stopped with an error"]),
]

shown(start) = replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#37;" => "%", "&#43;" => "+", "−" => "-")
numbers(text) = [parse(Float64, m.match) for m in eachmatch(r"-?\d+(\.\d+)?", text)]

open_lesson("11-coffee-and-furnace.jl")

@testset "Lesson 11, quantities that change all the time" begin

test_untouched()
test_exercises(LESSON_11; not_yet = ["check_coffee(", "check_milk("])

# The ingot is too long to write out here for each answer, so change its comment
@testset "check_ingot(" begin
    cell = find_cell("@process my_ingot(")
    untouched = cell.code
    @test occursin("leave at once", feedback("check_ingot(")[2])
    heat(rate = "batch.speed[i] * (1500 - temp[])"; until = "temp[] >= batch.hot[i]") = "@work_continuously until $until begin\n\t\t\ttemp.dt = $rate\n\t\tend"
    for (text, hint) in [heat("batch.speed[i] * (temp[] - 1500)") => "never hot enough", heat("0.12 * (1500 - temp[])") => "Use batch.speed[i]",
                         heat(; until = "temp[] <= batch.hot[i]") => "hot enough", heat(; until = "temp[] >= 900") => "Use batch.speed[i]",
                         heat("batch.sped[i] * (1500 - temp[])") => "stopped with an error"]
        type!(cell, replace(untouched, "# Your turn" => text))
        title, said = feedback("check_ingot(")
        @test title == "Not yet"
        occursin(hint, said) || println("expected ", hint, ": ", said)
        @test occursin(hint, said)
        @test isempty(red_cells())
    end
    # Heating before there is a pit
    type!(cell, replace(untouched, "\t@with_resource" => "\t" * heat() * "\n\t@with_resource"))
    @test first(feedback("check_ingot(")) == "Not yet"
    type!(cell, replace(untouched, "# Your turn" => heat()))
    @test first(feedback("check_ingot(")) == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(heat(), c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "the milk" begin
    at_ten, ready = Float64[], Float64[]
    for minute in 0:10
        set_control!(:milk_minute, minute + 1)
        @test isempty(red_cells())
        found = numbers(last(split(shown("show_milk("), "At minute 10,")))
        push!(at_ten, found[1]); push!(ready, found[3])
    end
    println("at ten: ", at_ten, ", ready: ", ready)
    @test issorted(at_ten; rev = true)
    @test at_ten[1] - at_ten[end] ≈ 2 atol = 0.15
    @test argmin(ready) == 10                                    # minute 9
    @test 60 * (ready[1] - minimum(ready)) ≈ 45 atol = 2
end

@testset "the furnace" begin
    text = shown("show_simple_furnace(")
    println(text)
    seven, eight = in_notebook(:(average(simple.wait))), in_notebook(:(average(results(batch -> simple_furnace(batch, 8)).wait)))
    @test eight < 0.5seven
    difference() = numbers(last(split(shown("show_real_furnace("), "today :")))
    stay(name) = in_notebook(:(average($name.stay)))
    @test stay(:today) - stay(:simple) > 5
    found = Dict()
    for (pits, limit) in [(7, 1), (8, 1), (10, 1), (7, 3), (12, 5)]
        set_control!(:pits_built, pits - 6)
        set_control!(:burner_limit, limit)
        @test isempty(red_cells())
        found[pits, limit] = numbers(last(split(shown("show_real_furnace("), "today")))
        println(pits, " pits, burner ", 1900 + 100limit, ": ", found[pits, limit])
    end
    @test found[7, 1] == [0, 0, 0]
    @test found[8, 1][3] < 0
    @test found[7, 3][1] < -5
    @test found[7, 3][1] ≈ found[10, 1][1] atol = 0.4
    # Another pit makes the ingots heat more slowly
    @test in_notebook(:(average(results(batch -> real_furnace(batch, 8, 2000)).heat) > average(today.heat)))
    @test in_notebook(:(all(isfinite, today.stay) && all(isfinite, simple.stay)))
end

@testset "the playback" begin
    for run in (43, 1), (pits, limit) in ((7, 2000), (8, 2000), (7, 2200))
        same, sorted, near, chilled = in_notebook(quote
            let b = batch($run), r = record(b, $pits, $limit), log = real_furnace(b, $pits, $limit)
                # Looking at the furnace doesn't change what happens in it, except for the engine's rounding
                (maximum(abs.(r.starts .- b.arrivals .- log.waits)) < 1e-3 && maximum(abs.(r.done .- r.starts .- log.heats)) < 1e-3,
                 all(issorted, r.seen) && all(all(b.cold[i] - 1e-6 .<= r.seen[i] .<= b.hot[i] + 1e-6) for i in 1:100),
                 all(0 <= r.first[i] * r.step - r.starts[i] <= r.step + 1e-9 for i in 1:100 if !isempty(r.seen[i])),
                 minimum(r.furnace) < 1400)
            end
        end)
        @test same
        @test sorted
        @test near
        limit == 2000 && @test chilled
    end
    # The formula for the simple model ends where the engine does
    @test in_notebook(quote
        let b = batch(43), r = record_simple(b, 7)
            all(abs(1500 - (1500 - b.cold[i]) * exp(-b.speed[i] * (r.done[i] - r.starts[i])) - b.hot[i]) < 0.1 for i in 1:100)
        end
    end)
    html = string(find_cell("playback(").output.body)
    println("size of the playback: ", sizeof(html))
    @test sizeof(html) < 100_000
    rows = [parse.(Float64, m.captures) for m in eachmatch(r"</td><td>([\d.]+)</td><td>([\d.]+)</td><td>([\d.]+)</td><td>(\d+)°</td></tr>", html)]
    println("wait, heat, stay, coldest: ", rows)
    means = in_notebook(:([(x = results(f); average.((x.wait, x.heat, x.stay))) for f in
        (b -> real_furnace(b, 7, 2000), b -> simple_furnace(b, 7), b -> real_furnace(b, 8, 2000), b -> real_furnace(b, 7, 2200))]))
    # "its means are close to those of all 100 runs"
    @test all(all(abs.(row[1:3] .- collect(mean)) .< 0.3) for (row, mean) in zip(rows, means)) && length(rows) == 4
end

@testset "the numbers in the text are right" begin
    println(shown("compare_steps("))
    @test occursin("less than 0.00001", shown("compare_steps("))
    @test occursin("12,528", shown("compare_steps("))
    asked = parse(Int, last(split(strip(shown("compare_steps(")))))
    @test asked < 500
    text = shown("show_equal(")
    println(text)
    @test occursin("ready after 12.53", text) && occursin("not ready after 100", text)
    # From 90 to 55 degrees, and to 37.5
    @test 10log(2) ≈ 7 atol = 0.1
end

end

close_lesson()
