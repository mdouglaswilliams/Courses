"""
Checks the exercises of lesson 6, "Which rule runs next?", and plays Fizz Buzz. They are here so that the
notebook doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Markdown, Random, Retiform

export check_ready, check_visits, check_counts, check_priorities, check_exact,
       show_game, show_agenda, show_strategies, show_folders, show_visits, show_all_run, show_low_stop,
       play, ready, visits

const STRATEGIES = (:depth, :breadth, :order, :complexity, :simplicity, :random)
const LAST = 20

first_line(error) = first(split(sprint(showerror, error), '\n'))
failed(error) = not_yet("It stopped with an error:\n\n```\n$(first_line(error))\n```")

# The game

"The rule that ends the game."
stop = let
    rules = Ruleset()
    @rule (stop, rules, priority = 100) begin
        _turn = turn(_n > 20)
    =>
        retract(_turn)
    end
    rules
end

"The same rule, for the third common mistake."
low_stop = let
    rules = Ruleset()
    @rule (stop, rules, priority = -1) begin
        _turn = turn(_n > 20)
    =>
        retract(_turn)
    end
    rules
end

"What is said at each number."
right_word(n) = n % 15 == 0 ? "fizzbuzz" : n % 3 == 0 ? "fizz" : n % 5 == 0 ? "buzz" : string(n)

"Play the game, and return the pairs `number => word` in the order in which they were said, and if it ended."
function play(rules; strategy = :depth, last_rule = stop, limit = 100)
    result = run_rules(facts_only((:turn, 1)), rules, last_rule; strategy, limit)
    said = Pair{Int,String}[]
    for step in result.steps, fact in step.so
        m = match(r"^said\((\d+), (\w+)\)$", fact)
        m === nothing || push!(said, parse(Int, m[1]) => String(m[2]))
    end
    return (; said, result.finished)
end

"The rules that are ready at a number, the oldest first, and the one that runs."
function ready(rules, n; strategy = :depth)
    result = run_rules(facts_only((:turn, n)), rules; strategy, limit = 1)
    names = Symbol[]
    for line in result.trace
        startswith(line, r"--- \d+:") && break
        m = match(r"^==> (\w+)\(", line)
        m === nothing || push!(names, Symbol(m[1]))
    end
    return names, isempty(result.steps) ? nothing : Symbol(first(result.steps).rule)
end

"What is wrong with what was said, or nothing."
function wrong_word((; said, finished))
    for n in 1:LAST
        words = [w for (k, w) in said if k == n]
        isempty(words) && return "nobody says anything at $n"
        words == [right_word(n)] || return "at $n, the rules say `$(join(words, " "))`, and not `$(right_word(n))`"
    end
    finished || return "the game doesn't end"
    return nothing
end

"Each strategy with what goes wrong, or nothing. `:random` gets several tries, always the same ones."
function wrong_words(rules)
    Random.seed!(6)
    return [s => something((wrong_word(play(rules; strategy = s)) for _ in 1:(s === :random ? 5 : 1))..., Some(nothing)) for s in STRATEGIES]
end

# What the lesson shows. The learner's rules can be wrong in any way, so these show text, and not an error

guarded(show, rules) =
    if !(rules isa Ruleset)
        md"There are no rules to run yet."
    else
        try
            show()
        catch
            md"The rules stopped with an error. The box above says more."
        end
    end

spoken(said) = isempty(said) ? "(nothing)" : join(last.(said), " ")

show_game(rules; strategy = :depth) = guarded(rules) do
    Markdown.parse("> " * spoken(play(rules; strategy).said))
end

show_agenda(rules, numbers) = guarded(rules) do
    rows = map(numbers) do n
        names, runs = ready(rules, n)
        "| `turn($n)` | $(isempty(names) ? "nobody" : join(("`$name`" for name in names), ", ")) | $(isnothing(runs) ? "" : "`$runs`") |\n"
    end
    Markdown.parse("| Fact | Ready, the oldest first | Runs |\n|:--|:--|:--|\n" * join(rows))
end

show_strategies(rules) = guarded(rules) do
    wrong = Dict(wrong_words(rules))
    Random.seed!(6)
    rows = map(STRATEGIES) do s
        "| `:$s` | $(isnothing(wrong[s]) ? "right" : "**wrong**") | $(spoken(play(rules; strategy = s).said)) |\n"
    end
    Markdown.parse("| Strategy | | What they say |\n|:--|:--|:--|\n" * join(rows))
end

show_all_run(rules) = steps_table(run_rules(facts_only((:turn, 15)), rules).steps)

"The game of the third mistake, with exact rules, so that nothing else is wrong."
function show_low_stop()
    said = play(exact; last_rule = low_stop, limit = 1000).said
    Markdown.parse("After **1000** steps, the rules are at number **$(first(last(said)))**, and still counting.")
end

exact = let
    rules = Ruleset()
    @rule (number, rules) begin
        _turn = turn(_n:(_n % 3 != 0 && _n % 5 != 0))
    =>
        @posit said(_n, _n)
        @replace(_turn, turn($(_n + 1)))
    end
    @rule (fizz, rules) begin
        _turn = turn(_n:(_n % 3 == 0 && _n % 5 != 0))
    =>
        @posit said(_n, fizz)
        @replace(_turn, turn($(_n + 1)))
    end
    @rule (buzz, rules) begin
        _turn = turn(_n:(_n % 5 == 0 && _n % 3 != 0))
    =>
        @posit said(_n, buzz)
        @replace(_turn, turn($(_n + 1)))
    end
    @rule (fizzbuzz, rules) begin
        _turn = turn(_n:(_n % 3 == 0 && _n % 5 == 0))
    =>
        @posit said(_n, fizzbuzz)
        @replace(_turn, turn($(_n + 1)))
    end
    rules
end

# The folders

const INSIDE = [(:music, :home), (:work, :home), (:jazz, :music), (:rock, :music), (:letters, :work), (:taxes, :work)]
const PLACES = [(:home, 0.5, 1), (:music, 0.22, 2), (:work, 0.78, 2), (:jazz, 0.08, 3), (:rock, 0.36, 3), (:letters, 0.64, 3), (:taxes, 0.92, 3)]
const FOLDERS = first.(PLACES)

visit = let
    rules = Ruleset()
    @rule (visit, rules) begin
        visited(_folder)
        inside(_other, _folder)
    =>
        @posit visited(_other)
    end
    rules
end

"The folders in the order in which the rule visits them."
function visits(strategy)
    result = run_rules(facts_only(((:inside, a, b) for (a, b) in INSIDE)..., (:visited, :home)), visit; strategy)
    return [:home; [Symbol(match(r"\((\w+)\)", only(s.so))[1]) for s in result.steps]]
end

function folders_chart(label, words)
    tree_chart([(label(f), x, row) for (f, x, row) in PLACES], [(label(b), label(a)) for (a, b) in INSIDE]; words)
end

show_folders() = folders_chart(string, "A tree of folders. In home are music and work. In music are jazz and rock. In work are letters and taxes.")

function show_visits(strategy)
    order = visits(strategy)
    folders_chart(f -> "$(findfirst(==(f), order)). $f", "The folders are visited in this order: $(join(order, ", ")).")
end

# Exercise 1

const GAME_RULES = [:number, :fizz, :buzz, :fizzbuzz]

"What is wrong with the form of a list of names, or nothing."
function wrong_names(answer, names, example)
    answer isa AbstractVector || return not_yet("Write a list, such as `$example`.")
    all(a -> a isa Symbol, answer) || return not_yet("Write each name with a colon, such as `$example`.")
    unknown = findfirst(!in(names), answer)
    isnothing(unknown) || return not_yet("There is no `$(answer[unknown])` here.")
    allunique(answer) || return not_yet("One of the names is there twice.")
    return nothing
end

function check_ready(answer)
    problem = wrong_names(answer, GAME_RULES, "[:number, :fizz]")
    isnothing(problem) || return problem
    answer == [:number] && return unanswered("`number` takes any number, so it is ready. Which others match `turn(15)`?")
    Set(answer) == Set(GAME_RULES) && return correct("All four are ready, and only one of them is what we want.")
    :number in answer || return not_yet("`number` has no constraint. So it is ready for any number, even if we don't want it.")
    :fizz in answer || return not_yet("What is `15 % 3`? The rule `fizz` only looks at that.")
    :buzz in answer || return not_yet("What is `15 % 5`? The rule `buzz` only looks at that.")
    not_yet("15 can be divided by 3 and by 5. Which rule asks for both?")
end

# Exercise 2

function check_visits(answer)
    problem = wrong_names(answer, FOLDERS, "[:home, :music]")
    isnothing(problem) || return problem
    right = visits(:breadth)
    answer == right && return correct("Level by level, as in a queue at a shop.")
    answer == [:home] && return unanswered("`home` is the start. Which two folders are ready now, and which of them is older?")
    (isempty(answer) || first(answer) !== :home) && return not_yet("Start with `:home`.")
    answer == visits(:depth) && return not_yet("This is the order of `:depth`. With `:breadth`, the one that has been waiting longest goes first.")
    k = findfirst(i -> i > length(answer) || answer[i] !== right[i], eachindex(right))
    k > length(answer) && return not_yet("Right so far. Go on, until all seven folders are there.")
    k == 2 && return not_yet("After `home`, `music` and `work` are ready. Of the two, the left one was ready first.")
    k == 3 && return not_yet("After `music`, its two folders become ready. But `work` has been waiting longer.")
    not_yet("The first $(k - 1) are right. Then, of those that are ready, which has been waiting longest?")
end

# Exercise 3

function check_counts(answer)
    answer isa NamedTuple && keys(answer) == (:fizz, :fizzbuzz) || return not_yet("Keep the form `(fizz = …, fizzbuzz = …)`.")
    all(ismissing, answer) && return unanswered("Replace each `missing` with a number.")
    any(ismissing, answer) && return not_yet("One number is still `missing`.")
    all(a -> a isa Real, answer) || return not_yet("Both should be numbers.")
    answer.fizz == 4 && answer.fizzbuzz == 4 && return correct("For the engine, the two ask for the same. It doesn't see that 15 is much rarer than 3.")
    answer.fizz == 4 && answer.fizzbuzz == 6 && return not_yet("6 is the count of the old `fizzbuzz`, with its two comparisons and `&&`. Count the new one.")
    wrong = answer.fizz == 4 ? :fizzbuzz : :fizz
    given = answer[wrong]
    given == 5 && return not_yet("Did you count the `%` in `$wrong`? Only comparisons, `&&` and `||` count.")
    given == 3 && return not_yet("`$wrong` has everything that `number` has, and a comparison as well.")
    given == 2 && return not_yet("Don't forget the variables of `$wrong`. `_turn` is one, too.")
    not_yet("The count for `$wrong` isn't right. How many patterns, different variables and comparisons does it have?")
end

# Exercises 4 and 5

"What is wrong with the rules before they run, or nothing."
function wrong_rules(rules)
    rules isa Ruleset || return not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    names = [r.name for r in rules.rules]
    lost = findfirst(!in(names), GAME_RULES)
    isnothing(lost) || return not_yet("The rule `$(GAME_RULES[lost])` is gone. All four are needed.")
    length(names) == 4 || return not_yet("The four rules are enough.")
    return nothing
end

"The first strategy that goes wrong, with what it says, or nothing."
function first_wrong(rules)
    results = wrong_words(rules)
    k = findfirst(((_, wrong),) -> !isnothing(wrong), results)
    return isnothing(k) ? nothing : results[k]
end

function check_priorities(rules)
    problem = wrong_rules(rules)
    isnothing(problem) || return problem
    priority = Dict(r.name => r.priority for r in rules.rules)
    try
        bad = first_wrong(rules)
        if all(iszero, values(priority))
            isnothing(bad) && return not_yet("It works, but without priorities. That is exercise 5. Here, leave the patterns as they were.")
            return unanswered("Write `priority = …` after `rules` in the first line of a rule.")
        end
        # What was ready before should be ready still
        at15, _ = ready(rules, 15)
        length(at15) == 4 || return not_yet("Leave the patterns as they were, and change only the priorities. At 15, all four rules should be ready.")
        maximum(values(priority)) >= 100 && return not_yet("`stop` has priority 100, and must go before all of the others. Take smaller numbers.")
        if !isnothing(bad)
            strategy, wrong = bad
            hint = priority[:number] >= min(priority[:fizz], priority[:buzz]) ? "`number` is always ready. So which rules have to go before it?" :
                   priority[:fizzbuzz] <= max(priority[:fizz], priority[:buzz]) ? "At 15, `fizz` and `buzz` are ready as well. Which rule has to go before them?" :
                   "The order of the priorities is right. Is the rest of each rule as it was?"
            return not_yet("With `:$strategy`, $wrong. $hint")
        end
        return correct("Now the order is a part of the rules. It doesn't matter any more who wrote them in which order, or which strategy is used.")
    catch error
        return failed(error)
    end
end

function check_exact(rules)
    problem = wrong_rules(rules)
    isnothing(problem) || return problem
    all(r -> iszero(r.priority), rules.rules) || return not_yet("This time without priorities.")
    try
        who = [n => first(ready(rules, n)) for n in 1:30]
        # Nothing has been changed yet
        all(((n, names),) -> length(names) == 1 + 2(n % 15 == 0) + (n % 3 == 0 || n % 5 == 0), who) &&
            return unanswered("At the moment, `number` is ready for every number. When should it be silent?")
        for (n, names) in who
            right = Symbol(n % 15 == 0 || n % 3 == 0 || n % 5 == 0 ? right_word(n) : "number")
            isempty(names) && return not_yet("At $n, no rule is ready, so the game stops. It should be `$right`.")
            right in names || return not_yet("At $n, `$(names[1])` is ready, and `$right` isn't.")
            length(names) == 1 || return not_yet("At $n, $(length(names)) rules are ready: $(join(("`$name`" for name in names), ", ", " and ")). Only `$right` should be.")
        end
        bad = first_wrong(rules)
        isnothing(bad) || return not_yet("The right rules are ready. But with `:$(bad[1])`, $(bad[2]). Is the rest of each rule as it was?")
        return correct("One rule for each number. With nothing to choose, no strategy can get it wrong.")
    catch error
        return failed(error)
    end
end

end
