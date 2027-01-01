# Course 2, lesson 6, which rule runs next?

const PLAIN_6 = Dict(:number => "_n", :fizz => "_n:(_n % 3 == 0)", :buzz => "_n:(_n % 5 == 0)", :fizzbuzz => "_n:(_n % 3 == 0 && _n % 5 == 0)")
const EXACT_6 = merge(PLAIN_6, Dict(:number => "_n:(_n % 3 != 0 && _n % 5 != 0)", :fizz => "_n:(_n % 3 == 0 && _n % 5 != 0)", :buzz => "_n:(_n % 5 == 0 && _n % 3 != 0)"))
const DEFINED_6 = [:number, :fizz, :buzz, :fizzbuzz]
const RIGHT_6 = "1 2 fizz 4 buzz fizz 7 8 fizz buzz 11 fizz 13 14 fizzbuzz 16 17 fizz 19 buzz"
const COUNT_6 = join(1:20, " ")

function rules_6(cell; names = reverse(DEFINED_6), patterns = PLAIN_6, priorities = (;), pass = "@replace(_turn, turn(\$(_n + 1)))", last = "rules")
    body = join(("\t@rule ($n, rules$(haskey(priorities, n) ? ", priority = $(priorities[n])" : "")) begin\n\t\t_turn = turn($(patterns[n]))\n\t=>\n" *
                 "\t\t@posit said(_n, $(n === :number ? "_n" : n))\n\t\t$pass\n\tend\n") for n in names)
    return "$cell = let\n\trules = Ruleset()\n$body\t$last\nend;"
end
priorities_6(p; kw...) = rules_6("my_priorities"; priorities = p, kw...)
exact_6(changes = (;); kw...) = rules_6("my_exact"; names = DEFINED_6, patterns = merge(EXACT_6, Dict(pairs(changes))), kw...)
const GOOD_6 = (fizzbuzz = 20, fizz = 10, buzz = 10)

const ANSWERS_6 = [
    ("my_ready", "check_ready(", "my_ready = [:number, :fizz, :buzz, :fizzbuzz]",
     ["my_ready = [:fizzbuzz]" => "has no constraint", "my_ready = [:number, :fizzbuzz]" => "15 % 3", "my_ready = [:number, :fizz]" => "15 % 5", "my_ready = [:number, :fizz, :buzz]" => "asks for both",
      "my_ready = [\"number\"]" => "with a colon", "my_ready = [:number, :whizz]" => "no whizz", "my_ready = [:number, :number]" => "twice", "my_ready = 4" => "Write a list"]),
    ("my_visits", "check_visits(", "my_visits = [:home, :music, :work, :jazz, :rock, :letters, :taxes]",
     ["my_visits = [:home, :work, :taxes, :letters, :music, :rock, :jazz]" => "the order of :depth", "my_visits = [:music]" => "Start with", "my_visits = [:home, :work]" => "left one was ready first",
      "my_visits = [:home, :music, :jazz, :rock]" => "work has been waiting longer", "my_visits = [:home, :music, :work]" => "Go on", "my_visits = [:home, :music, :work, :letters]" => "The first 3 are right",
      "my_visits = []" => "Start with", "my_visits = [:home, :games]" => "no games"]),
    ("my_counts", "check_counts(", "my_counts = (fizz = 4, fizzbuzz = 4)",
     ["my_counts = (fizz = 4, fizzbuzz = 6)" => "the old fizzbuzz", "my_counts = (fizz = 5, fizzbuzz = 5)" => "count the %", "my_counts = (fizz = 3, fizzbuzz = 3)" => "a comparison as well",
      "my_counts = (fizz = 2, fizzbuzz = 2)" => "one, too", "my_counts = (fizz = 4, fizzbuzz = 9)" => "The count for fizzbuzz", "my_counts = (fizz = 4, fizzbuzz = missing)" => "still missing",
      "my_counts = (fizz = 4, fizzbuzz = :four)" => "be numbers", "my_counts = 4" => "Keep the form"]),
]

