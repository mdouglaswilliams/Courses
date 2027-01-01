# Course 2, lesson 3, inside a small engine

matching_3(body; copied = "\tbindings = copy(bindings)            # don't change what others still use\n") =
    "function my_match(pattern, fact, bindings)\n\tlength(pattern) == length(fact) || return nothing\n$copied\tfor (p, f) in zip(pattern, fact)\n$body\tend\n\treturn bindings\nend"
const CASES_3 = "\t\tif !is_variable(p)\n\t\t\tp == f || return nothing\n\t\telseif haskey(bindings, p)\n\t\t\tbindings[p] == f || return nothing\n\t\telse\n\t\t\tbindings[p] = f\n\t\tend\n"
fill_3(line) = "function my_fill(adds, bindings)\n\treturn $line\nend"

const EXERCISES_3 = [
    ("my_bindings", "check_bindings(", "my_bindings = Dict(:_parent => :clara, :_person => :emma)",
     ["my_bindings = Dict(:_parent => :clara, :_person => :ann)" => "Clara is the child", "my_bindings = Dict(:_parent => :ann, :_person => :clara)" => "can't get another one",
      "my_bindings = Dict(:_person => :emma)" => "Keep what was known", "my_bindings = Dict(:_parent => :clara, :_person => :ben)" => "Is there a fact parent(ben, clara)",
      "my_bindings = Dict(:_parent => :clara, :person => :emma)" => "There is no :person", "my_bindings = Dict(\"_person\" => \"emma\")" => "without quotes", "my_bindings = :emma" => "Write a Dict"]),
    ("function my_match(", "check_match(", matching_3(CASES_3),
     [matching_3("\t\tif !is_variable(p)\n\t\t\tp == f || return nothing\n\t\telse\n\t\t\tbindings[p] = f\n\t\tend\n") => "it can't become Clara now",
      matching_3("\t\tif is_variable(p)\n\t\t\tbindings[p] = f\n\t\tend\n") => "emma is a constant",
      matching_3("\t\tp == f || return nothing\n") => "Both variables are new",
      matching_3("\t\tif !is_variable(p)\n\t\t\tp == f || return nothing\n\t\telseif haskey(bindings, p)\n\t\t\treturn nothing\n\t\telse\n\t\t\tbindings[p] = f\n\t\tend\n") => "That fits",
      matching_3(CASES_3; copied = "") => "changes the bindings that it was given",
      matching_3(replace(CASES_3, "p == f || return nothing\n\t\telseif" => "p == f || return false\n\t\telseif")) => "the bindings, or nothing",
      matching_3("\t\tbindings[p] == f || return nothing\n") => "stopped with an error", "my_match = 3" => "a function"]),
    ("function my_fill(", "check_fill(", fill_3("Tuple(get(bindings, x, x) for x in adds)"),
     [fill_3("[get(bindings, x, x) for x in adds]") => "this is a list", fill_3("(get(bindings, x, x) for x in adds)") => "a recipe", fill_3("Tuple(bindings[x] for x in adds)") => "That is a constant",
      fill_3("Tuple(get(bindings, x, nothing) for x in adds)") => "should make ancestor(emma, clara)", fill_3("Tuple(values(bindings))") => "should make", fill_3("oops(adds)") => "stopped with an error"]),
    ("my_tries", "check_tries(", "my_tries = 27",
     ["my_tries = 9" => "only the first pattern", "my_tries = 18" => "once for each of the bindings", "my_tries = 11" => "look at all facts", "my_tries = 90" => "Not all 9 facts", "my_tries = 72" => "came first",
      "my_tries = 5" => "two parts", "my_tries = :many" => "a number"]),
]

const REMEMBER_3 = "\t\tready = [m for m in find_matches(rules, known) if !(m in steps)]"

