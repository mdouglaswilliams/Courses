# Course 2, lesson 2, facts, patterns and first rules

# A rule as in the lesson, and the cell of an exercise with it
rule_2(name, patterns, actions) = "\t@rule ($name, rules) begin\n" * join("\t\t$p\n" for p in patterns) * "\t=>\n" * join("\t\t$a\n" for a in actions) * "\tend"
cell_2(name, body; last = "rules") = "$name = let\n\trules = Ruleset()\n$body\n\t$last\nend;"

reorder_2(pattern, action; last = "rules") = cell_2("my_reorder", rule_2("reorder", [pattern], [action]); last)
call_2(patterns, action) = cell_2("my_call", rule_2("call_supplier", patterns, [action]))
sell_2(patterns, actions) = cell_2("my_sell", rule_2("sell", patterns, actions))

const SALE = ["_sale = sold(_item, _amount)", "_stock = stock(_item, _count)"]
const SUBTRACT = "@replace(_stock, stock(_item, \$(_count - _amount)))"
const JOIN = ["order(_item, _amount)", "supplier(_item, _name)"]

const ANSWERS_2 = [
    ("my_matches", "check_matches(", "my_matches = [:apples, :figs]",
     ["my_matches = [:apples, :figs, :pears]" => "Is 12 less than 12", "my_matches = [:plums, :figs]" => "0 plums", "my_matches = [:figs]" => "true for 3 as well",
      "my_matches = [:apples]" => "all four facts", "my_matches = :figs" => "Write a list", "my_matches = [\"figs\"]" => "without quotes", "my_matches = [:kiwis]" => "no kiwis", "my_matches = 2" => "Write a list"]),
    ("my_trace", "check_trace(", "my_trace = [:reorder, :receive, :reorder, :receive]",
     ["my_trace = [:reorder, :receive]" => "Now there are 3 plums", "my_trace = [:reorder, :receive, :reorder]" => "The second order", "my_trace = [:receive, :reorder]" => "has to wait",
      "my_trace = [:reorder, :reorder]" => "only once", "my_trace = [:reorder, :receive, :reorder, :receive, :reorder, :receive]" => "too many", "my_trace = [:sell]" => "only two rules",
      "my_trace = 4" => "Write a list", "my_trace = [\"reorder\"]" => "without quotes", "my_trace = []" => "has to wait"]),
]

