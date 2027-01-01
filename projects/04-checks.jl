"""
Checks the exercises of lesson 4, "A staffing policy as rules", and makes its tables. They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Markdown, Random, Retiform
import SoftwareDevelopmentModel as Model

export check_given, check_after, check_release, check_who, check_unfair,
       show_area, show_release, show_tie, show_promises, show_agreement, show_model_tie, release, broken_promises, agreement

failed(error) = not_yet("It stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")
number(x) = x isa Real && !(x isa Bool)

"The rule of exercise 3, for the parts of the lesson that come after it."
release = let
    rules = Ruleset()
    @rule (release, rules) begin
        _staff = staff(_given, _free)
        _project = project(_name, _importance, _wants, _has > _wants)
    =>
        n = _has - _wants
        @replace(_project, project(_name, _importance, _wants, _wants))
        @replace(_staff, staff($(_given - n), $(_free + n)))
    end
    rules
end

# What the lesson shows

"The projects among some facts, in the order of their names."
projects_in(facts) = sort!([(; name, importance, wants, has) for (name, importance, wants, has) in (f.arguments for f in facts if f.predicate === :project)]; by = p -> p.name)
staff_in(facts) = [Tuple(f.arguments) for f in facts if f.predicate === :staff]

"Who works where at the end of a run."
function show_area(result)
    rows = ["| `$(p.name)` | $(p.importance) | $(p.wants) | $(p.has) |\n" for p in projects_in(result.facts)]
    free = last(only(staff_in(result.facts)))
    Markdown.parse("| Project | Importance | Wants | Has |\n|:--|--:|--:|--:|\n" * join(rows) * "| *free* | | | $free |\n")
end

"What the learner's rule does, together with `others`. It can be wrong in any way, so this shows text, and not an error."
function show_release(rules, others...)
    rules isa Ruleset && !isempty(rules.rules) || return md"There is no rule to run yet."
    result = try
        run_rules(facts_only(BUSY..., (:request, :bank, 2, -2)), others..., rules; limit = 30)
    catch
        return md"The rules stopped with an error. The box above says more."
    end
    result.finished || return md"The rules were still busy after 30 steps. The box above says more."
    steps_table(result.steps)
end

const TIE = [(:staff, 0, 2), (:project, :web, 1, 2, 0), (:project, :shop, 1, 2, 0)]

"Who gets two free developers if two projects are equal, and `web` came first."
function show_tie(give)
    rows = map((:depth, :breadth)) do strategy
        who = only(p.name for p in projects_in(run_rules(facts_only(TIE...), give; strategy).facts) if p.has > 0)
        "| `:$strategy`$(strategy === :depth ? ", the usual one" : "") | `$who`, which came $(who === :web ? "first" : "last") |\n"
    end
    Markdown.parse("| Strategy of the engine | Who gets them |\n|:--|:--|\n" * join(rows))
end

"Four equal projects ask the model of the course for the only manager, one after the other. Each gives the manager back when it is done."
function model_tie()
    manager = Model.StaffManager(1)
    got = Symbol[]
    change(name, n) = append!(got, name for (name, staff) in Model.request_staffing!(manager, name, 1, n) if staff > 0)
    foreach(name -> change(name, 1), (:A, :B, :C, :D))
    for k in 1:3
        change(got[k], -1)
    end
    return got
end
show_model_tie() = Markdown.parse("> " * join(model_tie(), ", then "))

# Trying a policy with many requests

const RUNS, REQUESTS = 200, 15

"""
Send random requests to an area with six people, and call `look(projects, given, free, request)` after each one. The
same number gives the same wishes. A project comes, changes what it wants, and goes.
"""
function try_policy(look, policy, run)
    rng = Xoshiro(run)
    inference = Inference()
    @inference inference begin
        foreach(activate, policy)
        @posit staff(0, 6)
        importances = Dict{Symbol,Int}()
        has = Dict{Symbol,Int}()
        for _ in 1:REQUESTS
            name = rand(rng, (:A, :B, :C, :D, :E))
            wants, goes = rand(rng, 1:4), rand(rng) < 0.4
            change = if haskey(importances, name)
                goes ? -has[name] : wants - has[name]
            else
                importances[name] = rand(rng, 0:2)
                wants
            end
            importance = importances[name]
            @posit request($name, $importance, $change)
            start_inference(; iterations = 200)
            facts = [a.fact for a in values(inference.working_memory)]
            projects = projects_in(facts)
            given, free = only(staff_in(facts))
            look(projects, given, free, (name, importance, change))
            has = Dict(p.name => p.has for p in projects)
            filter!(pair -> haskey(has, first(pair)), importances)
        end
    end
end

unfair(projects) = any(a.has < a.wants && b.importance < a.importance && b.has > 0 for a in projects, b in projects)

const PROMISES = [
    "Nobody gets lost" => (projects, given, free) -> given + free == 6 && given == sum(p -> p.has, projects; init = 0),
    "No project has more people than it wants" => (projects, given, free) -> all(p -> p.has <= p.wants, projects),
    "Nobody is free while a project waits" => (projects, given, free) -> free == 0 || all(p -> p.has >= p.wants, projects),
    "No project waits while a less important one has people" => (projects, given, free) -> !unfair(projects),
]

"In how many runs each promise was broken at least once."
function broken_promises(policy)
    counts = zeros(Int, length(PROMISES))
    for run in 1:RUNS
        broken = falses(length(PROMISES))
        try_policy(policy, run) do projects, given, free, _
            for (k, (_, kept)) in enumerate(PROMISES)
                kept(projects, given, free) || (broken[k] = true)
            end
        end
        counts .+= broken
    end
    return counts
end

"A table of the promises, for pairs `name => policy`."
function show_promises(policies...)
    counts = [broken_promises(policy) for (_, policy) in policies]
    cell(n) = n == 0 ? "kept" : "**broken** in $n"
    rows = ["| $promise | $(join((cell(c[k]) for c in counts), " | ")) |\n" for (k, (promise, _)) in enumerate(PROMISES)]
    Markdown.parse("| In $RUNS runs | $(join(first.(policies), " | ")) |\n|:--|$(":--|"^length(policies))\n" * join(rows))
end

"After how many requests our rules and those of the model have given the same people to the same projects, and the number of requests."
function agreement(policy)
    same = all_requests = 0
    for run in 1:RUNS
        manager = Model.StaffManager(6)
        try_policy(policy, run) do projects, given, free, (name, importance, change)
            Model.request_staffing!(manager, name, importance, change)
            theirs = sort!([Tuple(a.fact.arguments) for a in values(manager.inference.working_memory) if a.fact.predicate === :development]; by = first)
            all_requests += 1
            same += theirs == Tuple.(projects) && Tuple(Model.staffing(manager)) == (given, free)
        end
    end
    return same, all_requests
end

function show_agreement(policy)
    same, all_requests = agreement(policy)
    Markdown.parse("> After **$(replace(string(same), r"(?<=\d)(?=(\d{3})+$)" => ","))** of $(replace(string(all_requests), r"(?<=\d)(?=(\d{3})+$)" => ",")) requests, both have the same people on the same projects.")
end

# Exercise 1

function check_given(answer)
    answer isa NamedTuple && keys(answer) == (:web, :shop, :bank) || return not_yet("Keep the form `(web = …, shop = …, bank = …)`.")
    all(ismissing, answer) && return unanswered("All three are waiting. For which of them is there no other project that should go first?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(number, answer) || return not_yet("Write three numbers.")
    Tuple(answer) == (1, 1, 2) && return correct("The bank is first, then the shop, and `web` gets the one who is left. It wants the most people of all, but it is the least important.")
    sum(answer) > 4 && return not_yet("That is $(sum(answer)) people, and the area has only 4.")
    sum(answer) < 4 && return not_yet("Somebody is still free, and a project is waiting. So the rule runs again.")
    answer.web > 1 && return not_yet("`web` wants the most, but the size only counts between projects that are **equally** important.")
    answer.shop > 1 && return not_yet("The shop wants only one person.")
    not_yet("Who is the most important? If there are two, which of them wants more? That one gets all it wants, and then the rule looks again.")
end

# Exercise 2

function check_after(answer)
    answer isa NamedTuple && keys(answer) == (:web, :shop, :bank) || return not_yet("Keep the form `(web = …, shop = …, bank = …)`.")
    all(ismissing, answer) && return unanswered("Nobody is free, so the rule `take` is ready. From whom does it take first?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(number, answer) || return not_yet("Write three numbers.")
    Tuple(answer) == (0, 1, 4) && return correct("First `web` loses all three, as it wants more than the shop. That isn't enough, so the rule runs again, and the shop loses one.")
    sum(answer) == 5 || return not_yet("That is $(sum(answer)) people. But the area has 5, and all of them work.")
    answer.bank < 4 && return not_yet("The bank is critical, and the others are routine. So it gets all that it wants.")
    Tuple(answer) == (1, 0, 4) && return not_yet("Two projects are equally unimportant. Which of them has to give first, the one that wants more or the one that wants less?")
    not_yet("The bank wants 4. The rule takes as many as it can from **one** project, and only then goes on to the next.")
end

# Exercise 3

const BUSY = [(:staff, 3, 0), (:project, :bank, 2, 2, 2), (:project, :web, 0, 3, 1)]

function check_release(rules, others...)
    rules isa Ruleset || return not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    isempty(rules.rules) && return unanswered("There is no rule yet. Write it in the place of the comment. It needs two patterns: the staff, and a project that has more than it wants.")
    result = try
        run_rules(facts_only((:staff, 3, 0), (:project, :web, 0, 3, 3), (:request, :web, 0, -1)), first(others), rules; limit = 50)
    catch error
        return failed(error)
    end
    test = "A project has 3 people, and now wants only 2. "
    projects, staff = projects_in(result.facts), staff_in(result.facts)
    length(projects) == 1 || return not_yet(test * "With your rule, there are $(length(projects)) facts about it in the end. Use `@replace`, which removes the old one and adds the new one.")
    length(staff) == 1 || return not_yet(test * "With your rule, there are $(length(staff)) facts about the staff in the end. Use `@replace`, which removes the old one and adds the new one.")
    result.finished || return not_yet(test * "Your rule runs again and again. After it, the project should have what it wants. And if it already has that, the rule shouldn't be ready: use `>`, and not `>=`.")
    (; wants, has) = only(projects)
    given, free = only(staff)
    (wants, has, given, free) == (2, 3, 3, 0) && return not_yet(test * "Your rule doesn't run. When is there something to give back? Compare what the project **has** with what it **wants**.")
    wants == 2 || return not_yet(test * "Your rule changes what it wants to $wants. It should only change what it **has**.")
    has == 2 || return not_yet(test * "With your rule, it has $has people in the end.")
    (given, free) == (3, 0) && return not_yet(test * "Your rule takes one away from it, but the area doesn't know. Change the fact about the staff as well.")
    given + free == 3 || return not_yet(test * "One of them should be free. With your rule, $given are given and $free are free, which makes $(given + free). But there are 3 people.")
    (given, free) == (2, 1) || return not_yet(test * "One of them should be free. With your rule, it is `staff($given, $free)`. How many are too many?")
    more = try
        run_rules(facts_only(BUSY..., (:request, :bank, 2, -2)), others..., rules; limit = 50)
    catch error
        return failed(error)
    end
    more.finished && [(p.name, p.has) for p in projects_in(more.facts)] == [(:web, 3)] && staff_in(more.facts) == [(3, 0)] ||
        return not_yet("It is right if one person is too many. But the bank has 2 and wants 0, and then it goes wrong. The number is `_has - _wants`.")
    correct("The bank gives two people back, and `web`, which was waiting, gets them at once. Your rule doesn't know about that. It only says that they are free.")
end

# Exercise 4

const WHO = (one = :first, two = :second, three = :nobody_knows)

function check_who(answer)
    answer isa NamedTuple && keys(answer) == keys(WHO) || return not_yet("Keep the form `(one = …, two = …, three = …)`.")
    all(ismissing, answer) && return unanswered("Read the rules `give` and `take` again. What do they say if two projects are equally important?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(a -> a in (:first, :second, :nobody_knows), answer) || return not_yet("Write `:first`, `:second` or `:nobody_knows`, with a colon.")
    answer.one === WHO.one || return not_yet("In case one, nobody is free, so only `take` could help the second project. Does it take from a project that is **equally** important?")
    answer.two === WHO.two || return not_yet("In case two, both are waiting, and people are free. What does `give` compare if the importance is the same?")
    answer.three === WHO.three || return not_yet("In case three, is there anything in the rule `give` that is different for the two projects?")
    correct("In case three, both are ready, and the policy doesn't say who goes first. Somebody still has to decide, and that is the engine.")
end

# Exercise 5

function check_unfair(f)
    f isa Function || return not_yet("Keep `my_unfair` a function.")
    p(name, importance, wants, has) = (; name, importance, wants, has)
    cases = [
        [p(:web, 0, 3, 3), p(:bank, 2, 2, 0)] => (true, "the bank is critical and waits, and `web` is routine and has 3 people"),
        [p(:web, 0, 3, 1), p(:bank, 2, 2, 2)] => (false, "`web` waits, but the other project is **more** important"),
        [p(:web, 0, 3, 0), p(:bank, 2, 2, 1)] => (false, "the bank waits, but `web` has nobody to give"),
        [p(:web, 1, 3, 3), p(:bank, 1, 2, 0)] => (false, "the bank waits, but both are equally important"),
        [p(:web, 0, 3, 3), p(:bank, 2, 2, 2)] => (false, "nobody waits"),
        [p(:bank, 2, 2, 1), p(:shop, 1, 1, 1), p(:web, 0, 3, 0)] => (true, "the bank waits, and the shop is less important and has somebody"),
        [] => (false, "there are no projects"),
    ]
    found = try
        [Base.invokelatest(f, projects) for (projects, _) in cases]
    catch error
        return failed(error)
    end
    all(ismissing, found) && return unanswered("You need two projects, `a` and `b`: one that waits, and one that has people.")
    all(x -> x isa Bool, found) || return not_yet("The function should always return `true` or `false`.")
    for (answer, (_, (right, why))) in zip(found, cases)
        answer == right || return not_yet("Here it should be `$right`, and yours is `$answer`: $why.")
    end
    correct("You have written down what the policy promises, without saying how it is done. So this test also works for any other policy.")
end

end
