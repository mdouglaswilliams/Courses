"""
Checks the exercises of lesson 5, "Joining the two engines", and makes its tables. The rules of lesson 4 are here as well.
They are here so that the notebook doesn't give the answers away.
"""
module Checks

using ..Tools
using Logging, Markdown, Random, Retiform
import SoftwareDevelopmentModel as Model

export check_order, check_changes, check_ask, check_area, check_pause,
       make_policy, policy, who_has, changes, activity_plan, random_company, model_late,
       show_changes, show_projects, show_area_test, show_agreement, show_offices

"The error inside the ones that Julia and EventLoom wrap it in."
function cause(error)
    while true
        if error isa TaskFailedException
            error = error.task.exception
        elseif error isa CompositeException
            error = first(error.exceptions)
        elseif hasproperty(error, :exception) && error.exception isa Exception
            error = error.exception
        else
            return error
        end
    end
end

failed(error, what) = not_yet("$what stopped with an error:\n\n```\n$(first(split(sprint(showerror, cause(error)), '\n')))\n```")
rounded(x) = (r = round(x; digits = 1); isinteger(r) ? string(Int(r)) : string(r))

# The policy

"""
The rules of lesson 4. Each time a rule changes the people of a project, it calls `call(name, people)` at the end. In
lesson 4, and in most of this one, that does nothing.
"""
function make_policy(call = (name, people) -> nothing)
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
    @rule (give, rules) begin
        _staff = staff(_given, _free > 0)
        _project = project(_name, _importance, _wants, _has < _wants)
        no(project(_, _importance_2,
                   _wants_2:(_importance_2 > _importance || (_importance_2 == _importance && _wants_2 > _wants)),
                   _has_2 < _wants_2))
    =>
        n = Int(min(_wants - _has, _free))
        @replace(_project, project(_name, _importance, _wants, $(_has + n)))
        @replace(_staff, staff($(_given + n), $(_free - n)))
        call(_name, _has + n)
    end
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
        call(_name_2, _has_2 - n)
        call(_name, _has + n)
    end
    @rule (release, rules) begin
        _staff = staff(_given, _free)
        _project = project(_name, _importance, _wants, _has > _wants)
    =>
        n = _has - _wants
        @replace(_project, project(_name, _importance, _wants, _wants))
        @replace(_staff, staff($(_given - n), $(_free + n)))
        call(_name, _wants)
    end
    return rules
end

"The rules of lesson 4."
policy = make_policy()

facts_of(office) = [a.fact for a in values(office.working_memory)]

"How many people each project has, by the facts of an office."
who_has(office) = Dict{Symbol,Any}(f.arguments[1] => f.arguments[4] for f in facts_of(office) if f.predicate === :project)

"""
The projects whose people have changed, as pairs `name => people`. Those who lose somebody come first. A project that is
gone has nobody.
"""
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
application(name, criticality, thousands = 10) = Model.Project(name, Model.PROJECT_TYPES[1], Model.PROJECT_SIZES[3], 1000 * thousands, criticality)
activity_plan(thousands) = plan_of(application(:P, 1, thousands))

"The random projects of a company, each with its start, and the same ones for the model."
function random_projects(run, n = 20)
    rng = Xoshiro(run)
    time = 0.0
    return map(1:n) do i
        project = Model.random_project(rng, Symbol("P", i))
        start = time
        time += rand(rng, Model.INTERARRIVAL_TIME)
        start => project
    end
end
random_company(run) = [(; name = p.name, importance = p.category.ordinal, start, plan = plan_of(p)) for (start, p) in random_projects(run)]

const COMPANY = (managers = 20, developers = 100, testers = 50)

"How many days late each project of a random company is in the model of lesson 1."
function model_late(run)
    (; projects) = Model.simulate([:project_management => COMPANY.managers, :development => COMPANY.developers, :testing => COMPANY.testers]) do develop
        foreach(((start, p),) -> develop(p; at = start), random_projects(run))
    end
    return Dict(p.name => p.cum_delay for p in projects)
end

"How many days late each project is, over all of its activities."
late(log) = (d = Dict{Symbol,Float64}(); foreach(l -> d[l.project] = get(d, l.project, 0.0) + l.ended - l.started - l.days, log); d)

# What the lesson shows

const PAIRS = "Write pairs, such as `:web => 1`."
pairs_text(list) = isempty(list) ? "nothing" : join(("`:$(first(p)) => $(last(p))`" for p in list), ", ")

"What two projects did: when their planning was done, when everything was done, and how late they are."
function show_projects(log)
    isempty(log) && return md"> No project has finished anything."
    names = unique(l.project for l in sort(log; by = l -> l.started))
    rows = map(names) do name
        mine = [l for l in log if l.project === name]
        "| `$name` | $(rounded(first(mine).started)) | $(rounded(first(mine).ended)) | $(length(mine) == 5 ? rounded(last(mine).ended) : "never") | $(length(mine) == 5 ? rounded(late(log)[name]) : "") |\n"
    end
    Markdown.parse("| Project | Starts | Planning done | All done | Days late |\n|:--|--:|--:|--:|--:|\n" * join(rows))
