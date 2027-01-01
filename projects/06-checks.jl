"""
Checks the exercises of lesson 6, "Project: change the policy", and makes its tables. The rules of lesson 4 are here as
well. They are here so that the notebook doesn't give the answers away.
"""
module Checks

using ..Tools
using Markdown, Random, Retiform
import SoftwareDevelopmentModel as Model

export check_case, check_give, check_interval, check_findings, check_report,
       largest_first, smallest_first, nobody_taken, with_give, who_has, changes, random_company, one_activity,
       show_give, show_today, show_runs, show_policies, show_sizes, mean_delays, some_of

first_line(error) = first(split(sprint(showerror, error), '\n'))
failed(error, what = "Your function") = not_yet("$what stopped with an error:\n\n```\n$(first_line(error))\n```")
number(x) = x isa Real && !(x isa Bool)
commas(n) = replace(string(n), r"(?<=\d)(?=(\d{3})+$)" => ",")
"A number of days, with a proper minus sign."
days(x) = (r = round(Int, x); (r < 0 ? "−" : "") * commas(abs(r)))
average(list) = sum(list) / length(list)
deviation(list) = (m = average(list); sqrt(sum(x -> (x - m)^2, list) / (length(list) - 1)))
middle(list) = (s = sort(list); n = length(s); (s[cld(n, 2)] + s[cld(n + 1, 2)]) / 2)

# The policies

requests = let
    rules = Ruleset()
    @rule (new_project, rules) begin
        _request = request(_name, _importance, _change)
        no(project(_name, __))
    =>
        retract(_request)
        @posit project(_name, _importance, _change, 0)
    end
    @rule (known_project, rules) begin
        _request = request(_name, _, _change)
        _project = project(_name, _importance, _, _has)
    =>
        retract(_request)
        @replace(_project, project(_name, _importance, $(_has + _change), _has))
    end
    @rule (finished, rules) begin
        _project = project(_, _, 0, 0)
    =>
        retract(_project)
    end
    rules
end

"The rule `give`. `first_of(a, b)` says if a project that wants `a` people goes before an equally important one that wants `b`."
function make_give(first_of)
    rules = Ruleset()
    @rule (give, rules) begin
        _staff = staff(_given, _free > 0)
        _project = project(_name, _importance, _wants, _has < _wants)
        no(project(_, _importance_2,
                   _wants_2:(_importance_2 > _importance || (_importance_2 == _importance && first_of(_wants_2, _wants))),
                   _has_2 < _wants_2))
    =>
        n = min(_wants - _has, _free)
        @replace(_project, project(_name, _importance, _wants, $(_has + n)))
        @replace(_staff, staff($(_given + n), $(_free - n)))
    end
    return rules
end

take = let
    rules = Ruleset()
    @rule (take, rules) begin
        staff(_, 0)
        _to = project(_name, _importance, _wants, _has < _wants)
        _from = project(_name_2, _importance_2 < _importance, _wants_2, _has_2 > 0)
        no(project(_, _importance_3,
                   _wants_3:(_importance_3 < _importance_2 || (_importance_3 == _importance_2 && _wants_3 > _wants_2)),
                   _has_3 > 0))
    =>
        n = min(_wants - _has, _has_2)
        @replace(_to, project(_name, _importance, _wants, $(_has + n)))
        @replace(_from, project(_name_2, _importance_2, _wants_2, $(_has_2 - n)))
    end
    rules
end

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

"The policy of today, with another rule `give`."
with_give(rule) = (requests, rule, take, release)
"The policy of today, which is that of lesson 4."
largest_first = (requests, make_give(>), take, release)
"Among equally important projects, the one that wants the fewest people goes first."
smallest_first = (requests, make_give(<), take, release)
"The idea of the deputy: nobody is taken from a project."
nobody_taken = (requests, make_give(>), release)

facts_of(office) = [a.fact for a in values(office.working_memory)]
who_has(office) = Dict{Symbol,Any}(f.arguments[1] => f.arguments[4] for f in facts_of(office) if f.predicate === :project)
"The projects whose people have changed, as in lesson 5."
function changes(before, after)
    now(name) = get(after, name, 0)
    was(name) = get(before, name, 0)
    names = sort!([name for name in union(keys(before), keys(after)) if now(name) != was(name)]; by = name -> (now(name) - was(name), name))
    return Pair{Symbol,Any}[name => now(name) for name in names]
end

# Projects

