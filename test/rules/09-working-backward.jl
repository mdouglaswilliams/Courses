# Course 2, lesson 9, working backward from a question

back_9(name, goal, patterns...) = "\t@rule ($name, rules) begin\n\t\t$goal\n\t<=\n" * join("\t\t$p\n" for p in patterns) * "\tend\n"
cell_9(name, body; last = "rules") = "$name = let\n\trules = Ruleset()\n$body\t$last\nend;"
borrow_9(goal, patterns...; kw...) = cell_9("my_borrowing", back_9("borrow", goal, patterns...); kw...)
const PARENTS_9 = back_9("parents", "ancestor(_person, _ancestor)", "parent(_person, _ancestor)")
further_9(patterns...) = cell_9("my_ancestors", PARENTS_9 * back_9("further_back", "ancestor(_person, _ancestor)", patterns...))
choices_9(; smoke = ":forward", visa = ":backward", library = ":forward", archive = ":backward") = "my_choices = (smoke = $smoke, visa = $visa,\n              library = $library, archive = $archive)"

const ANSWERS_9 = [
    ("my_questions", "check_questions(", "my_questions = [:pancakes, :flour, :milk, :eggs]",
     ["my_questions = [:pancakes, :flour, :milk]" => "next line of the recipe", "my_questions = [:flour, :milk, :eggs]" => "with the question itself", "my_questions = [:pancakes, :milk, :flour, :eggs]" => "top to bottom",
      "my_questions = [:pancakes, :pie]" => "asked for a pie", "my_questions = [:pancakes, :flour, :milk, :butter]" => "don't need butter", "my_questions = [:pancakes, :eggs]" => "every line", "my_questions = [:pancakes, :hens]" => "speaks of hens",
      "my_questions = [\"pancakes\"]" => "with a colon", "my_questions = :pancakes" => "Write a list"]),
    ("my_work", "check_work(", "my_work = (forward = 1400, backward = 28)",
     ["my_work = (forward = 28, backward = 28)" => "don't know which family", "my_work = (forward = 400, backward = 28)" => "How many families", "my_work = (forward = 1400, backward = 1400)" => "about another family", "my_work = (forward = 1400, backward = 7)" => "number of answers",
      "my_work = (forward = 1400, backward = 1)" => "more than that", "my_work = (forward = 1400, backward = 8)" => "whole family", "my_work = (forward = 1400, backward = missing)" => "still missing", "my_work = 28" => "Keep the form"]),
    ("my_choices", "check_choices(", choices_9(),
     [choices_9(smoke = ":backward") => "smoke detector", choices_9(visa = ":forward") => "every country", choices_9(library = ":backward") => "all late books", choices_9(archive = ":forward") => "a million people",
      choices_9(archive = "missing") => "still missing", choices_9(archive = "\"backward\"") => "with a colon", "my_choices = :forward" => "Keep the form"]),
]

# These cells show the solution without the lines around the rule
const RULES_9 = [
    ("my_borrowing", "check_borrow(", borrow_9("have(_thing)", "owns(_name, _thing)", "at_home(_name)"), "have(_thing)\n<=\n\towns(_name, _thing)\n\tat_home(_name)",
     [borrow_9("have(_thing)", "owns(_name, _thing)") => "Otto isn't at home", borrow_9("have(_thing)", "owns(_name, _thing)", "at_home(_other)") => "Otto isn't at home", borrow_9("have(_name)", "owns(_name, _thing)", "at_home(_name)") => "stands for the thing",
      borrow_9("borrow(_thing)", "owns(_name, _thing)", "at_home(_name)") => "start with have", borrow_9("have(_thing)", "owns(_thing, _name)", "at_home(_name)") => "can't answer", borrow_9("have(eggs)", "owns(_name, eggs)", "at_home(_name)") => "It should find eggs, salt and sugar",
      cell_9("my_borrowing", "\t@rule (borrow, rules) begin\n\t\towns(_name, _thing)\n\t\tat_home(_name)\n\t=>\n\t\t@posit have(_thing)\n\tend\n") => "This is a forward rule", borrow_9("have(_thing)", "owns(_name, _thing)", "at_home(_name)"; last = "1") => "should be rules"]),
    ("my_ancestors", "check_ancestors(", further_9("parent(_person, _parent)", "ancestor(_parent, _ancestor)"), "parent(_person, _parent)\n\tancestor(_parent, _ancestor)",
     [further_9("ancestor(_parent, _ancestor)", "parent(_person, _parent)") => "prove 100 facts", further_9("parent(_person, _parent)", "parent(_parent, _ancestor)") => "however far back", further_9("parent(_person, _parent)", "ancestor(_other, _ancestor)") => "same in both patterns",
      cell_9("my_ancestors", PARENTS_9 * "\t@rule (further_back, rules) begin\n\t\tparent(_person, _parent)\n\t\tancestor(_parent, _ancestor)\n\t=>\n\t\t@posit ancestor(_person, _ancestor)\n\tend\n") => "This is a forward rule",
      cell_9("my_ancestors", PARENTS_9 * back_9("a", "ancestor(_x, _y)", "parent(_x, _y)") * back_9("b", "ancestor(_x, _y)", "parent(_x, _y)")) => "Two rules are enough"]),
]

shown_9(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "\u00a0" => " "), r"\s+" => " ")
run_9(code) = in_notebook(Meta.parse(code))

open_lesson("09-working-backward.jl"; course = "rules")

@testset "Course 2, lesson 9, working backward from a question" begin

test_untouched()
test_exercises(ANSWERS_9)