end

"The two projects of lesson 1 with the learner's area. It can be wrong in any way, so this shows text, and not an error."
function show_area_test(area, run_company, projects)
    log = try
        Base.invokelatest(run_company, projects, (managers = 1, developers = Inf, testers = Inf); area)
    catch
        return md"> The run stopped with an error. The box above says more."
    end
    show_projects(log)
end

function show_agreement(run_company, runs)
    mean(d) = sum(values(d)) / length(d)
    rows = map(runs) do run
        ours, model = late(Base.invokelatest(run_company, random_company(run), COMPANY)), model_late(run)
        same = count(name -> isapprox(get(ours, name, NaN), model[name]; atol = 1e-6), keys(model))
        "| $run | $(rounded(mean(ours))) | $(rounded(mean(model))) | $same of $(length(model)) |\n"
    end
    Markdown.parse("| Company | Our mean delay, in days | The model's | Projects with the same delay |\n|--:|--:|--:|--:|\n" * join(rows))
end

"The facts in the two offices of part 6, without Retiform's warnings."
function show_offices(two_offices; kw...)
    managers, developers = with_logger(() -> Base.invokelatest(two_offices; kw...), NullLogger())
    code(office) = join(sort!(["`$(replace(string(f), ' ' => '\u00a0'))`" for f in facts_of(office)]), ", ")
    Markdown.parse("| Office | Its facts in the end |\n|:--|:--|\n| Managers | $(code(managers)) |\n| Developers | $(code(developers)) |\n")
end

# Exercise 1

const ORDER = [:C, :F, :A, :E, :D, :B]

