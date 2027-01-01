# Course 2, lesson 1, rules aren't if statements

const FAMILY_FACTS = "\t@facts (people, rules) begin\n\t\tparent(emma, clara)\n\t\tparent(emma, david)\n\t\tparent(clara, ann)\n\t\tparent(clara, carl)\n\t\tparent(david, ben)\n\t\tparent(ann, fay)\n\t\tparent(ben, gus)\n\tend\n"
rule(name, patterns, action) = "\t@rule ($name, rules) begin\n" * join("\t\t$p\n" for p in patterns) * "\t=>\n\t\t$action\n\tend"
const RULE_1 = rule("parents_are_ancestors", ["parent(_person, _parent)"], "@posit ancestor(_person, _parent)") * "\n"
my_rules(body; name = "my_family", start = FAMILY_FACTS * RULE_1, last = "rules") = "$name = let\n\trules = Ruleset()\n$start$body\n\t$last\nend"
second(patterns...; action = "@posit ancestor(_person, _ancestor)") = rule("ancestors_of_parents", patterns, action)
const ADOPTIONS = "\t@facts (adoptions, rules) begin\n\t\tadopted(fay, ida)\n\t\tparent(ida, jon)\n\tend\n"
adoption(action) = my_rules(rule("adopted_by_parents", ["adopted(_child, _parent)"], action); name = "my_adoptions", start = ADOPTIONS)
again(body) = "function my_repeat(parents, pass)\n$body\nend"
const UNTIL_NOTHING_NEW = "\tknown = Set()\n\twhile true\n\t\tmore = pass(parents, known)\n\t\tlength(more) == length(known) && return known\n\t\tknown = more\n\tend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get. The solutions of rules are only a part of their cell.
const RULES_1 = [
    ("my_ancestors", "check_ancestors(", "my_ancestors = [:clara, :david, :ann, :carl, :ben, :fay, :gus]",
     ["my_ancestors = [:clara, :david, :ann, :carl, :ben]" => "what it has just given you", "my_ancestors = [:clara, :david, :ann, :carl, :ben, :gus]" => "One is missing",
      "my_ancestors = [:clara, :david, :emma]" => "their own ancestor", "my_ancestors = [\"ann\"]" => "without quotes", "my_ancestors = [:Ann]" => "There is no Ann", "my_ancestors = :ann" => "Write a list"]),
    ("function my_repeat(", "check_repeat(", again(UNTIL_NOTHING_NEW),
     [again("\tknown = Set()\n\tfor i in 1:4\n\t\tknown = pass(parents, known)\n\tend\n\treturn known") => "more generations",
      again("\tknown = Set()\n\twhile true\n\t\tknown = pass(parents, known)\n\tend") => "didn't stop after 100",
      again("\tknown = Set()\n\tfor i in 1:50\n\t\tknown = pass(parents, Set())\n\tend\n\treturn known") => "still a single pass",
      again("\tknown = Set()\n\tknown = pass(parents, pass(parents, known))\n\treturn known") => "the last one returned",
      again("\tpass(parents, Set())\n\treturn nothing") => "return the set",
      again("\treturn pas(parents, Set())") => "stopped with an error"]),
    ("my_new_facts", "check_news(", "my_new_facts = 4",
     ["my_new_facts = 1" => "now rule 2", "my_new_facts = 3" => "Nearly", "my_new_facts = 5" => "the news itself", "my_new_facts = 18" => "in the end",
      "my_new_facts = 2" => "Who has Gus", "my_new_facts = :four" => "a number"]),
]