@testset "$check" for (start, check, solution, in_text, wrong) in RULES_9
    cell = find_cell(start)
    untouched = cell.code
    @test first(feedback(check)) == "Your turn"
    for (answer, hint) in wrong
        type!(cell, answer)
        title, text = feedback(check)
        (title == "Not yet" && occursin(hint, text)) || println("expected ", hint, ": ", title, " ", text)
        @test title == "Not yet"
        @test occursin(hint, text)
        @test isempty(red_cells())
    end
    type!(cell, "$start = nothing")          # what shows the learner's rules doesn't turn red
    @test isempty(red_cells())
    type!(cell, solution)
    title, text = feedback(check)
    title == "Correct" || println(text)
    @test title == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(in_text, c.code), notebook.cells)
    if start == "my_borrowing"
        @test occursin("yes", shown_9("show_question(:have, (:pancakes,)"))
    else
        text = shown_9("show_question(:ancestor, (:emma, :_who)")
        @test occursin("7 answers", text) && all(n -> occursin("= $n", text), ("clara", "david", "ann", "carl", "ben", "fay", "gus"))
    end
    type!(cell, untouched)
    start == "my_borrowing" && @test occursin("no, as far", replace(shown_9("show_question(:have, (:pancakes,)"), " ," => ","))
end

@testset "asking" begin
    cell = find_cell("my_answer")
    untouched = cell.code
    @test occursin("yes", shown_9("show_answer("))
    type!(cell, replace(untouched, "have(pie)" => "have(pancakes)"))
    @test occursin("no", shown_9("show_answer("))
    type!(cell, replace(untouched, "have(pie)" => "have(_what)"))
    text = shown_9("show_answer(")
    @test occursin("5 answers", text) && all(t -> occursin("_what = $t", text), ("pie", "flour", "milk", "apples", "butter"))
    type!(cell, untouched)
end

@testset "the text is right" begin
    asked(what) = run_9("[l.question for l in Checks.thinking(ask(Pattern(:have, (:$what,)), kitchen, recipes).printed) if !isempty(l.question)]")
    @test asked("pie") == ["have(pie)", "have(flour)", "have(apples)", "have(butter)", "have(milk)"]
    @test asked("pancakes") == ["have(pancakes)", "have(flour)", "have(milk)", "have(eggs)"]
    @test occursin("The answer is yes", shown_9("show_thinking(:have, :pie"))
    @test occursin("The answer is no", shown_9("show_thinking(:have, :pancakes"))
    # The village
    @test run_9("(forward_work(village(50, 8)).proved, backward_work(Checks.backward, village(50, 8), :f1_1).proved, length(backward_work(Checks.backward, village(50, 8), :f1_1).answers))") == (1400, 28, 7)
    @test occursin("10 280 28 50 1,400 28 200 5,600 28", shown_9("show_work()"))
    everybody = [parse(Int, replace(m[1], "," => "")) for m in eachmatch(r" ([\d,]+)(?= )", shown_9("show_everybody()"))]
    println("everybody: ", everybody)
    @test everybody[1] == everybody[3] == 1400 && everybody[4] > everybody[2]
    # The same rules answer other questions, and don't run for ever
    @test run_9("length(backward_work(Checks.backward, people, :emma, :gus).answers)") == 1
    @test run_9("length(backward_work(Checks.backward, people, :clara, :gus).answers)") == 0
    # Forward rules ask by themselves, and the question is done before they run
    @test occursin("serve(ann, pie) and sorry(ben, pancakes)", shown_9("show_facts((:serve"))
    @test run_9("count(f -> f.predicate in (:serve, :sorry), run_rules(kitchen, recipes, guests, menu).facts)") == 2
    # The mistakes
    @test run_9("isempty(run_rules(kitchen, recipes).steps)")
    @test occursin("No fact have(…)", shown_9("show_facts((:have,)"))
    @test occursin("yes", shown_9("show_question(:likes, (:emma"))
    @test occursin("The list is empty", shown_9("show_question(:likes, (:_who"))
    repaired = "let\nrules = Ruleset()\n" * back_9("birthday", "likes(_who, cake)", "birthday(_day)", "person(_who)") * "rules\nend"
    @test run_9("[a[:_who] for a in ask(Pattern(:likes, (:_who, :cake)), facts_only((:birthday, :today), (:person, :emma), (:person, :otto)), $repaired).answers] |> Set") == Set([:emma, :otto])
    # What the text shows is what the lesson runs
    text = replace(join((c.code for c in notebook.cells), "\n"), "\t" => "")
    for name in ("kitchen", "recipes", "neighbors", "menu", "party")
        cell = only(c.code for c in notebook.cells if occursin(Regex("(?m)^$name = let"), c.code))
        for part in split(replace(match(r"rules = Ruleset\(\)\n(.*)\trules\nend"s, cell)[1], "\t" => ""), r"(?<=\nend)\n"; keepempty = false)
            occursin("(today, rules)", part) || @test count(strip(part), text) >= 2
        end
    end
end

@testset "if you want more" begin
    # The oldest person, and relatives
    @test run_9("length(ask(Pattern(:ancestor, (:_who, :f1_8)), village(5, 8), Checks.backward).answers)") == 7
    related = "let\nrules = Ruleset()\n" * back_9("related", "related(_a, _b)", "ancestor(_a, _x)", "ancestor(_b, _x)") * "rules\nend"
    @test run_9("isempty(ask(Pattern(:related, (:emma, :clara)), people, Checks.backward, $related).answers)") == false
    @test run_9("isempty(ask(Pattern(:related, (:clara, :david)), people, Checks.backward, $related).answers)")
end

end

close_lesson()
