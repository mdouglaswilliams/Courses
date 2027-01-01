# Course 2, lesson 4, no, any and all

rule_4(name, patterns, action) = "\t@rule ($name, rules) begin\n" * join("\t\t$p\n" for p in patterns) * "\t=>\n\t\t$action\n\tend"
cell_4(name, body; last = "rules") = "$name = let\n\trules = Ruleset()\n$body\n\t$last\nend;"
short_4(name, patterns, action; last = "rules") = cell_4(name, rule_4("r", patterns, action); last)

reorder_4(patterns...; action = "@posit order(_item, 10)") = short_4("my_reorder", patterns, action)
most_4(patterns...; action = "@posit most(_item)") = short_4("my_most", patterns, action)
finished_4(patterns...; action = "@posit finished(_project)", name = "my_finished", last = "rules") = short_4(name, patterns, action; last)
announce_4(patterns...) = finished_4(patterns...; name = "my_announce")

const LOW = "stock(_item, _count < 5)"
const NOT_DONE = "no(task(_project, _, _state != :done))"

const RULES_4 = [
    ("my_reorder", "check_reorder(", "Not yet", rule_4("reorder", [LOW, "no(order(_item, _))"], "@posit order(_item, 10)"),
     [reorder_4(LOW) => "20 plums are on their way", reorder_4(LOW, "no(order(_, _))") => "orders nothing", reorder_4("no(order(_item, _))", LOW) => "orders nothing",
      reorder_4(LOW, "no(order(_item, 10))") => "20 plums are on their way", reorder_4("stock(_item, _count)", "no(order(_item, _))") => "orders pears",
      reorder_4(LOW, "no(order(_item, _))"; action = "@posit order(_item, 5)") => "should order 10 apples", reorder_4("stock(_item, _)") => "orders pears",
      reorder_4(LOW, "_order = order(_item, _)"; action = "retract(_order)") => "An order that was there is gone", cell_4("my_reorder", "") => "",
      reorder_4(LOW; action = "oops(_item)") => "stopped with an error"]),
    ("my_most", "check_most(", "Your turn", rule_4("find_most", ["stock(_item, _count)", "no(stock(_, _other > _count))"], "@posit most(_item)"),
     [most_4("stock(_item, _count)", "no(stock(_item, _other > _count))") => "finds every item", most_4("stock(_item, _count)", "no(stock(_, _other >= _count))") => "and itself",
      most_4("stock(_item, _count)", "no(stock(_, _other < _count))") => "the least", most_4("stock(_item, _count)") => "finds every item", most_4("stock(_item, 12)") => "right for this shop",
      most_4("stock(_item, _count)", "no(stock(_, _other > _count))"; action = "@posit most(_item, _count)") => "only the item",
      most_4("stock(_item, _count >= 5)") => "finds figs and pears", most_4("stock(_item, _)"; action = "oops(_item)") => "stopped with an error"]),
    ("my_finished", "check_finished(", "Your turn", rule_4("find_finished", ["project(_project)", NOT_DONE], "@posit finished(_project)"),
     [finished_4("project(_project)", "no(task(_project, _, open))") => "The plan of the bridge is waiting", finished_4("project(_project)", "all(task(_project, _, done))") => "Say it with no instead",
      finished_4("task(_project, _, done)") => "Its roof is still open", finished_4("project(_project)") => "Its roof is still open", finished_4("project(garden)"; action = "@posit finished(garden)") => "The house is missing",
      finished_4("project(_project)", NOT_DONE; action = "@posit finished(_project, yes)") => "only the project", finished_4("project(_project)", NOT_DONE; last = "nothing") => "should be rules"]),
    ("my_announce", "check_announce(", "Not yet", rule_4("announce", ["project(_project)", "any(task(_project, _, _))", NOT_DONE], "@posit finished(_project)"),
     [announce_4("project(_project)", NOT_DONE) => "The garden is still announced", announce_4("project(_project != :garden)", NOT_DONE) => "Don't write names",
      announce_4("project(_project)", "any(task(_, _, _))", NOT_DONE) => "The garden is still announced", announce_4("project(_project)", "any(task(_project, _, _))") => "Its roof is still open",
      announce_4("any(task(_project, _, _))", "project(_project)", "no(task(_project, _, open))") => "The plan of the bridge", announce_4("project(_project)", "oops(_project)") => "finds no project"]),
]

const ANSWERS_4 = [
    ("my_empty", "check_empty(", "my_empty = (no = true, any = false, all = true)",
     ["my_empty = (no = false, any = false, all = false)" => "There isn't even a task", "my_empty = (no = true, any = true, all = true)" => "at least one fact",
      "my_empty = (no = true, any = false, all = false)" => "show me a task", "my_empty = (no = 1, any = 0, all = 1)" => "true or false", "my_empty = true" => "Keep the form"]),
]