const RULES_1_RULES = [
    ("my_family", "check_family(", second("ancestor(_parent, _ancestor)", "parent(_person, _parent)"), my_rules,
     [my_rules(second("parent(_parent, _ancestor)", "parent(_person, _parent)")) => "nobody before them",
      my_rules(second("ancestor(_parent, _ancestor)", "parent(_person, _parents)")) => "the same name in both",
      my_rules(second("ancestor(_parent, _ancestor)", "parent(_person, _parent)"; action = "@posit ancestor(_ancestor, _person)")) => "the other way round",
      my_rules(second("ancestor(_parent, _ancestor)", "parent(_person, _parent)"); start = FAMILY_FACTS) => "find 0 of the 14",
      my_rules(second("ancestor(_parent, _ancestor)", "parent(_person, _parent)"); last = "nothing") => "should be rules",
      my_rules(second("ancestor(_parent, _ancestor)", "parent(_person, _parent)"; action = "@posit ancestor(_person, _ancestor)") * "\n" * rule("more", ["number(_n)"], "@posit number(\$(_n + 1))"); start = FAMILY_FACTS * RULE_1 * "\t@facts (numbers, rules) begin\n\t\tnumber(1)\n\tend\n") => "for ever",
      my_rules(second("ancestor(parent, _ancestor)", "parent(_person, parent)")) => "adds nothing",
      my_rules(second("ancestor(_parent, _ancestor)", "parent(_person, _parent)"; action = "oops(_person)")) => "stopped with an error"]),
    ("my_adoptions", "check_adoption(", rule("adopted_by_parents", ["adopted(_child, _parent)"], "@posit parent(_child, _parent)"),
     solution -> my_rules(solution; name = "my_adoptions", start = ADOPTIONS),
     [adoption("@posit ancestor(_child, _parent)") => "Don't conclude", adoption("@posit parent(_parent, _child)") => "the child comes first",
      adoption("@posit child(_child, _parent)") => "What does an adoption make"]),
]

shown(start) = replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", "&#40;" => "(", "&#41;" => ")")

open_lesson("01-rules-arent-ifs.jl"; course = "rules")

@testset "Course 2, lesson 1, rules aren't if statements" begin

test_untouched()
test_exercises(RULES_1; not_yet = ["check_repeat("])

@testset "$check" for (start, check, solution, whole, wrong) in RULES_1_RULES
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
    type!(cell, whole(solution))
    @test first(feedback(check)) == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(solution, c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "other right answers" begin
    cell = find_cell("my_family")
    untouched = cell.code
    for patterns in (("parent(_person, _parent)", "ancestor(_parent, _ancestor)"), ("ancestor(_parent, _ancestor)", "ancestor(_person, _parent)"))
        type!(cell, my_rules(second(patterns...)))
        @test first(feedback("check_family(")) == "Correct"
    end
    type!(cell, untouched)
end

@testset "the numbers in the text are right" begin
    facts(rules) = in_notebook(:(length(facts_about(:ancestor, run_rules($rules).facts))))
    @test facts(:family) == 14
    # The engine gets to the same facts in every order
    for strategy in (:depth, :breadth, :order, :random, :complexity, :simplicity)
        @test in_notebook(:(Set(facts_about(:ancestor, run_rules(family; strategy = $(QuoteNode(strategy))).facts)) == Set(facts_about(:ancestor, run_rules(family).facts))))
    end
    orders = [m[1] for m in eachmatch(r"(\d+) of 14", shown("show_orders(one_pass, family)"))]
    println("one pass, rules: ", orders)
    @test orders[1:2:end][1:2] == ["7", "14"] && all(parse.(Int, orders[5:2:end]) .< 14)
    @test all(==("14"), orders[2:2:end])
    @test in_notebook(:(one_pass(family_list, Set()) == Set(family_list)))
    @test count("ancestor(", shown("steps_table(run_rules(family)")) >= 14
    println(shown("steps_table(run_rules(family)"))
    println(shown("solution(show_news()"))
    @test in_notebook(:(length(run_rules(family; late = [(:gus, :hans)]).facts) - length(run_rules(family).facts))) == 5      # the news, and 4 more
    @test occursin("finds  0  facts", shown("count_ancestors(no_underscore)"))
    println(shown("count_ancestors(two_names)"))
    @test in_notebook(:(let found = facts_about(:ancestor, run_rules(two_names).facts), everybody = unique(last.(family_list))
        Set(found) == Set((p, a) for p in first.(family_list) for a in everybody)
    end))
    @test occursin("7", shown("show_ancestors(my_family)"))
end

end

close_lesson()
