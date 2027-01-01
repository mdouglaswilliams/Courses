"""
Checks the exercises of lesson 10, "Project: diagnose a reactor", and runs its rules on one case or on all of them. They
are here so that the notebook doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Markdown, Retiform

export check_diagnosis, check_reasons, check_cases, check_reason, check_repair,
       readings, show_case, show_steps, show_coverage, show_all, show_effect,
       diagnose, all_cases, run_all, with_rule

first_line(error) = first(split(sprint(showerror, error), '\n'))
failed(error) = not_yet("It stopped with an error:\n\n```\n$(first_line(error))\n```")
commas(n) = replace(string(n), r"(?<=\d)(?=(\d{3})+$)" => ",")

# Cases

"What the control room shows if nothing is wrong. The first three are levels, and the next four are changes."
const NORMAL = (containment_radiation = 50, feedwater_flow = 50, steam_flow = 50,
                containment_pressure = 0, pcs_pressure = 0, pcs_temperature = 0, sg_level = 0, hpis = :off)
const LEVELS = (:containment_radiation, :feedwater_flow, :steam_flow)
const CHANGES = (:containment_pressure, :pcs_pressure, :pcs_temperature, :sg_level)

"The readings of one case. Those that aren't named are normal."
readings(; changed...) = merge(NORMAL, values(changed))

"What is wrong with a case, in words, or nothing."
function wrong_case(case)
    case isa NamedTuple || return "Each case should be written as `readings(…)`."
    unknown = findfirst(!in(keys(NORMAL)), keys(case))
    isnothing(unknown) || return "There is no reading called `$(keys(case)[unknown])`. They are $(join(("`$k`" for k in keys(NORMAL)), ", ", " and "))."
    all(k -> case[k] isa Real, (LEVELS..., CHANGES...)) || return "All readings except `hpis` are numbers, such as `readings(sg_level = -10)`."
    case.hpis in (:on, :off) || return "`hpis` is either `:on` or `:off`, with a colon."
    return nothing
end

"The facts of a case, at the start of the program."
function case_facts(case)
    rules = Ruleset()
    named(name) = Symbol.(split(string(name), "_"))
    push!(rules.facts, Fact(:task, (goal = :classify,)))
    for name in LEVELS
        system, what = named(name)
        push!(rules.facts, Fact(:reading, (system = system, name = what, number = case[name], value = :unknown)))
    end
    for name in CHANGES
        system, what = named(name)
        push!(rules.facts, Fact(:reading, (system = system, name = what, change = case[name], trend = :unknown)))
    end
    push!(rules.facts, Fact(:reading, (system = :hpis, name = :status, value = case.hpis)))
    return rules
end

# Running

"The same rules in one ruleset. Each writes its name into `log` when it runs."
function watched(program, log)
    rules = Ruleset()
    for ruleset in program, r in ruleset.rules
        action = (arguments...) -> (push!(log, r.name); r.action(arguments...))
        push!(rules.rules, Retiform.Rule(r.name, rules, r.direction, r.pragmas, r.preconditions, action, r.priority, r.specificity, length(rules.rules) + 1))
    end
    return rules
end

"Run the program on each case, and return the accident and the rules that ran."
function run_all(program, cases)
    log = Symbol[]
    rules = watched(program, log)
    map(cases) do case
        empty!(log)
        inference = Inference()
        @inference inference begin
            activate(case_facts(case))
            activate(rules)
            start_inference(; iterations = 200)
        end
        facts = [a.fact for a in values(inference.working_memory)]
        accidents = [f.arguments[1] for f in facts if f.predicate === :accident]
        (; accident = isempty(accidents) ? :none : first(accidents), rules = copy(log), findings = [f.arguments for f in facts if f.predicate === :finding])
    end
end

diagnose(program, case) = only(run_all(program, [case]))

"Each level low, nominal and high, each change down, steady and up, and the pumps off and on."
all_cases() = vec([NamedTuple{keys(NORMAL)}(c) for c in
    Iterators.product((10, 50, 90), (10, 50, 90), (10, 50, 90), (-10, 0, 10), (-10, 0, 10), (-10, 0, 10), (-10, 0, 10), (:off, :on))])

"The program with another rule in the place of the one called `name`."
function with_rule(program, name, replacement)
    map(program) do ruleset
        rules = Ruleset()
        append!(rules.facts, ruleset.facts)
        for r in ruleset.rules
            push!(rules.rules, r.name === name ? only(replacement.rules) : r)
        end
        rules
    end
end

const RULES = [Symbol(:rule_, k) for k in 1:9]
times(results, rule) = count(r -> rule in r.rules, results)

# What the lesson shows

in_words(name) = replace(string(name), "_" => " ")

"A table of a case, as the control room shows it."
function show_case(; changed...)
    case = readings(; changed...)
    names = ("containment radiation" => :containment_radiation, "containment pressure" => :containment_pressure, "feedwater flow" => :feedwater_flow,
             "pcs pressure" => :pcs_pressure, "pcs temperature" => :pcs_temperature, "sg level" => :sg_level, "steam flow" => :steam_flow)
    signed(n) = n > 0 ? "+$n" : n < 0 ? "−$(-n)" : "0"
    rows = ["| $words | $(name in LEVELS ? case[name] : "") | $(name in CHANGES ? signed(case[name]) : "") |\n" for (words, name) in names]
    Markdown.parse("| Reading | Level | Change |\n|:--|--:|--:|\n" * join(rows) * "| hpis | $(case.hpis) | |\n")
end

"A fact of the program in a few words."
function fact_words(text)
    field(name) = (m = match(Regex("\\b$name=(\\w+)"), text)) === nothing ? nothing : in_words(m[1])
    startswith(text, "reading(") && return "$(field("system")) $(field("name")) $(something(field("trend"), field("value")))"
    startswith(text, "finding(") && return "**finding:** $(field("system")) $(field("problem"))"
    startswith(text, "accident(") && return "**accident:** $(in_words(text[10:end-1]))"
    return text
end

"The steps of the diagnosis of one case, without the facts about the task."
function show_steps(program; changed...)
    steps = run_rules(case_facts(readings(; changed...)), program...).steps
    steps = steps[findfirst(s -> s.rule == "classified", steps)+1:end]
    words(facts) = join((fact_words(f) for f in facts if !startswith(f, "task(")), ", ")
    rows = ["| `$(s.rule)` | $(words(s.because)) | $(words(s.so)) |\n" for s in steps]
    Markdown.parse("| Rule | Because of | It concludes |\n|:--|:--|:--|\n" * join(rows))
end

"Which of the nine rules run in some cases of the learner."
function show_coverage(program, cases)
    cases isa AbstractVector && !isempty(cases) && all(c -> isnothing(wrong_case(c)), cases) || return md"There are no cases to run yet."
    results = run_all(program, cases)
    rows = ["| $k | $(join(("`$r`" for r in r.rules if r in RULES), ", ")) | $(in_words(r.accident)) |\n" for (k, r) in enumerate(results)]
    missed = [r for r in RULES if times(results, r) == 0]
    Markdown.parse("| Case | Rules of the diagnosis | Accident |\n|--:|:--|:--|\n" * join(rows) * "\n" *
                   (isempty(missed) ? "Every rule has run." : "Not run so far: $(join(("`$r`" for r in missed), ", "))."))
end

"In how many of the cases each rule runs. `results` comes from `run_all`, as it takes a few seconds."
function show_all(results)
    rows = ["| `$r` | $(commas(times(results, r))) |\n" for r in RULES]
    Markdown.parse("| Rule | Cases in which it runs, of $(commas(length(results))) |\n|:--|--:|\n" * join(rows))
end

"The cases in which the repaired program says something else."
function show_effect(before, after)
    changes = [(b.accident, a.accident) for (b, a) in zip(before, after) if b.accident !== a.accident]
    kinds = sort(unique(changes); by = c -> -count(==(c), changes))
    rows = ["| $(in_words(b)) | $(in_words(a)) | $(commas(count(==((b, a)), changes))) |\n" for (b, a) in kinds]
    Markdown.parse("| Before | After | Cases |\n|:--|:--|--:|\n" * join(rows) * "| *the same as before* | | $(commas(length(before) - length(changes))) |\n")
end

# Exercise 1

function check_diagnosis(answer)
    answer isa NamedTuple && keys(answer) == (:rules, :accident) || return not_yet("Keep the form `(rules = […], accident = …)`.")
    all(ismissing, answer) && return unanswered("Write the numbers of the rules as a list, such as `[1, 8]`, and the accident with a colon, such as `:tube_rupture`.")
    any(ismissing, answer) && return not_yet("One of the two is still `missing`.")
    answer.rules isa AbstractVector && all(r -> r isa Integer && 1 <= r <= 9, answer.rules) || return not_yet("Write the rules as a list of numbers from 1 to 9, such as `[1, 8]`.")
    answer.accident in (:loss_of_feedwater, :loss_of_coolant, :tube_rupture, :steam_line_break, :unknown) || return not_yet("Write the accident as the rules do, with a colon, such as `:tube_rupture`.")
    1 in answer.rules && return not_yet("Rule 1 needs two things. The pressure is falling, but what about the pumps of the hpis?")
    2 in answer.rules && return not_yet("Rule 2 needs a rising temperature. A change of 2 still counts as steady.")
    (5 in answer.rules || 6 in answer.rules || answer.accident === :loss_of_feedwater) && return not_yet("Is the feedwater flow low? Only a number below 33 is.")
    3 in answer.rules || return not_yet("The level in the sg has changed by −8. Which rule looks at that?")
    (answer.accident === :steam_line_break && answer.rules == [3]) && return not_yet("The accident is right. But rule 3 only finds a problem. Which rule concludes the accident from it?")
    answer.rules == [9, 3] && return not_yet("These are the right rules. But one of them needs what the other one finds.")
    answer.rules == [3] && return not_yet("Rule 3 adds a finding. Which rules of the second group need it, and what else do they need?")
    answer.accident === :steam_line_break || return not_yet("Which accident does the last of your rules conclude?")
    answer.rules == [3, 9] || return not_yet("Not all of these rules can run. Check each of their patterns against the readings.")
    correct("The pressure is falling too, but without the pumps, no rule cares about it.")
end

# Exercise 2

const WHY = Set([:pcs_pressure, :hpis, :sg_level])

function check_reasons(answer)
    answer isa AbstractVector || return not_yet("Write a list, such as `[:steam_flow, :hpis]`.")
    isempty(answer) && return unanswered("Start with the accident in the last row of the table, and go back.")
    all(a -> a isa Symbol, answer) || return not_yet("Write each name with a colon, such as `[:steam_flow, :hpis]`.")
    unknown = findfirst(!in(keys(NORMAL)), answer)
    isnothing(unknown) || return not_yet("`$(answer[unknown])` isn't one of the readings. If it is a finding, which readings led to it?")
    :feedwater_flow in answer && return not_yet("The feedwater flow is low, and that looks bad. But did any of the rules in the table use it?")
    wrong = setdiff(answer, WHY)
    isempty(wrong) || return not_yet("None of the rules in the table used `$(first(wrong))`.")
    Set(answer) == WHY && return correct("The feedwater flow is low too. But it played no part in this conclusion, and an explanation should say so.")
    answer == [:sg_level] && return not_yet("That is the reading that `rule_8` used itself. But it also used a finding. Where does that come from?")
    :sg_level in answer || return not_yet("What did `rule_8` use, apart from the finding?")
    not_yet("The finding comes from `rule_1`, and that rule used two readings.")
end

# Exercise 3

function check_cases(program, cases)
    cases isa AbstractVector || return not_yet("Write a list of cases, such as `[readings(), readings(sg_level = -10)]`.")
    isempty(cases) && return not_yet("The list is empty.")
    length(cases) > 50 && return not_yet("You don't need that many. Fewer than ten are enough.")
    for (k, case) in enumerate(cases)
        problem = wrong_case(case)
        isnothing(problem) || return not_yet("Case $k: $problem")
    end
    cases == [NORMAL] && return unanswered("In this case, everything is normal. Add others that make the rules run.")
    results = run_all(program, cases)
    ran = [r for r in RULES if times(results, r) > 0]
    possible = setdiff(RULES, [:rule_4, :rule_7])
    missed = setdiff(possible, ran)
    isempty(missed) && return correct("Seven of the nine rules have run, in $(length(cases)) cases. If you couldn't make `rule_4` and `rule_7` run, it isn't your fault.")
    :rule_6 in missed && :rule_5 in ran && length(missed) == 1 && return not_yet("Only `rule_6` is missing. It concludes the same accident as `rule_5`, but from another finding.")
    not_yet("$(length(ran)) of the nine rules $(length(ran) == 1 ? "has" : "have") run. Next, try `$(first(missed))`: which readings does it need, perhaps through a finding? As the program stops at the first accident, use a new case.")
end

# Exercise 4

function check_reason(answer)
    answer isa NamedTuple && keys(answer) == (:broken, :reading, :waiting) || return not_yet("Keep the form `(broken = …, reading = …, waiting = …)`.")
    all(ismissing, answer) && return unanswered("Take the two rules with a 0 in the table, and ask about each of their patterns: what could make this true?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    answer.broken isa Symbol && answer.reading isa Symbol && answer.waiting isa Symbol || return not_yet("Write each name with a colon, such as `:rule_1` and `:steam_flow`.")
    (answer.broken, answer.waiting) == (:rule_7, :rule_4) && return not_yet("It's the other way round. Which of the two needs something that the other one adds?")
    answer.broken === :rule_4 || return not_yet("Look for the 0 in the table. One of those two rules only needs readings, and that is the broken one.")
    answer.waiting === :rule_7 || return not_yet("The waiting rule has a 0 in the table as well.")
    answer.reading === :containment_radiation && return not_yet("The radiation is a level, so it does get a `value`, and that can be `high`. What about the other pattern?")
    answer.reading === :containment_pressure || return not_yet("`rule_4` doesn't look at `$(answer.reading)`.")
    correct("The control room measures how the containment pressure **changes**. So it gets a `trend`, and never a `value`. And without `rule_4`, nobody adds the finding that `rule_7` is waiting for.")
end

# Exercise 5

function check_repair(program, rules)
    rules isa Ruleset || return not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    length(rules.rules) == 1 || return not_yet("There should be one rule in this cell: the new `rule_4`.")
    only(rules.rules).direction === :forward || return not_yet("This should be a forward rule, as the others are.")
    patterns(rule) = [p.match_pattern for p in rule.preconditions]
    patterns(only(rules.rules)) == patterns(only(r for s in program for r in s.rules if r.name === :rule_4)) &&
        return unanswered("The patterns are still those of the old rule. Which one can never match, and what should it say?")
    try
        repaired = with_rule(program, :rule_4, rules)
        result(; changed...) = diagnose(repaired, readings(; changed...))
        found(r) = (system = :containment, problem = :integrity) in [(system = f.system, problem = f.problem) for f in r.findings if f isa NamedTuple && issubset((:system, :problem), keys(f))]
        bad = result(containment_radiation = 90, containment_pressure = 10)
        runs = only(rules.rules).name in bad.rules
        runs || return not_yet("With a high radiation and a rising pressure, your rule still doesn't run. Which field does the pressure have, and which values can it get? The rules in part 2 say so.")
        found(bad) || return not_yet("Your rule runs, but it doesn't add the finding that `rule_7` is waiting for. Only the patterns have to change.")
        for (radiation, pressure, words) in ((90, 0, "the radiation is high, but the pressure is steady"), (90, -10, "the radiation is high, but the pressure is falling"),
                                             (50, 10, "the pressure is rising, but the radiation is nominal"), (10, 10, "the pressure is rising, but the radiation is low"))
            found(result(containment_radiation = radiation, containment_pressure = pressure)) &&
                return not_yet("Now the rule also runs when $words. That is a false alarm.")
        end
        coolant = result(containment_radiation = 90, containment_pressure = 10, pcs_pressure = -10, hpis = :on)
        coolant.accident === :loss_of_coolant || return not_yet("The finding is there, but there is still no loss of coolant. What does `rule_7` need?")
        result(containment_radiation = 90, containment_pressure = 10).accident === :unknown || return not_yet("Your rule should add a finding, and leave the accident to the other rules.")
    catch error
        return failed(error)
    end
    correct("`rule_4` runs when it should, and only then. And `rule_7` runs again too, without any change.")
end

end
