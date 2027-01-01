"""
Checks the exercises of lesson 9, "Working backward from a question", and shows what backward rules do. They are
here so that the notebook doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Markdown, Retiform

export check_questions, check_borrow, check_ancestors, check_work, check_choices,
       show_thinking, show_tree, show_answer, show_question, show_facts, show_work, show_everybody,
       ask, village, forward_work, backward_work

first_line(error) = first(split(sprint(showerror, error), '\n'))
failed(error) = not_yet("It stopped with an error:\n\n```\n$(first_line(error))\n```")

question(name, arguments...) = Pattern(name, arguments)

"""
Ask a question about some rulesets, and return the answers, and the lines that the engine printed. With `forward`, the
forward rules run as well, after the question.
"""
function ask(pattern, rulesets...; trace = true, forward = false)
    inference, answers = Inference(), nothing
    function run()
        @inference inference begin
            inference.trace = trace
            foreach(activate, rulesets)
            answers = check(pattern)
            forward && start_inference(; iterations = 1000)
        end
    end
    printed = String[]
    if trace
        # The engine prints its trace, and there is no other way to get at it
        printed = mktemp() do path, io
            redirect_stdout(run, io)
            close(io)
            readlines(path)
        end
    else
        run()
    end
    facts = [a.fact for a in values(inference.working_memory)]
    return (; answers, facts, printed, steps = inference.cycle)
end

"The questions in the order in which they came up, and what the rules proved."
function thinking(printed)
    lines = NamedTuple[]
    rule = nothing
    for line in printed
        if (m = match(r"^\+\+\+ g-\d+: (.*)$", line)) !== nothing
            push!(lines, (; question = String(m[1]), rule = "", proved = ""))
        elseif (m = match(r"^--- \d+: (.*) ---$", line)) !== nothing
            rule = String(m[1])
        elseif (m = match(r"^>>> f-\d+: (.*)$", line)) !== nothing && rule !== nothing
            push!(lines, (; question = "", rule, proved = String(m[1])))
        end
    end
    return lines
end

# What the lesson shows. The learner's rules can be wrong in any way, so these show text, and not an error

code(text) = isempty(text) ? "" : "`$(replace(string(text), ' ' => '\u00a0'))`"

function show_thinking(name, argument, rulesets...)
    result = ask(question(name, argument), rulesets...)
    rows = ["| $k | $(code(l.question)) | $(code(l.rule)) | $(code(l.proved)) |\n" for (k, l) in enumerate(thinking(result.printed))]
    Markdown.parse("| | It asks | Rule | It proves |\n|--:|:--|:--|:--|\n" * join(rows) * "\nThe answer is **$(isempty(result.answers) ? "no" : "yes")**.")
end

show_tree() = tree_chart([("pie", 0.5, 1), ("flour", 0.15, 2), ("apples", 0.5, 2), ("butter", 0.85, 2), ("milk", 0.85, 3)],
                         [("pie", "flour"), ("pie", "apples"), ("pie", "butter"), ("butter", "milk")];
                         words = "The questions as a tree. To have a pie, you need flour, apples and butter. To have butter, you need milk.")

"The answers in words."
function show_answer(answers)
    answers isa AbstractVector || return md"Nothing was asked."
    isempty(answers) && return md"The list is empty: **no**, as far as the rules know."
    all(isempty, answers) && return md"One answer, without variables: **yes**."
    Markdown.parse("$(length(answers)) $(length(answers) == 1 ? "answer" : "answers"): " * join((join(("`$v` = $x" for (v, x) in a), ", ") for a in answers), "; ") * ".")
end

"Ask a question, and say what the answer is."
function show_question(name, arguments, rulesets...)
    all(r -> r isa Ruleset, rulesets) || return md"There are no rules to run yet."
    try
        show_answer(ask(question(name, arguments...), rulesets...).answers)
    catch
        md"The rules stopped with an error. The box above says more."
    end
end

"The facts with one of these predicates, when nothing is ready any more."
function show_facts(predicates, rulesets...)
    found = sort([string(f) for f in run_rules(rulesets...).facts if f.predicate in predicates])
    isempty(found) && return Markdown.parse("No fact $(join((code("$p(…)") for p in predicates), ", ", " or ")).")
    Markdown.parse(join(code.(found), ", ", " and "))
end

# Exercise 1

const THINGS = [:pancakes, :pie, :flour, :milk, :eggs, :butter, :apples]

function check_questions(answer)
    answer isa AbstractVector || return not_yet("Write a list, such as `[:pancakes, :flour]`.")
    all(a -> a isa Symbol, answer) || return not_yet("Write each name with a colon, such as `[:pancakes, :flour]`.")
    unknown = findfirst(!in(THINGS), answer)
    isnothing(unknown) || return not_yet("No recipe speaks of `$(answer[unknown])`.")
    right = [:pancakes, :flour, :milk, :eggs]
    answer == [:pancakes] && return unanswered("Look at the recipe for pancakes. What does the engine have to know first?")
    answer == right && return correct("The last question has no good answer: nobody has written down any hens. So there are no pancakes.")
    (isempty(answer) || first(answer) !== :pancakes) && return not_yet("It starts with the question itself, `:pancakes`.")
    :pie in answer && return not_yet("Nobody has asked for a pie. Which rules can prove `have(pancakes)`?")
    (:butter in answer || :apples in answer) && return not_yet("You don't need $(:butter in answer ? "butter" : "apples") for pancakes, and so the engine doesn't ask for it.")
    :eggs in answer || return not_yet("The flour and the milk are there. So the engine goes on to the next line of the recipe.")
    Set(answer) == Set(right) && return not_yet("These are the right ones. But the patterns are read from top to bottom.")
    allunique(answer) || return not_yet("The same question is asked only once.")
    not_yet("The engine needs a yes for every line of the recipe, one after the other. Which one is missing?")
end

# Exercise 2

is_backward(rule) = rule.direction === :backward

"What is wrong with a ruleset before it runs, or nothing."
function wrong_rules(rules, count)
    rules isa Ruleset || return not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    isempty(rules.rules) && return unanswered("There is no rule yet. Write it in the place of the comment.")
    all(is_backward, rules.rules) || return not_yet("This is a forward rule. A backward rule starts with what it proves, and then comes `<=`.")
    length(rules.rules) > count && return not_yet(count == 1 ? "One rule is enough." : "Two rules are enough, the first one and yours.")
    return nothing
end

function check_borrow(rules)
    problem = wrong_rules(rules, 1)
    isnothing(problem) || return problem
    facts = facts_only((:owns, :nina, :eggs), (:owns, :nina, :sugar), (:owns, :otto, :honey), (:owns, :paul, :salt), (:at_home, :nina), (:at_home, :paul), (:at_home, :rosa))
    found = try
        result = ask(question(:have, :_what), facts, rules)
        Set{Any}(a[:_what] for a in result.answers)
    catch error
        return failed(error)
    end
    found == Set([:eggs, :sugar, :salt]) && return correct("The rule doesn't say **when** it should run. It only says how the question can be answered.")
    isempty(found) && return not_yet("Your rule can't answer `have(eggs)`, although Nina is at home and owns some. Does it start with `have(…)`, and is the same name used in both patterns?")
    any(in((:nina, :paul, :otto, :rosa)), found) && return not_yet("With your rule, you have $(first(sort(collect(intersect(found, (:nina, :paul, :otto, :rosa)))))). Which variable stands for the thing?")
    :honey in found && return not_yet("With your rule, you can borrow honey from Otto. But Otto isn't at home.")
    not_yet("Your rule finds $(join(sort(collect(string.(found))), ", ", " and ")). It should find eggs, salt and sugar.")
end

# Exercise 3

"Families that have nothing to do with each other. In each, everybody is the child of the next."
function village(families, people)
    rules = Ruleset()
    append!(rules.facts, [Fact(:parent, (Symbol(:f, i, :_, k), Symbol(:f, i, :_, k + 1))) for i in 1:families for k in 1:people-1])
    return rules
end

const PARENTS = [(:emma, :clara), (:emma, :david), (:clara, :ann), (:clara, :carl), (:david, :ben), (:ann, :fay), (:ben, :gus)]

backward = let
    rules = Ruleset()
    @rule (parents, rules) begin
        ancestor(_person, _ancestor)
    <=
        parent(_person, _ancestor)
    end
    @rule (further_back, rules) begin
        ancestor(_person, _ancestor)
    <=
        parent(_person, _parent)
        ancestor(_parent, _ancestor)
    end
    rules
end

forward = let
    rules = Ruleset()
    @rule (parents, rules) begin
        parent(_person, _parent)
    =>
        @posit ancestor(_person, _parent)
    end
    @rule (further_back, rules) begin
        parent(_person, _parent)
        ancestor(_parent, _ancestor)
    =>
        @posit ancestor(_person, _ancestor)
    end
    rules
end

ancestors_in(facts) = count(f -> f.predicate === :ancestor, facts)

"How many facts about ancestors backward rules prove to answer a question, how many rules run, and the answers."
function backward_work(rules, facts, person, ancestor = :_who)
    result = ask(question(:ancestor, person, ancestor), facts, rules; trace = false)
    return (; proved = ancestors_in(result.facts), result.steps, result.answers)
end

"The same for the forward rules, which don't know the question."
function forward_work(facts)
    inference = Inference()
    @inference inference begin
        activate(facts)
        activate(forward)
        start_inference()
    end
    return (; proved = ancestors_in([a.fact for a in values(inference.working_memory)]), steps = inference.cycle)
end

function check_ancestors(rules)
    problem = wrong_rules(rules, 2)
    isnothing(problem) || return problem
    length(rules.rules) == 1 && return unanswered("The first rule finds the parents. How do you find those who are further back?")
    people = facts_only(((:parent, c, p) for (c, p) in PARENTS)...)
    try
        found(person) = Set(a[:_who] for a in backward_work(rules, people, person).answers)
        for (person, right) in ((:emma, [:clara, :david, :ann, :carl, :ben, :fay, :gus]), (:clara, [:ann, :carl, :fay]), (:ben, [:gus]), (:gus, []))
            wrong, missed = setdiff(found(person), right), setdiff(right, found(person))
            isempty(wrong) || return not_yet("Your rules say that $(first(sort(collect(wrong)))) is an ancestor of $person. Which variable has to be the same in both patterns?")
            isempty(missed) || return not_yet("Your rules don't find $(first(sort(collect(missed)))) as an ancestor of $person. An ancestor of a **parent** is an ancestor, too, however far back.")
        end
        # Ten families of five: ten facts for each
        proved = backward_work(rules, village(10, 5), :f1_1).proved
        proved > 10 && return not_yet("The answers are right. But in a village of ten families, your rules prove $proved facts to answer a question about one person, and 10 are enough. Your rule asks for the ancestors of **anybody** first. Which pattern already knows something about `_person`?")
    catch error
        return failed(error)
    end
    correct("First from the person to the parents, and then the same question about each of them. So nobody asks about other families.")
end

# Exercise 4

function check_work(answer)
    answer isa NamedTuple && keys(answer) == (:forward, :backward) || return not_yet("Keep the form `(forward = …, backward = …)`.")
    all(ismissing, answer) && return unanswered("Replace each `missing` with a number.")
    any(ismissing, answer) && return not_yet("One number is still `missing`.")
    answer == (forward = 1400, backward = 28) && return correct("Forward, the village is the work. Backward, it's only the family of the person you ask about.")
    answer.forward == 28 && return not_yet("The forward rules don't know which family you are interested in.")
    answer.forward == 1400 || return not_yet("The forward rules find every ancestor of everybody: 28 for each family. How many families are there?")
    answer.backward == 1400 && return not_yet("The question is about one person. Does any rule ever ask about another family?")
    answer.backward == 7 && return not_yet("7 is the number of **answers**. But on the way, the rules also ask for the ancestors of the parent, and of the parent's parent. Everything that they prove becomes a fact.")
    answer.backward == 1 && return not_yet("There are more than that. The question about one person leads to the same question about the parent, and so on.")
    not_yet("The rules ask about the youngest person, then about the parent, and so on through the whole family. How many facts about ancestors does one family have?")
end

commas(n) = replace(string(n), r"(?<=\d)(?=(\d{3})+$)" => ",")

function show_work()
    rows = map((10, 50, 200)) do families
        facts = village(families, 8)
        "| $families | $(commas(forward_work(facts).proved)) | $(commas(backward_work(backward, facts, :f1_1).proved)) |\n"
    end
    Markdown.parse("| Families | Facts proved forward | Facts proved backward |\n|--:|--:|--:|\n" * join(rows))
end

"The same village, but the question is about everybody."
function show_everybody()
    facts = village(50, 8)
    all_forward, all_backward = forward_work(facts), backward_work(backward, facts, :_person)
    Markdown.parse("| | Facts proved | Rules run |\n|:--|--:|--:|\n| forward | $(commas(all_forward.proved)) | $(commas(all_forward.steps)) |\n| backward | $(commas(all_backward.proved)) | $(commas(all_backward.steps)) |\n")
end

# Exercise 5

const CHOICES = (smoke = :forward, visa = :backward, library = :forward, archive = :backward)

function check_choices(answer)
    answer isa NamedTuple && keys(answer) == keys(CHOICES) || return not_yet("Keep the form `(smoke = …, visa = …, library = …, archive = …)`.")
    all(ismissing, answer) && return unanswered("Replace each `missing` with `:forward` or `:backward`. Is there a question, or is there news?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(a -> a === :forward || a === :backward, answer) || return not_yet("Write `:forward` or `:backward`, with a colon.")
    answer.smoke === :backward && return not_yet("Nobody asks a smoke detector if it's burning. It gets a new measurement, and has to say something by itself.")
    answer.visa === :forward && return not_yet("Forward rules would work out the visa for every country and every kind of traveler. How many of those does this customer want to know?")
    answer.library === :backward && return not_yet("Here, all late books are wanted, and not just one. So what would a question save?")
    answer.archive === :forward && return not_yet("With a million people, how many pairs of relatives would forward rules find, before anybody has asked for two of them?")
    correct("News goes forward, and questions go backward.")
end

end
