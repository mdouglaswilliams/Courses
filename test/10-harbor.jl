# Lesson 10, processes that talk to each other

change(body) = "function my_change(ship, old, new)\n$body\nend"
const INTERRUPT = "\tnotice = interrupt(ship)\n"
const RESUME = "\n\tresume(ship, notice)"
largest(body) = "function my_largest_difference(a, b)\n\treturn $body\nend"
shared(body) = "function my_shares(cranes, ships)\n\treturn $body\nend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_10 = [
    ("my_finish", "check_finish(", "my_finish = [18, 22]",
     ["my_finish = [12, missing]" => "loses a crane", "my_finish = [24, missing]" => "Before that, it had two", "my_finish = [15, 22]" => "Look at ship A again",
      "my_finish = [18, 26]" => "gets the second one", "my_finish = [18, 16]" => "only one crane at first", "my_finish = [18, 4]" => "At which hour",
      "my_finish = [18, 30]" => "Look at ship B again", "my_finish = [\"noon\", 22]" => "need to be numbers", "my_finish = 18" => "two numbers"]),
    ("function my_change(", "check_change(", change(INTERRUPT * "\tnotice.time = notice.time * old / new" * RESUME),
     [change(INTERRUPT * "\tnotice.time = notice.time * new / old" * RESUME) => "wrong way round", change("\tinterrupt(ship)") => "stands still",
      change(INTERRUPT * RESUME) => "as if nobody", change(INTERRUPT * "\tnotice.time = notice.time * old" * RESUME) => "The work left is",
      change(INTERRUPT * "\tnotice.time = notice.time * old / new\n\tresume(notice)") => "stopped with an error"]),
    ("function my_largest_difference(", "check_largest(", largest("maximum(abs.(a .- b))"),
     [largest("maximum(a .- b)") => "Drop the sign", largest("maximum(b .- a)") => "Drop the sign", largest("sum(abs.(a .- b))") => "add up",
      largest("abs.(a .- b)") => "one number", largest("minimum(abs.(a .- b))") => "First take the differences", largest("maximum(abs(a .- b))") => "stopped with an error"]),
    ("function my_shares(", "check_shares(", "function my_shares(cranes, ships)\n\textra = rem(cranes, ships)\n\treturn [div(cranes, ships) + (k <= extra ? 1 : 0) for k in 1:ships]\nend",
     [shared("[div(cranes, ships) for k in 1:ships]") => "left over", shared("[cranes / ships for k in 1:ships]") => "cut into pieces",
      shared("[div(cranes, ships) + (k > ships - rem(cranes, ships) ? 1 : 0) for k in 1:ships]") => "to the first ships",
      shared("[cranes]") => "one number for each ship", shared("[k == 1 ? cranes : 0 for k in 1:ships]") => "as equally as you can",
      shared("div(cranes, ships)") => "a list of numbers", shared("[div(crane, ships) for k in 1:ships]") => "stopped with an error"]),
]

shown(start) = replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#37;" => "%", "&#43;" => "+", "−" => "-")
numbers(text) = [parse(Float64, m.match) for m in eachmatch(r"-?\d+(\.\d+)?", text)]
"What the box and the interval under the sliders say: the difference, and its interval."
difference(start) = numbers(last(split(shown(start), r"today:|- two:")))

open_lesson("10-harbor.jl")

@testset "Lesson 10, processes that talk to each other" begin

test_untouched()
test_exercises(LESSON_10; not_yet = ["check_change(", "check_shares("])

# The harbor master is too long to write out here for each answer, so change its comment
@testset "check_master(" begin
    cell = find_cell("@process my_master(")
    untouched = cell.code
    @test feedback("check_master(")[1] == "Not yet" && occursin("it should get two", feedback("check_master(")[2])
    comment = "# Your turn"
    answer(queued, alone) = "if !isempty(queue)\n\t\t\t\t\t$queued\n\t\t\t\telseif !isempty(dock)\n\t\t\t\t\t$alone\n\t\t\t\tend"
    next = "next = popfirst!(queue)\n\t\t\t\t\tpush!(dock, next)\n\t\t\t\t\tpush!(changes, (next, 1))"
    alone = "push!(changes, (dock[1], 2))"
    for (text, hint) in [answer("", alone) => "never let in", answer(next, "push!(changes, (dock[1], 1))") => "goes on with one crane",
                         answer(replace(next, "1))" => "2))"), alone) => "give it one crane", answer(replace(next, "push!(dock, next)" => ""), alone) => "at the dock",
                         answer(next, "push!(change, (dock[1], 2))") => "stopped with an error"]
        type!(cell, replace(untouched, comment => text))
        title, said = feedback("check_master(")
        @test title == "Not yet"
        occursin(hint, said) || println("expected ", hint, ": ", said)
        @test occursin(hint, said)
        @test isempty(red_cells())
    end
    # Sending from inside the block that accepts arrive()
    type!(cell, replace(untouched, "push!(changes, (ship, 2))" => "@send ship cranes(2)"))
    @test occursin("waits for ever", feedback("check_master(")[2])
    type!(cell, replace(untouched, comment => answer(next, alone)))
    @test first(feedback("check_master(")) == "Correct"
    @test isempty(red_cells())
    shown_solution = only(c.code for c in notebook.cells if startswith(c.code, "solution(md\"\"\"\nReplace the comment"))
    @test occursin(answer(next, alone), shown_solution)
    type!(cell, untouched)
end

@testset "the sliders, and what the text says about them" begin
    found = Dict()
    for berths in 1:4, cranes in 2:4
        set_control!(:berths, berths)
        set_control!(:cranes_owned, cranes - 1)
        @test isempty(red_cells())
        found[berths, cranes] = difference("show_harbor(")
        println(berths, " berths, ", cranes, " cranes: ", found[berths, cranes])
    end
    @test found[2, 2] == [0, 0, 0]
    @test found[3, 2] == [0, 0, 0]
    @test in_notebook(:(stays(3, 2) == today))
    @test found[1, 2][1] ≈ -6 atol = 0.5
    @test found[1, 2][3] < 0
    @test found[2, 3][1] < -0.5 * in_notebook(:(average(today)))
    wild = difference("show_wild(")
    println("a few huge ships: ", shown("show_wild("))
    @test wild[2] > 0
end

@testset "the numbers in the text are right" begin
    @test in_notebook(:(run_interrupts(two_ships))) == [18, 22]
    @test in_notebook(:(run_messages(two_ships, master))) == [18, 22]
    @test in_notebook(:(run_messages((; arrivals = [0, 0], work = [24, 24]), () -> general_master(2, 2)))) == [24, 24]
    @test in_notebook(:(run_messages((; arrivals = [0, 0], work = [24, 24]), () -> general_master(1, 2)))) == [12, 24]
    @test find_cell("by_interrupts == by_messages").output.body == "false"
    @test occursin("less than a billionth", shown("show_agreement("))
    @test in_notebook(:(all(isfinite, by_messages)))
    # As much work in both kinds of traffic: 42 crane-hours for a ship
    even, wild = in_notebook(:((average([average(t(run).work) for run in 1:300]) for t in (traffic, wild_traffic)) |> collect))
    println("mean work ", even, " and ", wild)
    @test even ≈ 42 atol = 0.5
    @test wild ≈ 42 atol = 1.5
end

end

close_lesson()