# A rule is only a part of its cell, so the solution and the whole cell differ
const RULES_2 = [
    ("my_reorder", "check_reorder(", "Your turn", rule_2("reorder", ["stock(_item, _count < 5)"], ["@posit order(_item, 10)"]),
     [reorder_2("stock(_item, _count)", "@posit order(_item, 10)") => "orders everything", reorder_2("stock(_item, _count <= 5)", "@posit order(_item, 10)") => "isn't fewer than 5",
      reorder_2("stock(apples, _count < 5)", "@posit order(apples, 10)") => "only apples", reorder_2("stock(_item, 0 < _count < 5)", "@posit order(_item, 10)") => "no plums at all",
      reorder_2("stock(_item, _count < 4)", "@posit order(_item, 10)") => "4 is fewer than 5", reorder_2("stock(_item, _count < 5)", "@posit order(_item, 5)") => "not 10 of each",
      reorder_2("stock(_item, _count < 5)", "@posit order(item, 10)") => "isn't an item", reorder_2("stock(_item, _count < 5)", "@posit order(_item)") => "two arguments",
      reorder_2("stock(_item, _count < 5)", "@posit buy(_item, 10)") => "adds no fact", reorder_2("stok(_item, _count < 5)", "@posit order(_item, 10)") => "adds no fact",
      reorder_2("_stock = stock(_item, _count < 5)", "@replace(_stock, stock(_item, 10))") => "changes the stock",
      reorder_2("_stock = stock(_item, _count < 5)", "@replace(_stock, stock(_item, \$(_count - 1)))") => "wakes itself up",
      reorder_2("stock(_item, _count < 5)", "@posit order(_item, 10)"; last = "nothing") => "should be rules", reorder_2("stock(_item, _count < 5)", "oops(_item)") => "stopped with an error"]),
    ("my_call", "check_call(", "Your turn", rule_2("call_supplier", JOIN, ["@posit call(_name, _item, _amount)"]),
     [call_2(["order(_item, _amount)", "supplier(_other, _name)"], "@posit call(_name, _item, _amount)") => "There are 4 calls", call_2(JOIN, "@posit call(_item, _name, _amount)") => "the name comes first",
      call_2(JOIN, "@posit call(_name, _amount, _item)") => "After it comes the item", call_2(JOIN, "@posit call(_name, _item)") => "three arguments", call_2(JOIN, "@posit call(_name, _item, 10)") => "right amount",
      call_2(["order(_item, _amount)", "supplier(_item, olga)"], "@posit call(olga, _item, _amount)") => "One call is missing",
      call_2(["order(_item, _amount)", "supplier(_name, _item)"], "@posit call(_name, _item, _amount)") => "adds no fact", call_2(JOIN, "oops(_name)") => "stopped with an error"]),
    ("my_sell", "check_sell(", "Not yet", rule_2("sell", SALE, ["retract(_sale)", SUBTRACT]),
     [sell_2(SALE, [SUBTRACT]) => "sells for ever", sell_2(SALE, ["retract(_sale)"]) => "still 8 apples", sell_2(SALE, ["retract(_sale)", "@posit stock(_item, \$(_count - _amount))"]) => "two facts about apples",
      sell_2(SALE, ["retract(_sale)", "retract(_stock)"]) => "no fact about apples at all", sell_2(["sold(_item, _amount)", "_stock = stock(_item, _count >= 2)"], [SUBTRACT]) => "Don't stop it with a number",
      sell_2(["sold(_item, _amount)", "_stock = stock(_item, 8)"], ["@replace(_stock, stock(_item, 6))"]) => "the sale is still there",
      sell_2(["_sale = sold(apples, _amount)", "_stock = stock(apples, _count)"], ["retract(_sale)", "@replace(_stock, stock(apples, \$(_count - _amount)))"]) => "or for pears",
      cell_2("my_sell", "") => "no rule any more", sell_2(SALE, ["oops(_sale)"]) => "stopped with an error"]),
]

shown_2(start) = replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#40;" => "(", "&#41;" => ")", "\u00a0" => " ", "&lt;" => "<")
squeeze_2(text) = replace(text, r"\s+" => " ")

open_lesson("02-facts-and-patterns.jl"; course = "rules")

@testset "Course 2, lesson 2, facts, patterns and first rules" begin

test_untouched()
test_exercises(ANSWERS_2)

