# Course 3, lesson 4, a staffing policy as rules

const N_P4 = "n = _has - _wants"
const PROJECT_P4 = "@replace(_project, project(_name, _importance, _wants, _wants))"
const STAFF_P4 = "@replace(_staff, staff(\$(_given - n), \$(_free + n)))"
const MORE_P4 = "_project = project(_name, _importance, _wants, _has > _wants)"
release_p4(lines...; pattern = MORE_P4, last = "rules") = "my_release = let\n\trules = Ruleset()\n\t@rule (release, rules) begin\n\t\t_staff = staff(_given, _free)\n\t\t$pattern\n\t=>\n" *
    join("\t\t$line\n" for line in lines) * "\tend\n\t$last\nend;"
unfair_p4(body) = "function my_unfair(projects)\n\treturn $body\nend"
const UNFAIR_P4 = "any(a.has < a.wants && b.importance < a.importance && b.has > 0\n\t           for a in projects, b in projects)"
three_p4(name, a, b, c) = "$name = (web = $a, shop = $b, bank = $c)"
who_p4(a, b, c) = "my_who = (one = $a, two = $b, three = $c)"

const ANSWERS_P4 = [
    ("my_given", "check_given(", three_p4("my_given", 1, 1, 2),
     [three_p4("my_given", 5, 1, 2) => "only 4", three_p4("my_given", 0, 1, 2) => "still free", three_p4("my_given", 4, 0, 0) => "wants the most", three_p4("my_given", 0, 2, 2) => "only one person",
      three_p4("my_given", 1, 0, 3) => "most important", three_p4("my_given", 1, 1, "missing") => "still missing", three_p4("my_given", 1, 1, ":two") => "three numbers", "my_given = 4" => "Keep the form"]),
    ("my_after", "check_after(", three_p4("my_after", 0, 1, 4),
     [three_p4("my_after", 3, 2, 4) => "area has 5", three_p4("my_after", 3, 0, 2) => "is critical", three_p4("my_after", 1, 0, 4) => "equally unimportant", three_p4("my_after", -1, 2, 4) => "from one project",
      three_p4("my_after", 0, "missing", 4) => "still missing", three_p4("my_after", 0, ":one", 4) => "three numbers", "my_after = 5" => "Keep the form"]),
    ("my_who", "check_who(", who_p4(":first", ":second", ":nobody_knows"),
     [who_p4(":second", ":second", ":nobody_knows") => "In case one", who_p4(":first", ":first", ":nobody_knows") => "In case two", who_p4(":first", ":second", ":first") => "In case three", who_p4(":first", ":second", "missing") => "still missing",
      who_p4("1", "2", "3") => "with a colon", "my_who = :first" => "Keep the form"]),
    ("function my_unfair", "check_unfair(", unfair_p4(UNFAIR_P4),
     [unfair_p4("any(a.has < a.wants for a in projects)") => "is more important", unfair_p4("any(a.has < a.wants && b.importance < a.importance for a in projects, b in projects)") => "nobody to give",
      unfair_p4("any(a.has < a.wants && b.importance <= a.importance && b.has > 0 && a.name != b.name for a in projects, b in projects)") => "equally important", unfair_p4("any(b.importance < a.importance && b.has > 0 for a in projects, b in projects)") => "web waits, but the other project",
      unfair_p4("false") => "should be true", unfair_p4("any(a.has < a.wants && b.importance > a.importance && b.has > 0 for a in projects, b in projects)") => "should be true", unfair_p4("length(projects)") => "always return",
      unfair_p4("any(a.hass < 1 for a in projects)") => "stopped with an error", "my_unfair = true" => "a function"]),
    ("my_release", "check_release(", release_p4(N_P4, PROJECT_P4, STAFF_P4),
     [release_p4(N_P4, PROJECT_P4) => "the area doesn't know", release_p4(N_P4, STAFF_P4) => "again and again", release_p4(N_P4, PROJECT_P4, STAFF_P4; pattern = replace(MORE_P4, "_has > _wants" => "_has >= _wants")) => "again and again",
      release_p4(N_P4, PROJECT_P4, STAFF_P4; pattern = replace(MORE_P4, "_has > _wants" => "_has < _wants")) => "Your rule doesn't run", release_p4(N_P4, PROJECT_P4, replace(STAFF_P4, "_given - n" => "_given")) => "which makes 4",
      release_p4(N_P4, PROJECT_P4, replace(STAFF_P4, "_given - n" => "_given + n", "_free + n" => "_free - n")) => "staff(4, -1)", release_p4("n = _has", PROJECT_P4, STAFF_P4) => "How many are too many",
      release_p4(N_P4, replace(PROJECT_P4, "@replace(_project, " => "@posit("), "retract(_staff)", "@posit staff(\$(_given - n), \$(_free + n))") => "facts about it",
      release_p4("n = 1", "@replace(_project, project(_name, _importance, _wants, \$(_has - n)))", STAFF_P4) => "", release_p4(N_P4, replace(PROJECT_P4, "_wants, _wants" => "_has, _has"), STAFF_P4) => "wants to 3",
      release_p4(N_P4, PROJECT_P4, "@replace(_staff, staff(2, 1))") => "then it goes wrong", release_p4("n = oops(_has)", PROJECT_P4, STAFF_P4) => "stopped with an error", release_p4(N_P4, PROJECT_P4, STAFF_P4; last = "nothing") => "should be rules"]),
]
# Taking one person away at a time isn't a mistake, as the rule runs again. So it isn't among the wrong answers
filter!(pair -> !isempty(last(pair)), last(ANSWERS_P4)[4])

