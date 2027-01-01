"""
Checks the exercises of lesson 3, "A project as a process", and makes its tables and its chart. They are here so that
the notebook doesn't give the answers away.
"""
module Checks

using ..Tools
using Markdown
import SoftwareDevelopmentModel as Model

export check_planning, check_done, check_activity, check_requests, check_learning,
       activity_plan, model_late, show_plan, show_people, show_activity, show_log, show_agreement, show_joining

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
number(x) = x isa Real && !(x isa Bool)
same(a, b) = isapprox(a, b; atol = 1e-6)

const NAMES = (planning_and_requirements = "Planning", architectural_design = "Architecture", detailed_design = "Detailed design", coding_and_unit_test = "Coding", system_test = "System test")
const AREAS = (project_management = "managers", development = "developers", testing = "testers")

model_project(thousands, type) =
    Model.Project(:P, only(t for t in Model.PROJECT_TYPES if t.name === type), Model.PROJECT_SIZES[3], round(Int, 1000 * thousands), 1)

"""
The activities of a project: for each one its name, its area, the work in person-days, the planned days, and the people
that the project asks for. If the model rounds up, they are a little less than fully busy, and the work includes that time.
"""
function activity_plan(thousands, type = :applications)
    project = model_project(thousands, type)
    map(collect(Model.ACTIVITIES)) do a
        people, busy = Model.activity_staffing(a, project)
        (; name = NAMES[a.name], area = AREAS[a.area], work = Model.DAYS_PER_MONTH * Model.programmer_months(a, project) / busy,
           days = Model.DAYS_PER_MONTH * Model.development_time(a, project), people)
    end
end

"How many days late the model of the course is with one project."
function model_late(thousands, type = :applications; developers = Inf)
    (; projects) = Model.simulate([:project_management => Inf, :development => developers, :testing => Inf]) do develop
        develop(model_project(thousands, type))
    end
    only(projects).cum_delay
end

# What the lesson shows

function show_plan()
    rows = ["| $(a.name) | $(a.area) | $(round(Int, a.work)) | $(round(Int, a.days)) |\n" for a in activity_plan(10)]
    Markdown.parse("| Activity | Who does it | Work, in person-days | Planned days |\n|:--|:--|--:|--:|\n" * join(rows))
end

function show_people()
    rows = ["| $(a.name) | $(a.area) | $(round(a.work / a.days; digits = 1)) | $(a.people) |\n" for a in activity_plan(10)]
    Markdown.parse("| Activity | Who does it | Needed to be on time | The project asks for |\n|:--|:--|--:|--:|\n" * join(rows))
end

"The day on which an activity is done for two plans. The learner's process can be wrong in any way, so this shows text, and not an error."
function show_activity(activity, run_activity)
    rows = map(["Four people, all the time" => ALONE, "The changes of exercise 2" => CHANGES, "Nobody from day 20 to day 30" => PAUSE]) do (what, plan)
        day = try
            Base.invokelatest(run_activity, activity, 240, plan)
        catch
            missing
        end
        "| $what | $(ismissing(day) ? "?" : isnan(day) ? "never" : rounded(day)) |\n"
    end
    Markdown.parse("| Who works on it | Done on day |\n|:--|--:|\n" * join(rows))
end

"What a project did, activity by activity."
function show_log(log, plan)
    rows = ["| $(l.name) | $(rounded(l.started)) | $(rounded(l.ended)) | $(rounded(a.days)) | $(rounded(l.ended - l.started - a.days)) |\n" for (l, a) in zip(log, plan)]
    late = sum(l.ended - l.started - a.days for (l, a) in zip(log, plan))
    Markdown.parse("| Activity | Starts on day | Ends on day | Planned days | Days late |\n|:--|--:|--:|--:|--:|\n" * join(rows) * "| **Project** | | | | **$(rounded(late))** |\n")
end