const NAMES = (planning_and_requirements = "Planning", architectural_design = "Architecture", detailed_design = "Detailed design", coding_and_unit_test = "Coding", system_test = "System test")
const AREAS = (project_management = "managers", development = "developers", testing = "testers")

"The activities of a project, as in lesson 3."
function plan_of(project)
    map(collect(Model.ACTIVITIES)) do a
        people, busy = Model.activity_staffing(a, project)
        (; name = NAMES[a.name], area = AREAS[a.area], work = Model.DAYS_PER_MONTH * Model.programmer_months(a, project) / busy,
           days = Model.DAYS_PER_MONTH * Model.development_time(a, project), people)
    end
end

"A project with one activity, for small cases by hand."
one_activity(name, start, people, days; importance = 1) =
    (; name, importance, start, plan = [(; name = "Work", area = "developers", work = people * days, days, people)])

"The 20 random projects of a company."
function random_company(run)
    rng = Xoshiro(run)
    time = 0.0
    return map(1:20) do i
        project = Model.random_project(rng, Symbol("P", i))
        start = time
        time += rand(rng, Model.INTERARRIVAL_TIME)
        (; project.name, importance = project.category.ordinal, start, plan = plan_of(project))
    end
end

# Results: for each company, a list of its projects with their importance, their work and the days they are late

"The mean delay of the projects in each company. `which` chooses projects, and a company without any is left out."
mean_delays(results, which = p -> true) = [average([p.late for p in company if which(p)]) for company in results if any(which, company)]
some_of(results, n) = results[1:n]
critical(p) = p.importance == 2

function interval(old, new)
    d = new .- old
    margin = 1.96 * deviation(d) / sqrt(length(d))
    return average(d) - margin, average(d) + margin
end
"The interval that you get if you forget which results belong together."
function separate_interval(old, new)
    d = average(new) - average(old)
    margin = 1.96 * sqrt(deviation(old)^2 / length(old) + deviation(new)^2 / length(new))
    return d - margin, d + margin
end
range_text((low, high)) = "$(days(low)) to $(days(high))"

# What the lesson shows

"How many people each project gets from a rule `give`, if some are free."
function decide(rule, free, projects...)
    office = Inference()
    @inference office begin
        activate(rule)
        @posit staff(0, $free)
        for (name, importance, wants) in projects
            @posit project($name, $importance, $wants, 0)
        end
        start_inference(; iterations = 50)
    end
    return who_has(office)
end

"The learner's rule can be wrong in any way, so this shows text, and not an error."
function show_give(rule)
    cases = ["Two equal projects, 4 people free" => (4, (:small, 1, 2), (:big, 1, 5)), "`small` is routine, and `big` is critical, 4 people free" => (4, (:small, 0, 2), (:big, 2, 5))]
    rows = map(cases) do (what, case)
        found = try
            decide(rule, case...)
        catch
            return "| $what | ? | ? |\n"
        end
        "| $what | $(get(found, :small, "?")) | $(get(found, :big, "?")) |\n"
    end
    Markdown.parse("| | `small` wants 2, and gets | `big` wants 5, and gets |\n|:--|--:|--:|\n" * join(rows))
end

function show_today(results)
    all_projects = reduce(vcat, results)
    rows = map(["All projects" => p -> true, "Routine" => p -> p.importance == 0, "Important" => p -> p.importance == 1, "Critical" => critical]) do (name, which)
        late = [p.late for p in all_projects if which(p)]
        "| $name | $(commas(length(late))) | $(days(average(late))) | $(days(middle(late))) | $(round(Int, 100 * count(>(100), late) / length(late)))% |\n"
    end
    Markdown.parse("| Days late | Projects | Mean | Half are over | Over 100 days |\n|:--|--:|--:|--:|--:|\n" * join(rows))
end

"The intervals for more and more companies, with the pairs and without them."
function show_runs(old, new)
    rows = map((10, 20, 50, 100, 200)) do n
        a, b = mean_delays(some_of(old, n)), mean_delays(some_of(new, n))
        "| $n | $(days(average(b .- a))) | $(range_text(interval(a, b))) | $(range_text(separate_interval(a, b))) |\n"
    end
    Markdown.parse("| Companies | Mean change | Interval | Without the pairs |\n|--:|--:|:--|:--|\n" * join(rows))
end

