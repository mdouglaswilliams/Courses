# Course 2, lesson 5, the Towers of Hanoi

rule_5(name, patterns, actions) = "\t@rule ($name, rules) begin\n" * join("\t\t$p\n" for p in patterns) * "\t=>\n" * join("\t\t$a\n" for a in actions) * "\tend"
cell_5(name, body; last = "rules") = "$name = let\n\trules = Ruleset()\n$body\n\t$last\nend;"

const GOAL = "_goal = move(_size, _from, _to)"
const RING = "_ring = ring(_size, _from)"
const FREE_FROM = "no(ring(_smaller < _size, _from))"
const FREE_TO = "no(ring(_smaller < _size, _to))"
const PUT = "@replace(_ring, ring(_size, _to))"
move_5(patterns, actions; kw...) = cell_5("my_move_ring", rule_5("move_ring", patterns, actions); kw...)

const SET_5 = ["target(_target)", "no(move(__))", "ring(_size, _from != _target)", "no(ring(_bigger > _size, _peg != _target))"]
target_5(patterns, action = "@posit move(_size, _from, _target)") = cell_5("my_set_goal", rule_5("set_goal", patterns, [action]))

const ANSWERS_5 = [
    ("my_moves", "check_moves(", "my_moves = [(1, :right), (2, :middle), (1, :middle), (3, :right),\n            (1, :left), (2, :right), (1, :right)]",
     ["my_moves = [(1, :right), (2, :right)]" => "ring 2 would lie on ring 1", "my_moves = [(2, :right)]" => "ring 1 lies on top of ring 2", "my_moves = [(1, :left)]" => "already",
      "my_moves = [(1, :right), (2, :middle)]" => "ring 3 is still on the left", "my_moves = [(1, :middle), (1, :right), (2, :middle), (1, :middle), (3, :right), (1, :left), (2, :right), (1, :right)]" => "in 8 moves. But 7 are enough",
      "my_moves = [(1, \"right\")]" => "with a colon", "my_moves = [1, 2]" => "a ring and a peg", "my_moves = [(4, :right)]" => "no ring 4", "my_moves = 7" => "Write a list"]),
    ("my_goals", "check_goals(", "my_goals = [(3, :right), (2, :middle), (1, :right)]",
     ["my_goals = [(3, :right), (1, :middle)]" => "the largest ring", "my_goals = [(3, :right), (2, :right)]" => "Which peg do the two not need", "my_goals = [(3, :right), (2, :middle)]" => "Can ring 2 go",
      "my_goals = [(3, :right), (2, :middle), (1, :middle)]" => "neither of them", "my_goals = [(1, :right)]" => "Start with the big goal",
      "my_goals = [(3, :right), (2, :middle), (1, :right), (2, :middle)]" => "stop there", "my_goals = :none" => "Write a list"]),
    ("function my_count(", "check_count(", "function my_count(n)\n\treturn 2^n - 1\nend",
     ["function my_count(n)\n\treturn 2^n\nend" => "one too many", "function my_count(n)\n\treturn 2n - 1\nend" => "For 3 rings", "function my_count(n)\n\treturn 2my_count(n - 1) + 1\nend" => "calls itself for ever",
      "function my_count(n)\n\treturn [1, 3, 7, 15, 30][min(n, 5)]\nend" => "right up to 4 rings", "function my_count(n)\n\treturn \"many\"\nend" => "return a number", "function my_count(n)\n\treturn oops(n)\nend" => "stopped with an error"]),
]