@testset "$check" for (start, check, before, solution, wrong) in RULES_2
    cell = find_cell(start)
    untouched = cell.code
    @test first(feedback(check)) == before
    for (answer, hint) in wrong
        type!(cell, answer)
        title, text = feedback(check)
        @test title == "Not yet"
        occursin(hint, text) || println("expected ", hint, ": ", text)
        @test occursin(hint, text)
        @test isempty(red_cells())
    end
    type!(cell, cell_2(start, solution))
    @test first(feedback(check)) == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(solution, c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "other right answers" begin
    for (start, check, code) in (("my_call", "check_call(", call_2(reverse(JOIN), "@posit call(_name, _item, _amount)")),
                                 ("my_sell", "check_sell(", sell_2(reverse(SALE), [SUBTRACT, "retract(_sale)"])),
                                 ("my_reorder", "check_reorder(", reorder_2("stock(_x, _n:(_n < 5))", "@posit order(_x, \$(5 + 5))")))
        cell = find_cell(start)
        untouched = cell.code
        type!(cell, code)
        @test first(feedback(check)) == "Correct"
        type!(cell, untouched)
    end
end

@testset "a pattern to try" begin
    cell = find_cell("my_try")
    untouched = cell.code
    try_it(pattern) = (type!(cell, cell_2("my_try", rule_2("try_it", [pattern], ["nothing"]))); squeeze_2(shown_2("show_matches(my_try)")))
    @test occursin("2 of the 8 facts: supplier(apples, olga)", squeeze_2(shown_2("show_matches(my_try)")))
    @test occursin("2 of the 8", try_it("stock(_item, 3 <= _count < 12)"))
    for pattern in ("stock(_item)", "stok(_item, _count)", "stock(item, _count)")
        @test occursin("nothing", try_it(pattern))
    end
    @test occursin("error", try_it("stock(_item, _count < :a)")) && isempty(red_cells())
    type!(cell, untouched)
end

@testset "the text is right" begin
    table = squeeze_2(shown_2("show_patterns()"))
    println(table)
    for row in ("stock(apples, _count) stock(apples, 3) stock(_item, 12) stock(pears, 12) supplier(_item, olga) supplier(apples, olga) supplier(plums, olga) supplier(_, _)",
                "stock(_item, _count < 5) stock(apples, 3) stock(plums, 0) stock(_item) nothing")
        @test occursin(row, table)
    end
    rules(names...) = in_notebook(:([String(s.rule) for s in run_rules($(names...)).steps]))
    stock(names...) = in_notebook(:(Dict(f.arguments for f in run_rules($(names...)).facts if f.predicate === :stock)))
    stocks(names...) = in_notebook(:(sort([f.arguments[2] for f in run_rules($(names...)).facts if f.predicate === :stock])))

    # The trace
    trace = shown_2("trace_text(")
    println(trace)
    @test count("==>", replace(trace, "&gt;" => ">", "&#61;" => "=")) == 2
    @test rules(:three_apples, :reorder, :receive) == ["reorder", "receive"]
    @test stock(:three_apples, :reorder, :receive) == Dict(:apples => 13)
    @test sort(rules(:shop, :reorder, :call_supplier)) == ["call_supplier", "call_supplier", "reorder", "reorder"]
    @test all(occursin(shown_2("solution(show_steps(shop, reorder, call_supplier)")), ("call(olga, apples, 10)", "call(olga, plums, 10)"))
    # Exercise 4
    @test rules(:no_plums, :reorder_three, :receive) == ["reorder", "receive", "reorder", "receive"]
    @test stocks(:no_plums, :reorder_three, :receive) == [6]
    # The sale that never ends
    sales = shown_2("show_sales(my_sell)")
    @test all(n -> occursin("stock(apples, $n)", sales), (6, 4, 2, 0, -2, -4))
    # The siblings, in both directions and without oneself
    @test in_notebook(:(Set(facts_about(:sibling, run_rules(siblings).facts)))) == Set([(:emma, :otto), (:otto, :emma)])
    # The day
    println(squeeze_2(shown_2("show_steps(a_day")))
    @test stock(:a_day, :sell, :reorder, :receive) == Dict(:apples => 14, :pears => 9)
    @test sort(rules(:a_day, :sell, :reorder, :receive)) == ["receive", "reorder", "sell", "sell"]
    # The mistakes
    @test stocks(:three_apples, :one_order, :receive_with_posit) == [3, 13]
    @test stocks(:equal_sales, :sell) == [6]
end

@testset "if you want more" begin
    run(code) = in_notebook(Meta.parse("let\n" * code * "\nend"))
    siblings = rule_2("siblings", ["parent(_one, _parent)", "parent(_other > _one, _parent)"], ["@posit sibling(_one, _other)"])
    @test run("rules = Ruleset()\n@facts (f, rules) begin\nparent(emma, clara)\nparent(otto, clara)\nend\n$siblings\nfacts_about(:sibling, run_rules(rules).facts)") == [(:emma, :otto)]
    # An order of 0 makes the same fact again, and it counts as a new one
    @test !run("rules = Ruleset()\n" * rule_2("reorder", ["stock(_item, _count < 5)"], ["@posit order(_item, 0)"]) * "\nrun_rules(three_apples, rules, receive; limit = 50).finished")
    # Bananas without a stock: the order stays
    @test run("rules = Ruleset()\n@facts (f, rules) begin\norder(bananas, 10)\nend\nr = run_rules(rules, receive)\n(length(r.steps), string.(r.facts))") == (0, ["order(bananas, 10)"])
end

end

close_lesson()