function show_policies(old, policies...)
    rows = map(policies) do (name, new)
        before = some_of(old, length(new))
        a, b = mean_delays(before), mean_delays(new)
        c, d = mean_delays(before, critical), mean_delays(new, critical)
        "| $name | $(range_text(interval(a, b))) | $(range_text(interval(c, d))) | $(count(b .< a .- 0.5)) | $(count(b .> a .+ 0.5)) |\n"
    end
    Markdown.parse("| Policy | All projects | Critical projects | Better | Worse |\n|:--|:--|:--|--:|--:|\n" * join(rows))
end

"The projects in groups, by their work: for each group its name, and the delays with both policies."
function size_groups(old, new)
    pairs = sort!([(p.work, p.late, q.late) for (a, b) in zip(old, new) for (p, q) in zip(a, b)])
    n = length(pairs)
    cuts = [0, 0.5, 0.8, 0.95, 1]
    names = ["The smaller half", "The next 30%", "The next 15%", "The largest 5%"]
    return [name => pairs[round(Int, low * n)+1:round(Int, high * n)] for (name, low, high) in zip(names, cuts, cuts[2:end])]
end

function show_sizes(old, new)
    rows = map(size_groups(old, new)) do (name, group)
        "| $name | $(days(average([a for (_, a, _) in group]))) | $(days(average([b for (_, _, b) in group]))) | $(round(Int, 100 * count(((_, a, b),) -> b < a - 0.5, group) / length(group)))% | $(round(Int, 100 * count(((_, a, b),) -> b > a + 0.5, group) / length(group)))% |\n"
    end
    Markdown.parse("| Projects, by work | Mean, largest first | Mean, smallest first | Less late | Later |\n|:--|--:|--:|--:|--:|\n" * join(rows))
end

# Exercise 1