const RULES_6 = [
    ("my_priorities", "check_priorities(", priorities_6(GOOD_6),
     [priorities_6((number = 3, fizz = 2, buzz = 2, fizzbuzz = 1)) => "which rules have to go before it", priorities_6((fizzbuzz = 10,)) => "number is always ready",
      priorities_6((fizzbuzz = 10, fizz = 10, buzz = 10)) => "At 15, fizz and buzz are ready as well", priorities_6((fizzbuzz = 300, fizz = 200, buzz = 200)) => "Take smaller numbers",
      priorities_6((;); patterns = EXACT_6) => "without priorities", priorities_6(GOOD_6; patterns = EXACT_6) => "Leave the patterns as they were", priorities_6(GOOD_6; names = [:fizz, :number, :buzz]) => "fizzbuzz is gone",
      priorities_6(GOOD_6; last = "nothing") => "should be rules", priorities_6(GOOD_6; pass = "oops(_n)") => "stopped with an error", priorities_6(GOOD_6; pass = "nothing") => "Is the rest of each rule as it was"]),
    ("my_exact", "check_exact(", exact_6(),
     [exact_6((fizz = PLAIN_6[:fizz],)) => "At 15, 2 rules are ready: fizz and fizzbuzz", exact_6((number = "_n",)) => "Only fizz should be",
      exact_6((number = "_n:(_n % 3 != 0 || _n % 5 != 0)",)) => "At 3, 2 rules are ready", exact_6((fizz = "_n:(_n % 3 == 0 && _n % 5 == 0)",)) => "At 3, no rule is ready",
      exact_6((fizzbuzz = "_n:(_n % 3 == 1 && _n % 5 == 0)",)) => "At 10, 2 rules", exact_6(; priorities = GOOD_6) => "This time without", exact_6(; patterns = EXACT_6, pass = "oops(_n)") => "stopped with an error",
      exact_6(; pass = "nothing") => "Is the rest of each rule as it was"]),
]

shown_6(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "\u00a0" => " "), r"\s+" => " ")
run_6(code) = in_notebook(Meta.parse(code))

open_lesson("06-which-rule-next.jl"; course = "rules")

@testset "Course 2, lesson 6, which rule runs next?" begin

test_untouched()
test_exercises(ANSWERS_6)

@testset "$check" for (start, check, solution, wrong) in RULES_6
    cell = find_cell(start)
    untouched = cell.code
    @test first(feedback(check)) == "Your turn"
    for (answer, hint) in wrong
        type!(cell, answer)
        title, text = feedback(check)
        @test title == "Not yet"
        occursin(hint, text) || println("expected ", hint, ": ", text)
        @test occursin(hint, text)
        @test isempty(red_cells())
    end
    type!(cell, "$start = nothing")          # the previews don't turn red
    @test isempty(red_cells())
    type!(cell, solution)
    title, text = feedback(check)
    title == "Correct" || println(text)
    @test title == "Correct"
    @test isempty(red_cells())
    if start == "my_priorities"
        @test count(RIGHT_6, shown_6("show_strategies(my_priorities)")) == 6
        # The lesson shows this solution
        @test any(c -> startswith(c.code, "solution(") && occursin(solution, c.code), notebook.cells)
    else
        @test occursin("turn(15) fizzbuzz fizzbuzz", shown_6("show_agenda(my_exact"))
        text = only(c.code for c in notebook.cells if startswith(c.code, "solution(") && occursin("# fizzbuzz", c.code))
        @test all(p -> occursin("turn($p)", text), values(EXACT_6))
    end
    type!(cell, untouched)
end