function check_order(answer)
    answer isa AbstractVector && length(answer) == 6 || return not_yet("Keep `my_order` a list of six letters.")
    isequal(answer, [:C, missing, missing, missing, missing, missing]) && return unanswered("The first one is there. Who has to do something next: the area, the rules, or the website?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(a -> a in ORDER, answer) || return not_yet("Write the letters from `:A` to `:F`, with a colon.")
    allunique(answer) || return not_yet("One of the letters is there twice.")
    answer == ORDER && return correct("The simulation asks, the rules decide, and the simulation tells everybody. While the rules decide, no time passes.")
    at(letter) = findfirst(==(letter), answer)
    at(:C) == 1 || return not_yet("It all begins with the bank's request. Nobody else knows yet that there is something to do.")
    at(:F) < at(:A) || return not_yet("The rules only know facts. What has to happen before they can do anything about the request?")
    at(:A) < at(:E) || return not_yet("The area can only see what has changed when the rules are done.")
    at(:E) < at(:D) || return not_yet("How does the area know to whom it has to send a message?")
    not_yet("The website doesn't know anything until somebody tells it.")
end

# Exercise 2

const CHANGE_CASES = [
    (Dict(:web => 3), Dict(:web => 1, :bank => 2)) => "The bank takes two developers from the website",
    (Dict(:web => 1, :bank => 2), Dict(:web => 1, :bank => 2)) => "Nothing has changed",
    (Dict(:web => 1, :bank => 2), Dict(:web => 3)) => "The bank is done, and its fact is gone",
    (Dict{Symbol,Int}(), Dict(:web => 0)) => "A new project waits, and gets nobody",
    (Dict(:web => 2, :shop => 1), Dict(:web => 2, :shop => 3)) => "The shop gets two more",
]

function check_changes(f)
    f isa Function || return not_yet("Keep `my_changes` a function.")
    for ((before, after), what) in CHANGE_CASES
        found = try
            Base.invokelatest(f, copy(before), copy(after))
        catch error
            cause(error) isa KeyError && return not_yet("$what, and your function stops with an error: it looks for a project that isn't in the table. `get(table, name, 0)` gives you 0 then.")
            return failed(error, "Your function")
        end
        ismissing(found) && return unanswered("Go through the names of all projects. For which of them is the number another one than before?")
        found isa Union{AbstractVector,AbstractDict,Tuple} && all(p -> p isa Pair, found) || return not_yet("The function should return a list of pairs. $PAIRS")
        right = changes(before, after)
        Set(Pair{Any,Any}.(first.(collect(found)), last.(collect(found)))) == Set(Pair{Any,Any}.(first.(right), last.(right))) && length(found) == length(right) && continue
        test = "$what. It should be $(pairs_text(right)), and yours is $(pairs_text(collect(found))). "
        missed = setdiff(first.(right), first.(collect(found)))
        :bank in missed && !haskey(after, :bank) && return not_yet(test * "The bank isn't in `after` any more. But it still has to hear that its people are gone.")
        :bank in missed && return not_yet(test * "The bank wasn't there before. So its name is only in `after`.")
        length(found) > length(right) && return not_yet(test * "Those whose number is the same don't need a message.")
        return not_yet(test * "The message says how many people a project has **now**.")
    end
    correct("The rules didn't have to keep a list. It is enough to compare who has whom before and after.")
end

# Exercise 3

function check_ask(f, new_office)
    f isa Function || return not_yet("Keep `my_ask` a function.")
    office = Base.invokelatest(new_office, 3)
    @inference office begin
        @posit project(web, 0, 3, 3)
        retract(only(a for a in values(office.working_memory) if a.fact.predicate === :staff))
        @posit staff(3, 0)
    end
    found, problem = try
        Base.invokelatest(f, office, :bank, 2, 2), nothing
    catch error
        nothing, error
    end
    names = [f.arguments[1] for f in facts_of(office) if f.predicate in (:request, :project)]
    words = !isnothing(problem) && cause(problem) isa MethodError && any(a -> a isa Symbol, cause(problem).args)
    (words || :name in names) && return not_yet("There is a fact about a project that is called `name`. Inside `@posit`, a word stands for itself. Write `\$name` for the **value** of a variable, and the same for the others.")
    isnothing(problem) || occursin("urrent inference", sprint(showerror, cause(problem))) &&
        return not_yet("The engine doesn't know whose facts you mean. Put your lines between `@inference office begin` and `end`.")
    isnothing(problem) || return failed(problem, "Your function")
    any(f -> f.predicate === :request, facts_of(office)) && return not_yet("The request is among the facts, but no rule has read it. Start the engine with `start_inference()`, **inside** the block.")
    who_has(office) == Dict(:web => 3) && isempty(found) && return unanswered("Nothing happens in the office yet. It needs a new fact, and then the rules have to run.")
    who_has(office) == Dict(:web => 1, :bank => 2) || return not_yet("The bank asks for 2 developers, and there are 3, who work for the website. Afterwards, the office should have $(pairs_text([:web => 1, :bank => 2])), and yours has $(pairs_text(collect(who_has(office)))).")
    found == [:web => 1, :bank => 2] || return not_yet("The rules have decided, but your function doesn't return what has changed. Leave the last line as it was.")
    correct("The office has the facts of this area, and the rules have changed them. Now the area knows whom to call.")
end

# Exercise 4

function check_area(area, run_company, projects)
    area isa Function || return not_yet("Keep `my_area` a process.")
    log = try
        Base.invokelatest(run_company, projects, (managers = 1, developers = Inf, testers = Inf); area)
    catch error
        return failed(error, "The run")
    end
    if isempty(log)
        alone = Base.invokelatest(run_company, projects[1:1], (managers = 1, developers = Inf, testers = Inf); area)
        isempty(alone) || return not_yet("A project alone gets its manager. But with two projects, both wait for ever. On day 5, the list `changed` has **two** pairs, and both projects have to hear about it.")
    end
    isempty(log) && return unanswered("The rules have decided, but nobody is told. So both projects wait for ever. Send `staff(n)` to each project in the list `changed`.")
    right = Dict(:web => 83.47, :bank => 51.16)
    found = late(log)
    done = all(name -> count(l -> l.project === name, log) == 5, keys(right))
    done && all(name -> isapprox(found[name], right[name]; atol = 0.01), keys(right)) &&
        return correct("The bank gets the only manager on day 5, and the website waits. That is the company of lesson 1, and you have built it.")
    done || return not_yet("Some projects are never done. Does **every** project in the list `changed` get its message? One that gives its people back also waits for one.")
    not_yet("The website should be 83 days late, and the bank 51. With your area, it is $(rounded(found[:web])) and $(rounded(found[:bank])). Who is told, and which number?")
end

# Exercise 5

const PAUSE = (before = :right, inside = :mixed_up, after = :right)

function check_pause(answer)
    answer isa NamedTuple && keys(answer) == keys(PAUSE) || return not_yet("Keep the form `(before = …, inside = …, after = …)`.")
    all(ismissing, answer) && return unanswered("When does an office have to be the current one? From the new fact until the last rule is done.")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(a -> a in (:right, :mixed_up), answer) || return not_yet("Write `:right` or `:mixed_up`, with a colon.")
    answer.inside === :mixed_up || return not_yet("You have just seen what happens if a rule waits.")
    answer.before === :right || return not_yet("Before the rules start, nobody has opened an office yet. So is there anything that another area could mix up?")
    answer.after === :right || return not_yet("When the messages go out, the rules are done, and the office is closed. What they have decided is in the list `changed`.")
    correct("Time may pass before the rules run, and after it. But between the first rule and the last one, the clock has to stand still.")
end

end