shown_3(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#40;" => "(", "&#41;" => ")", "&#61;" => "=", "&gt;" => ">", "&lt;" => "<", "\u00a0" => " "), r"\s+" => " ")

open_lesson("03-small-engine.jl"; course = "rules")

@testset "Course 2, lesson 3, inside a small engine" begin

test_untouched()
test_exercises(EXERCISES_3)

@testset "check_run(" begin
    cell = find_cell("function my_run(")
    untouched = cell.code
    change(pairs...) = replace(untouched, pairs...)
    old = only(filter(contains("ready = find_matches"), split(untouched, "\n")))
    @test first(feedback("check_run(")) == "Not yet"
    @test occursin("the same match 50 times", last(feedback("check_run(")))
    remembered = change(old => REMEMBER_3)
    for (code, hint) in (change("while length(steps) < 50 " => "while true ") => "It doesn't stop",
                         replace(remembered, "!(m in steps)" => "m in steps") => "It stops too early",
                         replace(remembered, "!(m in steps)" => "isempty(steps) || m != last(steps)") => "still run more than once",
                         change("first(ready)" => "last(ready)") => "still run more than once",
                         replace(remembered, "\t\tpush!(steps, step)\n" => "") => "It doesn't stop",
                         change("return (; known, steps)" => "return known") => "Keep the last line",
                         change("isempty(ready)" => "oops(ready)") => "stopped with an error")
        @test code != untouched
        type!(cell, code)
        title, text = feedback("check_run(")
        @test title == "Not yet"
        occursin(hint, text) || println("expected ", hint, ": ", text)
        @test occursin(hint, text)
        @test isempty(red_cells())
    end
    # Other ways to remember: the last match first, leaving out what adds nothing, or no brake
    for code in (remembered, replace(remembered, "first(ready)" => "last(ready)"), replace(remembered, "while length(steps) < 50 " => "while true "),
                 change(old => "\t\tready = filter(m -> !(fill_in(m.rule.adds, m.bindings) in known), find_matches(rules, known))"))
        type!(cell, code)
        @test first(feedback("check_run(")) == "Correct"
        @test occursin("14 of the 14", shown_3("show_run(my_run)"))
    end
    @test any(c -> startswith(c.code, "solution(") && occursin(REMEMBER_3, c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "the learner's own engine" begin
    @test occursin("still needs you", shown_3("show_own_engine("))
    cells = find_cell.(["function my_match(", "function my_fill(", "function my_run("])
    untouched = [c.code for c in cells]
    old = only(filter(contains("ready = find_matches"), split(untouched[3], "\n")))
    answers = [matching_3(CASES_3), fill_3("Tuple(get(bindings, x, x) for x in adds)"), replace(untouched[3], old => REMEMBER_3)]
    for (k, (cell, answer)) in enumerate(zip(cells, answers))
        type!(cell, answer)
        @test occursin(k < 3 ? "still needs you" : "14 of the 14 facts about ancestors. You have written an engine", shown_3("show_own_engine("))
        @test isempty(red_cells())
    end
    foreach(type!, cells, untouched)
end

@testset "the text is right" begin
    stages = shown_3("show_stages(")
    println(stages)
    @test occursin("ancestor(_parent, _ancestor) ben gus ann fay parent(_person, _parent) ben gus david ann fay clara", stages)
    @test occursin("50 steps, and 1 of the 14", shown_3("show_run(my_run)"))
    # The tries of exercise 5
    tries(patterns) = in_notebook(:(let n = 0
        match_all($patterns, NINE_FACTS, (args...) -> (n += 1; match_one(args...)))
        n
    end))
    @test tries(:(rule_two.patterns)) == 27
    @test tries(:(reverse(rule_two.patterns))) == 72
    # 3 apples for the second time: Retiform orders again
    @test in_notebook(Meta.parse("""let
        rules = Ruleset()
        @facts (f, rules) begin
            stock(apples, 3)
            sold(apples, 10)
        end
        @rule (reorder, rules) begin
            stock(_item, _count < 5)
        =>
            @posit order(_item, 10)
        end
        @rule (receive, rules) begin
            _order = order(_item, _amount)
            _stock = stock(_item, _count)
        =>
            retract(_order)
            @replace(_stock, stock(_item, \$(_count + _amount)))
        end
        @rule (sell, rules) begin
            _sale = sold(_item, _amount)
            _stock = stock(_item, _count >= 10)
        =>
            retract(_sale)
            @replace(_stock, stock(_item, \$(_count - _amount)))
        end
        [String(s.rule) for s in run_rules(rules).steps]
    end""")) == ["reorder", "receive", "sell", "reorder", "receive"]
    # The notebook's matching and that of the checks are the same
    @test in_notebook(:(match_all(rule_two.patterns, NINE_FACTS, match_one) == match_list(rule_two.patterns, NINE_FACTS, match_one)))
    both = shown_3("show_both()")
    println(both)
    small = in_notebook(:([pretty(f) for f in run_engine([rule_one, rule_two], family).known if f[1] == :ancestor]))
    retiform = in_notebook(:([only(s.so) for s in run_rules(family_rules).steps]))
    @test length(small) == 14 && small != retiform && sort(small) == sort(retiform)
    @test all(startswith("ancestor("), small)
    @test in_notebook(:([s.rule.name for s in run_engine([rule_one, rule_two], family).steps[1:7]])) == fill(:parents_are_ancestors, 7)
    @test occursin("4 6 238 8 28 11,774 16 120 710,270", shown_3("show_costs()"))
    @test occursin("with copy 7 without 1 ", shown_3("show_sharing()"))
    @test in_notebook(:(match_one((:parent, :emma, :clara), (:parent, :emma, :clara), Dict()) == Dict()))
    trace = shown_3("trace_text(")
    println(trace)
    @test count("==> sell", trace) == 2 && count("<== sell", trace) == 2 && count(r"--- \d+: sell", trace) == 1
end

@testset "if you want more" begin
    # With the last match instead of the first, the order is that of Retiform
    newest = in_notebook(:([pretty(fill_in(s.rule.adds, s.bindings)) for s in run_engine([rule_one, rule_two], family; choose = last).steps]))
    retiform = in_notebook(:([only(s.so) for s in run_rules(family_rules).steps]))
    @test newest == retiform
end

end

close_lesson()