const RULES_5 = [
    ("my_move_ring", "check_move_ring(", "Your turn", rule_5("move_ring", [GOAL, RING, FREE_FROM, FREE_TO], ["retract(_goal)", PUT]),
     [move_5([GOAL, RING, FREE_TO], ["retract(_goal)", PUT]) => "lies on top of it", move_5([GOAL, RING, FREE_FROM], ["retract(_goal)", PUT]) => "the smaller ring 1 is there already",
      move_5([GOAL, RING, FREE_FROM, FREE_TO], [PUT]) => "the goal is still there", move_5([GOAL, RING, FREE_FROM, FREE_TO], ["retract(_goal)"]) => "doesn't move it",
      move_5([GOAL, RING, FREE_FROM, FREE_TO], ["retract(_goal)", "@posit ring(_size, _to)"]) => "two places at once", move_5([GOAL, RING, "no(ring(_, _to))"], ["retract(_goal)", PUT]) => "may lie on a larger one",
      move_5([GOAL, RING, "no(ring(_other != _size, _from))", FREE_TO], ["retract(_goal)", PUT]) => "Ring 3 is below ring 2",
      move_5([GOAL], ["retract(_goal)"]) => "doesn't move it", move_5([GOAL, RING], ["oops(_goal)"]) => "stopped with an error", move_5([GOAL], ["retract(_goal)"]; last = "nothing") => "should be rules"]),
    ("my_set_goal", "check_target(", "Not yet", rule_5("set_goal", SET_5, ["@posit move(_size, _from, _target)"]),
     [target_5(SET_5, "@posit move(_size, _from, right)") => "still wants to go to the right", target_5(SET_5[1:3]) => "keep the line about larger rings", target_5(SET_5[[1, 3, 4]]) => "although there is one already",
      target_5([SET_5[1:3]; "no(ring(_bigger > _size, _))"]) => "sets no goal", target_5([SET_5[1:3]; "no(ring(_bigger < _size, _peg != _target))"]) => "The goal should be move(3, left, right)",
      target_5(["_t = target(_target)"; SET_5[2:end]], "(retract(_t); @posit move(_size, _from, _target))") => "is gone", cell_5("my_set_goal", "") => ""]),
]

shown_5(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#40;" => "(", "&#41;" => ")", "&#61;" => "=", "&gt;" => ">", "&lt;" => "<", "\u00a0" => " "), r"\s+" => " ")

const THREE = "set_goal, move_ring, smaller_goal"

open_lesson("05-towers-of-hanoi.jl"; course = "rules")

@testset "Course 2, lesson 5, the Towers of Hanoi" begin

test_untouched()
test_exercises(ANSWERS_5)

@testset "$check" for (start, check, before, solution, wrong) in RULES_5
    cell = find_cell(start)
    untouched = cell.code
    @test first(feedback(check)) == before
    for (answer, hint) in wrong
        type!(cell, answer)
        title, text = feedback(check)
        @test title == (isempty(hint) ? "Your turn" : "Not yet")
        occursin(hint, text) || println("expected ", hint, ": ", text)
        @test occursin(hint, text)
        @test isempty(red_cells())
    end
    type!(cell, cell_5(start, solution))
    @test first(feedback(check)) == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(solution, c.code), notebook.cells)
    if start == "my_move_ring"
        @test occursin("Solved, in 7 moves: ring 1 to right, ring 2 to middle, ring 1 to middle, ring 3 to right, ring 1 to left, ring 2 to right, ring 1 to right.", shown_5("show_own_tower("))
    else
        @test count("<svg", string(find_cell("show_own_target(").output.body)) == 8
    end
    type!(cell, untouched)
end

@testset "a function that calls itself is right, too" begin
    cell = find_cell("function my_count(")
    untouched = cell.code
    type!(cell, "function my_count(n)\n\treturn n == 1 ? 1 : 2my_count(n - 1) + 1\nend")
    @test first(feedback("check_count(")) == "Correct"
    type!(cell, untouched)
end