const CASES = [(10, :applications, Inf), (10, :applications, 2), (4, :systems, Inf), (40, :utility, 6), (200, :systems, 30)]

function show_agreement(late)
    kinds = (applications = "Application", utility = "Utility", systems = "System software")
    rows = map(CASES) do (k, type, developers)
        "| $(kinds[type]) | $k,000 | $(isinf(developers) ? "any" : developers) | $(rounded(Base.invokelatest(late, k, type, developers))) | $(rounded(model_late(k, type; developers))) |\n"
    end
    Markdown.parse("| Project | Lines | Staff | Ours | Model |\n|:--|--:|--:|--:|--:|\n" * join(rows))
end

"The extra work, in person-days, when a team of `old` people becomes one of `new`, and each newcomer costs `days`."
extra_work(old, new, days) = days * max(0, new - old)

"When an activity for four people is done if four more join, by the day on which they do."
function show_joining(run_learning, cost)
    days = 0:5:55
    done = [Base.invokelatest(run_learning, extra_work, 240, [0 => 4, day => 8], cost) for day in days]
    line_chart(["Four more people join" => (days, done), "Nobody joins" => (days, fill(60, length(days)))]; x = "The day on which they join", y = "Done on day")
end

# Exercise 1

function check_planning(answer)
    answer isa NamedTuple && keys(answer) == (:people, :days) || return not_yet("Keep the form `(people = …, days = …)`.")
    all(ismissing, answer) && return unanswered("How many people would the planning need to be done on time? And would all of them be busy enough?")
    any(ismissing, answer) && return not_yet("One of the two is still `missing`.")
    all(number, answer) || return not_yet("Write two numbers.")
    planning = first(activity_plan(10))
    isinteger(answer.people) || return not_yet("A project can only ask for whole people.")
    answer.people == 2 && return not_yet("Two managers could do 46 person-days in 23 days, but there are only 32. So they would be busy 71% of the time.")
    answer.people == 1 || return not_yet("Divide the work by the planned days. That is how many people it takes to be on time. Then round, and look at the rule again.")
    abs(answer.days - planning.work) <= 0.8 && return correct("One manager needs 32 days for a plan of 23. So the project is about 10 days late before anybody has written a line, and nobody has done anything wrong.")
    abs(answer.days - planning.days) <= 0.8 && return not_yet("One manager is right. But 23 days is what was planned. How long does one person need for 32 person-days?")
    not_yet("One manager is right. How long does one person need for 32 person-days?")
end

# Exercise 2

function check_done(answer)
    ismissing(answer) && return unanswered("How many person-days are done by day 20? How many are left?")
    number(answer) || return not_yet("Write the number of a day.")
    answer == 70 && return correct("You went from one change to the next, and kept an account of the work that is left. The process will do the same.")
    answer == 60 && return not_yet("That is the day if nobody leaves and nobody joins.")
    answer == 100 && return not_yet("With two people, it would be done on day 100. But on day 50, three more join.")
    answer == 20 && return not_yet("That is how long the last part takes. On which day does it begin?")
    answer == 98 && return not_yet("You start again with 240 person-days on day 50. How many of them are already done?")
    not_yet("By day 20, 4 × 20 = 80 person-days are done, and 160 are left. From day 20 to day 50, two people work. What is left then, for five?")
end

# Exercise 3

const ALONE = [0 => 4]
const CHANGES = [0 => 4, 20 => 2, 50 => 5]
const PAUSE = [0 => 4, 20 => 0, 30 => 4]