said_6(rules, rest = "") = run_6("join(last.(play($rules$rest).said), \" \")")
@testset "the text is right" begin
    @test said_6("game") == RIGHT_6
    @test said_6("game_reversed") == COUNT_6
    @test occursin("turn(15) number , fizz , buzz , fizzbuzz fizzbuzz", shown_6("show_agenda(game,"))
    # Which strategies are right: three with the reversed rules, and the first version fails with two of those
    good(rules) = [s for s in (:depth, :breadth, :order, :complexity, :simplicity) if said_6(rules, "; strategy = :$s") == RIGHT_6]
    @test good("game_reversed") == [:breadth, :order, :complexity]
    @test good("game") == [:depth, :complexity]
    @test [m.match for m in eachmatch(r"right|wrong", shown_6("show_strategies(game_reversed)"))] == ["wrong", "right", "right", "right", "wrong", "wrong"]
    @test [m.match for m in eachmatch(r"right|wrong", shown_6("show_strategies(game)"))] == ["right", "wrong", "wrong", "right", "wrong", "wrong"]
    # What the engine counts, and the tie that breaks the game
    counts(rules) = run_6("Dict(r.name => r.specificity for r in $rules.rules)")
    @test counts("game") == Dict(:number => 3, :fizz => 4, :buzz => 4, :fizzbuzz => 6)
    @test counts("game_short")[:fizzbuzz] == 4
    @test said_6("game_short", "; strategy = :complexity") == replace(RIGHT_6, "fizzbuzz" => "fizz")
    # The folders
    @test run_6("visits(:depth)") == [:home, :work, :taxes, :letters, :music, :rock, :jazz]
    @test run_6("visits(:breadth)") == [:home, :music, :work, :jazz, :rock, :letters, :taxes]
    @test run_6("all(s -> Set(visits(s)) == Set(visits(:depth)), (:order, :complexity, :simplicity, :random))")
    # The mistakes
    @test said_6("game_places") == COUNT_6
    @test [String(strip(m[1])) for m in eachmatch(r"said\(15, (\w+)\)", shown_6("show_all_run("))] == ["fizzbuzz", "buzz", "fizz", "15"]
    @test occursin("After 1000 steps, the rules are at number 1000", shown_6("show_low_stop()"))
end

@testset "a variable that isn't there" begin
    # Retiform says so in the learner's own cell, which is red until it is repaired
    cell = find_cell("my_exact")
    untouched = cell.code
    type!(cell, exact_6((fizz = "_n:(_k % 3 == 0)",)))
    @test cell.errored && occursin("uses _k, which is not bound", string(cell.output.body))
    type!(cell, untouched)
    @test isempty(red_cells())
end

@testset "the code that the text shows works" begin
    # The lines that choose a strategy, as a learner would copy them
    code = only(c.code for c in notebook.cells if occursin("set_inference_strategy!(:depth)", c.code))
    block = match(r"```julia\n(@inference begin.*?\nend)\n```"s, code)[1]
    for strategy in (:depth, :breadth)
        facts = "folders = facts_only((:inside, :music, :home), (:inside, :work, :home), (:inside, :jazz, :music), (:inside, :rock, :music), (:inside, :letters, :work), (:inside, :taxes, :work), (:visited, :home))"
        rule = match(r"```julia\n(@rule \(visit, rules\).*?\nend)\n```"s, join((c.code for c in notebook.cells), "\n"))[1]
        run = replace(block, ":depth" => ":$strategy", "start_inference()" => "start_inference(); [f.arguments[1] for f in sort([(a.seq, a.fact) for a in values(Retiform.active_inference().working_memory)]; by = first) .|> last if f.predicate === :visited]")
        @test run_6("let\n$facts\nvisit = let\nrules = Ruleset()\n$rule\nrules\nend\n$run\nend") == run_6("visits(:$strategy)")
    end
end

@testset "if you want more" begin
    # The towers of lesson 5 with every strategy: the rules are exact enough
    lesson_5 = read(joinpath(@__DIR__, "..", "..", "rules", "05-towers-of-hanoi.jl"), String)
    cells = [match(Regex("(?m)^$name = (let.*?^end);", "s"), replace(lesson_5, "\r\n" => "\n"))[1] for name in ("set_goal", "move_ring", "smaller_goal")]
    towers = "facts_only(((:peg, p) for p in (:left, :middle, :right))..., ((:ring, k, :left) for k in 1:4)...)"
    for s in (:depth, :breadth, :order, :complexity, :simplicity, :random)
        @test run_6("let result = run_rules($towers, $(join(cells, ", ")); strategy = :$s, limit = 300)\nresult.finished && length(result.steps) == 47 && all(f -> f.predicate != :ring || f.arguments[2] === :right, result.facts)\nend")
    end
end

end

close_lesson()