run_5(code) = in_notebook(Meta.parse(code))
@testset "the text is right" begin
    # Without a plan, ring 1 goes to and fro
    @test run_5("unique(first.(moves_of(run_rules(tower(3), any_move; limit = 50).steps)))") == [1]
    @test run_5("length(run_rules(tower(3), any_move; limit = 50).steps)") == 50
    # The steps with two rings: the big goal is forgotten in step 2, and set again in step 4
    @test run_5("[String(s.rule) for s in run_rules(tower(2), $THREE).steps]") == ["set_goal", "smaller_goal", "move_ring", "set_goal", "move_ring", "set_goal", "move_ring"]
    @test run_5("[only(run_rules(tower(2), $THREE).steps[k].so) for k in (1, 4)]") == fill("move(2, left, right)", 2)
    @test run_5("run_rules(tower(2), $THREE).steps[2].gone") == ["move(2, left, right)"]
    # The rules find the shortest way, which is the one of exercise 1, and the goals of exercise 2
    @test run_5("moves_of(run_rules(tower(3), $THREE).steps)") == [(1, :right), (2, :middle), (1, :middle), (3, :right), (1, :left), (2, :right), (1, :right)]
    @test run_5("[only(s.so) for s in run_rules(tower(3), $THREE).steps[1:3]]") == ["move(3, left, right)", "move(2, left, middle)", "move(1, left, right)"]
    @test run_5("[length(moves_of(run_rules(tower(n), $THREE).steps)) for n in 1:6]") == [2^n - 1 for n in 1:6]
    @test occursin("Moves 1 3 7 15", shown_5("show_counts()"))
    @test round(Int, (big(2)^64 - 1) / (365.25 * 24 * 3600) / 1e9) == 585          # billion years
    # The mistakes
    @test occursin("The engine stops after 1 move. These facts are left: move(1, left, right) , ring(1, right) , ring(2, left) and ring(3, left)", shown_5("show_end(forgets_to_remove)"))
    @test occursin("still busy", shown_5("show_end(takes_any)"))
    no_colon = "let\nrules = Ruleset()\n" * rule_5("r", ["ring(_size, _from != right)"], ["nothing"]) * "\ntry\nrun_rules(tower(1), rules)\n\"\"\ncatch e\nsprint(showerror, e)\nend\nend"
    @test occursin("ConstraintError", run_5(no_colon)) && occursin("`right` not defined", run_5(no_colon))
    # succeed() gives true, and without it the engine gives nothing
    stop(extra) = run_5("let\nrules = Ruleset()\n$extra\nio = IOBuffer()\n@inference begin\nactivate(tower(3))\nactivate(set_goal)\nactivate(move_ring)\nactivate(smaller_goal)\nactivate(rules)\nredirect_stdout(() -> start_inference(), devnull)\nend\nend")
    @test stop("@rule (solved, rules, priority = 100) begin\nall(ring(_, right))\n=>\nprintln(\"Solved\")\nsucceed()\nend") === true
    @test stop("") === nothing
end

@testset "the playback" begin
    html = string(find_cell("playback(").output.body)
    println("size of the playback: ", sizeof(html))
    @test [m.captures for m in eachmatch(r"<tr><td>(\d) rings</td><td>(\d+)</td><td>(\d+)</td></tr>", html)] == [["3", "7", "19"], ["4", "15", "47"]]
    # The page gets what the engine did
    plans = [collect(eachmatch(r"\{rule:\"(\w+)\",about:(null|\[[^\]]*\]),sets:(null|\[[^\]]*\]),moved:(true|false)\}", part)) for part in split(html, "{name:")[2:3]]
    for (n, plan) in zip((3, 4), plans)
        @test [String(m[1]) for m in plan] == run_5("[String(s.rule) for s in run_rules(tower($n), $THREE).steps]")
        moved = [(parse(Int, match(r"\d", m[2]).match), Symbol(match(r",\"(\w+)\"\]", m[2])[1])) for m in plan if m[4] == "true"]
        @test moved == run_5("moves_of(run_rules(tower($n), $THREE).steps)")
    end
end

@testset "if you want more" begin
    # From any place, the three rings get to the right
    @test run_5("""all(Iterators.product(fill((:left, :middle, :right), 3)...)) do pegs
        facts = facts_only(((:peg, p) for p in (:left, :middle, :right))..., ((:ring, k, p) for (k, p) in enumerate(pegs))...)
        result = run_rules(facts, $THREE; limit = 200)
        result.finished && all(f -> f.predicate != :ring || f.arguments[2] == :right, result.facts)
    end""")
end

end

close_lesson()