function check_case(answer)
    answer isa NamedTuple && keys(answer) == (:largest_first, :smallest_first) || return not_yet("Keep the form `(largest_first = …, smallest_first = …)`.")
    all(ismissing, answer) && return unanswered("Largest first: `big` gets all ten. When are they free again?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(number, answer) || return not_yet("Write two numbers of days.")
    Tuple(answer) == (100, 4) && return correct("One of them has to wait in any case. But it costs `small` 100 days, and `big` only 4. Nobody works more or less than before.")
    answer.largest_first == 120 && return not_yet("On day 120, `small` is done. But by how many days is it **late**? Without waiting, it would be done on day 20.")
    answer.largest_first == 100 || return not_yet("Largest first: `big` keeps all ten for 100 days. `small` can't start before that.")
    answer.smallest_first == 20 && return not_yet("`big` doesn't wait for 20 days. It works with the other eight.")
    answer.smallest_first == 104 && return not_yet("On day 104, `big` is done. By how many days is it late?")
    answer.smallest_first == 25 && return not_yet("`big` has only eight people for 20 days. Then `small` is done, and `big` gets the other two.")
    not_yet("Smallest first: for 20 days, `big` has 8 people. So 160 of its 1,000 person-days are done. After that, it has all ten.")
end

# Exercise 2

function check_give(rule)
    rule isa Ruleset || return not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    length(rule.rules) == 1 || return not_yet("There should be one rule, `give`.")
    equal, level, few = try
        decide(rule, 4, (:small, 1, 2), (:big, 1, 5)), decide(rule, 4, (:small, 0, 2), (:big, 2, 5)), decide(rule, 4, (:big, 0, 5), (:small, 2, 2))
    catch error
        return failed(error, "Your rule")
    end
    level == Dict(:small => 0, :big => 4) || return not_yet("A critical project wants 5 people, and a routine one wants 2. Four are free. The critical one should get all of them, and with your rule it gets $(get(level, :big, 0)). The size should only count between projects that are **equally** important.")
    few == Dict(:big => 2, :small => 2) || return not_yet("A critical project wants 2 people, and a routine one wants 5. Four are free. The critical one should be first. Change only the part about the size.")
    equal == Dict(:small => 0, :big => 4) && return unanswered("This is the rule of today. Of two equal projects, `big` gets everybody. Which comparison decides that?")
    equal == Dict(:small => 2, :big => 2) || return not_yet("Two projects are equal. One wants 2 people, the other one 5, and four are free. They should get 2 and 2, and with your rule it is $(get(equal, :small, 0)) and $(get(equal, :big, 0)).")
    correct("One sign, and it is another policy. Nothing else in the model has to change, neither the projects nor the areas.")
end

# Exercise 3

function check_interval(f)
    f isa Function || return not_yet("Keep `my_interval` a function.")
    old, new = [100.0, 20.0, 400.0, 60.0], [70.0, 15.0, 340.0, 50.0]
    found = try
        Base.invokelatest(f, copy(old), copy(new))
    catch error
        return failed(error)
    end
    ismissing(found) && return unanswered("First find the difference for each company, with `new .- old`. Then go on as in lesson 8 of the first course.")
    found isa Union{Tuple,AbstractVector} && length(found) == 2 && all(number, found) || return not_yet("The function should return two numbers, the low end and the high end.")
    near(a, b) = all(isapprox.(Tuple(a), b; atol = 0.02))
    right = interval(old, new)
    test = "For the old delays 100, 20, 400, 60 and the new ones 70, 15, 340, 50, it should be $(round.(right; digits = 1)), and yours is $(round.(Tuple(found); digits = 1)). "
    near(found, right) && return correct("In each pair, both policies had the same projects, which came on the same days. So what is left is the difference between the policies.")
    near(found, reverse(right)) && return not_yet("These are the right numbers, but the low end should come first.")
    near(found, .-reverse(right)) && return not_yet(test * "You have taken `old .- new`. Then a shorter delay is a number above 0. Take `new .- old`, so that below 0 means better.")
    near(found, separate_interval(old, new)) && return not_yet(test * "You have forgotten which numbers belong together. First find the **difference** for each company.")
    d = new .- old
    near(found, (average(d) - 1.96 * deviation(d), average(d) + 1.96 * deviation(d))) && return not_yet(test * "The more companies, the smaller the margin. Divide by `sqrt(length(…))`.")
    near(found, (average(d) - 1.96 * deviation(d) / length(d), average(d) + 1.96 * deviation(d) / length(d))) && return not_yet(test * "Divide by the **square root** of the number of companies.")
    not_yet(test * "The mean of the differences is −26.25, and the margin is 1.96 × their deviation ÷ √4.")
end

# Exercise 4

const FINDINGS = (smallest_all = :better, smallest_critical = :same, nobody_critical = :worse, nobody_first_100 = :cannot_tell)

function check_findings(answer)
    answer isa NamedTuple && keys(answer) == keys(FINDINGS) || return not_yet("Keep the form of the four answers.")
    all(ismissing, answer) && return unanswered("Look at the intervals in the table. Is 0 inside or outside?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(a -> a in (:better, :worse, :same, :cannot_tell), answer) || return not_yet("Write `:better`, `:worse`, `:same` or `:cannot_tell`, with a colon.")
    answer.smallest_all === :better || return not_yet("Smallest first, all projects: the whole interval is below 0. What does that say about the delay?")
    answer.smallest_critical === :same || return not_yet("Smallest first, critical projects: the interval has 0 in it. But it is also very **narrow**. Could there be a difference of 50 days?")
    answer.nobody_critical === :worse || return not_yet("Nobody is taken, critical projects: the whole interval is above 0. What does that say about the delay?")
    answer.nobody_first_100 in (:better, :worse) && return not_yet("Nobody is taken, 100 companies: 0 is inside the interval. So the true change could be above or below 0.")
    answer.nobody_first_100 === :same && return not_yet("Nobody is taken, 100 companies: 0 is inside. But the interval is hundreds of days **wide**. Do you know that it's the same, or don't you know?")
    correct("*The same* and *I can't tell* are different answers. In both cases, 0 is inside the interval. Its width makes the difference.")
end

# Exercise 5

const REPORT = [:A, :C, :E]

function check_report(answer)
    answer isa Union{Tuple,AbstractVector} || return not_yet("Keep `my_report` a list of three letters.")
    answer = collect(Any, answer)
    all(ismissing, answer) && return unanswered("For each sentence, ask: in which table did I see that?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(a -> a in (:A, :B, :C, :D, :E, :F, :G), answer) || return not_yet("Write letters from `:A` to `:G`, with a colon.")
    :B in answer && return not_yet("**B** isn't true. Look at the largest projects in the last table.")
    :D in answer && return not_yet("**D** is about the real company. You have only seen the model, and it leaves a lot out.")
    :F in answer && return not_yet("**F** isn't true. Look at the critical projects if nobody is taken.")
    :G in answer && return not_yet("**G** isn't true. Some of the companies were worse off.")
    length(unique(answer)) == 3 && length(answer) == 3 || return not_yet("Choose three different sentences.")
    correct("What changes, who pays for it, and what you don't know. With these three, somebody can decide.")
end

end