function check_activity(activity, run_activity)
    activity isa Function || return not_yet("Keep `my_activity` a process.")
    alone, changes, pause = try
        [Base.invokelatest(run_activity, activity, 240, plan) for plan in (ALONE, CHANGES, PAUSE)]
    catch error
        return failed(error, "Your process")
    end
    same(alone, 60) && same(changes, 70) && same(pause, 70) &&
        return correct("It hears every change while it works, and its account of the work is always right. That is the heart of the model of this course.")
    isnan(alone) && return not_yet("The activity is never done, as nobody works on it. What should happen to `people` when the message `staff(new)` comes?")
    same(alone, 60) || return not_yet("With four people all the time, it should be done on day 60, and with your process it is day $(rounded(alone)).")
    test = "With four people, it is done on day 60, as it should be. But with the changes of exercise 2, it should be day 70, and yours is $(isnan(changes) ? "never done" : "day $(rounded(changes))"). "
    same(changes, 98) && return not_yet(test * "It forgets what was done before each change. Take that off `left`.")
    same(changes, 60) && return not_yet(test * "You take the new number first, so the past is counted with the **new** people. Change the order.")
    same(changes, 62) && return not_yet(test * "On day 50, you count the days from the start again. When did the last change happen?")
    not_yet(test * "Since the last change, `people` have worked for `current_time() - since` days.")
end

# Exercise 4

const REQUESTS = [2, 1, 0, -3]

function check_requests(answer)
    answer isa Union{Tuple,AbstractVector} && length(answer) == 4 || return not_yet("Keep `my_requests` a list of four numbers.")
    answer = collect(Any, answer)
    isequal(answer, [2, missing, missing, missing]) && return unanswered("The first one is there. When the architecture is done, the project has two developers. How many **more** does the detailed design need?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(number, answer) || return not_yet("Write four numbers.")
    answer == REQUESTS && return correct("If you add them up, you get 0: whoever comes also goes.")
    answer[1] == 2 || return not_yet("The first one was right: the project has nobody, and needs two.")
    answer[2] == 3 && return not_yet("Three is what the detailed design needs. But two developers are already there.")
    answer[2] == 1 || return not_yet("The project has two developers after the architecture, and needs three for the detailed design.")
    answer[3] == 3 && return not_yet("The coding needs three developers. But they are already there.")
    answer[3] == 0 || return not_yet("After the detailed design, the project has three developers. The coding needs three.")
    answer[4] == 3 && return not_yet("Nearly. But the project gives them back, so what is the sign?")
    answer[4] == 2 && return not_yet("The system test needs two people, but they are testers, from another area. What does the project say to the **developers'** area?")
    answer[4] == -1 && return not_yet("The system test needs two people, but they are testers, from another area. So how many developers can go?")
    not_yet("The first three are right. After the coding, the project doesn't need developers any more.")
end

# Exercise 5

function check_learning(f)
    f isa Function || return not_yet("Keep `my_learning` a function.")
    cases = [(4, 8, 10), (4, 2, 10), (3, 3, 10), (2, 3, 15)]
    found = try
        [Base.invokelatest(f, case...) for case in cases]
    catch error
        return failed(error, "Your function")
    end
    all(ismissing, found) && return unanswered("How many people are new? Each of them costs `days` person-days.")
    all(number, found) || return not_yet("The function should always return a number.")
    right = [extra_work(case...) for case in cases]
    all(same.(found, right)) && return correct("People who leave cost nothing here. In reality, they take with them what they know.")
    same(found[1], 80) && return not_yet("From 4 to 8 people, only four are new. The others know the project.")
    same(found[1], 40) || return not_yet("From 4 to 8 people, with 10 days each, it should be 40 person-days, and yours is $(rounded(found[1])).")
    found[2] < 0 && return not_yet("If two people **leave**, your extra work is $(rounded(found[2])), as if the work got less. Nobody is new, so it should be 0. `max(0, x)` is never below 0.")
    same(found[2], 0) || return not_yet("If the team shrinks from 4 to 2, nobody is new. The extra work should be 0, and yours is $(rounded(found[2])).")
    not_yet("From 4 to 8 people, it is right. But from $(cases[4][1]) to $(cases[4][2]), with $(cases[4][3]) days each, it should be $(right[4]).")
end

end