shown_4(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#40;" => "(", "&#41;" => ")", "&#61;" => "=", "&gt;" => ">", "&lt;" => "<", "\u00a0" => " "), r"\s+" => " ")

open_lesson("04-no-any-all.jl"; course = "rules")

@testset "Course 2, lesson 4, no, any and all" begin

test_untouched()
test_exercises(ANSWERS_4)

@testset "$check" for (start, check, before, solution, wrong) in RULES_4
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
    type!(cell, cell_4(start, solution))
    @test first(feedback(check)) == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(solution, c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "other right answers" begin
    for (start, check, code) in (("my_finished", "check_finished(", finished_4("project(_project)", "any(task(_project, _, _))", NOT_DONE)),
                                 ("my_finished", "check_finished(", finished_4("project(_project)", "no(task(_project, _, open))", "no(task(_project, _, waiting))")),
                                 ("my_announce", "check_announce(", announce_4("project(_project)", "task(_project, _, _)", NOT_DONE)),
                                 ("my_announce", "check_announce(", announce_4("task(_project, _, done)", NOT_DONE)))
        cell = find_cell(start)
        untouched = cell.code
        type!(cell, code)
        @test first(feedback(check)) == "Correct"
        type!(cell, untouched)
    end
end

@testset "the text is right" begin
    rules(names...) = in_notebook(:([String(s.rule) for s in run_rules($(names...)).steps]))
    added(names...) = in_notebook(:(sort([only(s.so) for s in run_rules($(names...)).steps if !isempty(s.so)])))
    at_the_end(names...) = in_notebook(:(sort(string.(run_rules($(names...)).facts))))

    @test added(:shop, :find_problems) == ["problem(kiwis)"]
    @test added(:site, :find_finished) == ["finished(garden)", "finished(house)"]
    words = shown_4("solution(show_words(true)")
    println(words)
    for row in ("no(task(_, open)) true false true", "any(task(_, open)) false true false", "all(task(_, done)) true false true", "notall(task(_, done)) false true false")
        @test occursin(row, words)
    end
    @test occursin("no(task(_, open)) true false any", shown_4("show_words(false)"))      # the third situation is an exercise
    @test strip(shown_4("all(task")) == "true"
    # The garden, before and after the repair
    garden = shown_4("show_garden(find_finished)")
    println(garden)
    @test occursin("finished(garden)", garden) && occursin("task(garden, trees, open)", garden)
    cell = find_cell("my_announce")
    untouched = cell.code
    type!(cell, cell_4("my_announce", RULES_4[4][4]))
    @test !occursin("finished(garden)", shown_4("show_garden(my_announce)")) && occursin("task(garden, trees, open)", shown_4("show_garden(my_announce)"))
    type!(cell, untouched)
    # A plain pattern runs once for each task, and any only once
    times(patterns) = in_notebook(Meta.parse("let\nrules = Ruleset()\n" * rule_4("r", patterns, "@posit finished(_project)") * "\nlength(run_rules(site, rules).steps)\nend"))
    @test times(["project(_project)", "task(_project, _, _)", NOT_DONE]) == 2
    @test times(["project(_project)", "any(task(_project, _, _))", NOT_DONE]) == 1
    # Too early because of another rule, and taken back
    @test rules(:kiwis, :suppliers_from_contracts, :find_problems) == ["find_problems", "make_suppliers"]
    @test "problem(kiwis)" in at_the_end(:kiwis, :suppliers_from_contracts, :find_problems)
    @test !("problem(kiwis)" in at_the_end(:kiwis, :suppliers_from_contracts, :find_problems, :solved))
    println(shown_4("show_steps(kiwis, suppliers_from_contracts, find_problems, solved)"))
    # The mistakes
    @test occursin("runs 0 times", shown_4("show_count(shop, no_comes_first)"))
    @test occursin("runs 0 times", shown_4("show_count(site, all_for_one)"))
    @test added(:shop, :misspelled) == ["problem(apples)", "problem(kiwis)", "problem(pears)"]
end

@testset "if you want more" begin
    run(code) = in_notebook(Meta.parse("let\nrules = Ruleset()\n" * code * "\nsort(string.(run_rules(rules).facts))\nend"))
    family = "@facts (f, rules) begin\nparent(emma, clara)\nparent(emma, david)\nparent(clara, ann)\nparent(clara, carl)\nparent(david, ben)\nparent(ann, fay)\nparent(ben, gus)\nend\n"
    @test filter(startswith("childless"), run(family * rule_4("r", ["parent(_child, _)", "no(parent(_, _child))"], "@posit childless(_child)"))) == ["childless(emma)"]
    stock = "@facts (f, rules) begin\nstock(apples, 3)\nstock(pears, 12)\nstock(kiwis, 0)\nend\n"
    second = rule_4("a", ["stock(_item, _count)", "no(stock(_, _other > _count))"], "@posit most(_item)") * "\n" *
        rule_4("b", ["most(_top)", "stock(_item != _top, _count)", "no(stock(_any:(_any != _top), _other > _count))"], "@posit second(_item)")
    @test "second(apples)" in run(stock * second)
end

end

close_lesson()