shown_p4(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "\u00a0" => " "), r"\s+" => " ")
run_p4(code) = in_notebook(Meta.parse(code))

open_lesson("04-policy-as-rules.jl"; course = "projects")

@testset "Course 3, lesson 4, a staffing policy as rules" begin

test_untouched()
test_exercises(ANSWERS_P4)

@testset "the steps of the learner's rule" begin
    cell = find_cell("my_release")
    untouched = cell.code
    @test occursin("no rule to run yet", shown_p4("show_release("))
    for (answer, text) in ["my_release = 3" => "no rule to run yet", release_p4(N_P4, STAFF_P4) => "still busy", release_p4("n = oops(1)") => "stopped with an error",
                           release_p4("@replace(_project, project(_name, _importance, _wants, \$(_has - 1)))", "@replace(_staff, staff(\$(_given - 1), \$(_free + 1)))") => "release"]
        type!(cell, answer)
        @test occursin(text, shown_p4("show_release(")) && isempty(red_cells())
    end
    # One at a time is right as well
    @test first(feedback("check_release(")) == "Correct"
    type!(cell, release_p4(N_P4, PROJECT_P4, STAFF_P4))
    steps = shown_p4("show_release(")
    @test findfirst("known_project", steps)[1] < findfirst("release", steps)[1] < findfirst("give", steps)[1] < findfirst("finished", steps)[1]
    type!(cell, untouched)
end

@testset "the text is right" begin
    @test occursin("new_project request(web, 0, 2) project(web, 0, 2, 0) request(web, 0, 2)", shown_p4("steps_table(run_rules(facts_only((:staff, 0, 3)"))
    # The bank takes two developers from the website
    @test occursin("bank 2 2 2 web 0 3 1 free 0", shown_p4("show_area(the_bank_calls)"))
    # Exercises 1 and 2, with the rules
    has(code) = run_p4("[p.name => p.has for p in Checks.projects_in(run_rules(facts_only($code)).facts)]")
    has(facts, rules) = run_p4("[p.name => p.has for p in Checks.projects_in(run_rules(facts_only($facts), $rules).facts)]")
    @test has("(:staff, 0, 4), (:project, :web, 0, 5, 0), (:project, :shop, 1, 1, 0), (:project, :bank, 1, 2, 0)", "give") == [:bank => 2, :shop => 1, :web => 1]
    @test has("(:staff, 5, 0), (:project, :web, 0, 3, 3), (:project, :shop, 0, 2, 2), (:request, :bank, 2, 4)", "requests, give, take") == [:bank => 4, :shop => 1, :web => 0]
    # Exercise 4, in both orders
    for facts in ("(:project, :a, 1, 3, 3), (:project, :b, 1, 3, 0)", "(:project, :b, 1, 3, 0), (:project, :a, 1, 3, 3)")
        @test has("(:staff, 3, 0), $facts", "policy...") == [:a => 3, :b => 0]
    end
    for facts in ("(:project, :a, 1, 2, 0), (:project, :b, 1, 3, 0)", "(:project, :b, 1, 3, 0), (:project, :a, 1, 2, 0)")
        @test has("(:staff, 0, 2), $facts", "policy...") == [:a => 0, :b => 2]
    end
    @test occursin("shop , which came last", shown_p4("show_tie(")) && occursin("web , which came first", shown_p4("show_tie("))
    @test run_p4("Checks.model_tie()") == [:A, :D, :C, :B]
    # Equal projects aren't rare: most ask for one manager, in the model of lesson 1
    ones = run_p4("""let M = Checks.Model, rng = Checks.Random.Xoshiro(1)
        count(_ -> first(M.activity_staffing(M.ACTIVITIES[1], M.random_project(rng, :P))) == 1, 1:2000) / 2000 end""")
    @test 1/3 < ones < 0.5
    # The promises
    @test run_p4("broken_promises(policy)") == [0, 0, 0, 0]
    take, release = run_p4("broken_promises((requests, give, Checks.release))"), run_p4("broken_promises((requests, give, take))")
    @test take[1:3] == [0, 0, 0] && take[4] > 100 && release[[1, 3, 4]] == [0, 0, 0] && release[2] > 100
    # With `give` of the first mistake, it is the third promise that is broken
    @test run_p4("broken_promises((requests, blocked, take, Checks.release))")[3] > 0
    @test run_p4("agreement(policy)") == (3000, 3000)
    # The mistakes
    @test occursin("web 0 1 0 free 2", shown_p4("show_area(run_rules("))
    @test run_p4("run_rules(facts_only((:staff, 2, 0), (:project, :web, 1, 2, 2), (:project, :shop, 1, 2, 0)), take_from_equals; limit = 300).finished") == false
end

end

close_lesson()
