"""
Checks the exercises of lesson 2, "Where the estimates come from", and makes its tables. They are here so that the
notebook doesn't give the answers away.
"""
module Checks

using ..Tools
using Markdown
import SoftwareDevelopmentModel as Model

export check_estimate, check_doubling, check_range, check_factor, check_kinds,
       show_types, show_compare, show_growth, show_stages, show_history, model_estimate, history

first_line(error) = first(split(sprint(showerror, error), '\n'))
failed(error) = not_yet("It stopped with an error:\n\n```\n$(first_line(error))\n```")
rounded(x) = (r = round(x; digits = 1); isinteger(r) ? string(Int(r)) : string(r))

"What the model of the course says about a project: the work in person-months, and the time in months."
function model_estimate(thousands, type = :applications)
    kind = only(t for t in Model.PROJECT_TYPES if t.name === type)
    project = Model.Project(:P, kind, Model.PROJECT_SIZES[3], round(Int, 1000 * thousands), 1)
    return (work = Model.programmer_months(project), months = Model.development_time(project))
end

"Five finished projects of an organization: thousands of lines of code, and person-months. They are made up."
history() = [(4, 15), (8, 29), (12, 52), (20, 71), (35, 150)]

# What the lesson shows

const KINDS = (applications = "Application", utility = "Utility", systems = "System software")

function show_types()
    rows = ["| $(KINDS[t.name]) | $(t.effort_coefficient) | $(t.effort_exponent) | $(t.time_exponent) |\n" for t in Model.PROJECT_TYPES]
    Markdown.parse("| Kind of project | a | b | c |\n|:--|--:|--:|--:|\n" * join(rows))
end

"The learner's estimates beside those of the model. The function can be wrong in any way, so this shows text, and not an error."
function show_compare(estimate)
    rows = map((5, 10, 50)) do k
        yours = try
            work, months = Base.invokelatest(estimate, k)
            "$(rounded(work)) | $(rounded(months))"
        catch
            "? | ?"
        end
        right = model_estimate(k)
        "| $(k),000 | $yours | $(rounded(right.work)) | $(rounded(right.months)) |\n"
    end
    Markdown.parse("| Lines of code | Your work | Your months | The model's work | The model's months |\n|--:|--:|--:|--:|--:|\n" * join(rows))
end

"The work of two kinds of projects, by size."
function show_growth()
    sizes = 0:5:100
    work(type) = [k == 0 ? 0.0 : model_estimate(k, type).work for k in sizes]
    line_chart(["System software" => (sizes, work(:systems)), "Application" => (sizes, work(:applications))]; x = "Thousands of lines of code", y = "Person-months")
end

const STAGES = ("there is only an idea" => 4, "it is clear what the product does" => 2, "the requirements are written down" => 1.5, "the design is done" => 1.25)

function show_stages()
    (; work) = model_estimate(10)
    rows = ["| $stage | $factor | $(round(Int, work / factor)) to $(round(Int, work * factor)) |\n" for (stage, factor) in STAGES]
    Markdown.parse("| When you estimate | Wrong by up to a factor of | So 27 person-months can be |\n|:--|--:|--:|\n" * join(rows))
end

function show_history()
    rows = ["| $k,000 | $(rounded(model_estimate(k).work)) | $work |\n" for (k, work) in history()]
    Markdown.parse("| Lines of code | The model's estimate | What it really took |\n|--:|--:|--:|\n" * join(rows))
end

# Exercise 1

function check_estimate(estimate)
    estimate isa Function || return not_yet("`my_estimate` should be a function. Keep the lines with `function` and `end`.")
    try
        result = Base.invokelatest(estimate, 10)
        ismissing(result) && return not_yet("Your function returns `missing`. The last line should be `return (work, months)`.")
        result isa Tuple && length(result) == 2 || return not_yet("Your function should return two numbers, as in `return (work, months)`.")
        all(ismissing, result) && return unanswered("Write the two formulas. In Julia, `^` is *to the power of*.")
        ismissing(result[1]) && return not_yet("The work is still `missing`.")
        all(r -> ismissing(r) || r isa Real, result) || return not_yet("Both results should be numbers.")
        for k in (10, 1, 50)
            work, months = Base.invokelatest(estimate, k)
            right = model_estimate(k)
            isapprox(work, 2.4k * 1.05; rtol = 1e-6) && k != 1 && return not_yet("The work is $(rounded(work)) person-months for $k thousand lines. Did you write `*` where the formula has a power?")
            isapprox(work, (2.4k)^1.05; rtol = 1e-6) && return not_yet("Here the power belongs only to the size, and not to the 2.4. Without brackets, Julia does it that way.")
            isapprox(work, right.work; rtol = 0.01) || return not_yet("For $k thousand lines, your work is $(rounded(work)) person-months. It should be $(rounded(right.work)). Are `a` and `b` those of an application?")
            ismissing(months) && return not_yet("The work is right. Now the months, which depend on the work.")
            isapprox(months, 2.5 * k^0.38; rtol = 1e-6) && k != 1 && return not_yet("The work is right. But the months come from the **work**, and not from the size.")
            isapprox(months, right.months; rtol = 0.01) || return not_yet("The work is right. But for $k thousand lines, your time is $(rounded(months)) months, and it should be $(rounded(right.months)). Did you use 2.5 and `c`?")
        end
    catch error
        return failed(error)
    end
    correct("An application of 10,000 lines is about 27 person-months of work, and takes about 9 months. That is the project of lesson 1.")
end

# Exercise 2

function check_doubling(answer)
    answer isa NamedTuple && keys(answer) == (:work, :months) || return not_yet("Keep the form `(work = …, months = …)`.")
    all(ismissing, answer) && return unanswered("Use the formulas twice, for 10 and for 20 thousand lines, and divide. Take a, b and c from the last row of the table.")
    any(ismissing, answer) && return not_yet("One of the two is still `missing`.")
    all(a -> a isa Real, answer) || return not_yet("Write two numbers.")
    small, large = model_estimate(10, :systems), model_estimate(20, :systems)
    near(x, y) = abs(x - y) <= 0.051
    near(answer.work, large.work / small.work) && near(answer.months, large.months / small.months) &&
        return correct("The work grows by more than the size, and the time by much less. The rest comes from the number of people: from 6 to 11.")
    near(answer.work, 1) && return not_yet("A factor of 1 means that nothing has changed.")
    answer.work > 20 && return not_yet("That is the work itself. By what **factor** does it grow, from 10 to 20 thousand lines?")
    answer.work == 2 && return not_yet("It would be exactly 2 if b were 1. But b is 1.2.")
    near(answer.work, 2^1.05) && return not_yet("That is right for an application. Here, it is system software.")
    near(answer.work, large.work / small.work) || return not_yet("The work is a × size^b. If you divide two of them, a goes away. What is left?")
    near(answer.months, 2^0.32) && return not_yet("The work is right. For the months, you have doubled the work. But the work grows by 2.3, and not by 2.")
    not_yet("The work is right. The months are 2.5 × work^c, and c is 0.32.")
end

# Exercise 3

function check_range(answer)
    answer isa NamedTuple && keys(answer) == (:shortest, :longest) || return not_yet("Keep the form `(shortest = …, longest = …)`.")
    all(ismissing, answer) && return unanswered("First find the lowest and the highest work. Then use the second formula on each.")
    any(ismissing, answer) && return not_yet("One of the two is still `missing`.")
    all(a -> a isa Real, answer) || return not_yet("Write two numbers of months.")
    (; work, months) = model_estimate(10)
    time(w) = 2.5 * w^0.38
    near(x, y) = abs(x - y) <= 0.15
    near(answer.shortest, time(work / 2)) && near(answer.longest, time(2work)) &&
        return correct("So the honest answer isn't “8.7 months”, but “between 7 and 11 months, and one time in five it will be something else”.")
    near(answer.shortest, time(2work)) && near(answer.longest, time(work / 2)) && return not_yet("These are the right numbers, but the shortest should come first.")
    near(answer.shortest, months / 2) && near(answer.longest, 2months) && return not_yet("You have halved and doubled the **time**. But it's the work that can be wrong by a factor of two, and the time grows more slowly.")
    near(answer.shortest, work / 2) && return not_yet("These are person-months of work. How many months does the project take then?")
    near(answer.shortest, model_estimate(5).months) && near(answer.longest, model_estimate(20).months) && return not_yet("Nearly. You have halved and doubled the **size**. But here the work is wrong by a factor of two.")
    near(answer.shortest, time(work / 2)) && return not_yet("The shortest time is right. Now double the work.")
    near(answer.longest, time(2work)) && return not_yet("The longest time is right. Now take half of the work.")
    not_yet("The work is 27 person-months, so it can be between 13.5 and 54. The time is 2.5 × work^0.38.")
end

# Exercise 4

function check_factor(answer)
    ismissing(answer) && return unanswered("For each project, divide what it really took by the estimate. Which one number describes all five?")
    answer isa Real || return not_yet("Write one number, such as `1.1`.")
    1.4 <= answer <= 1.5 && return correct("In this organization, the work is about 1.44 times the estimate. There are several ways to take an average here, and with these numbers they all agree.")
    0.66 <= answer <= 0.72 && return not_yet("You have divided the other way round. What do you have to multiply the estimate with?")
    0.95 <= answer <= 1.05 && return not_yet("With a factor of 1, you believe the model as it is. But look at the two columns.")
    1.25 <= answer < 1.4 && return not_yet("That fits some of the projects. But most of them took even longer.")
    1.5 < answer <= 1.65 && return not_yet("That fits the worst of them. But what about the others?")
    answer > 10 && return not_yet("That is a number of person-months. By what **factor** is the real work larger?")
    not_yet("Take one project: 15 person-months instead of 10.3. What is 15 / 10.3? Then do the same with the others.")
end

# Exercise 5

const FROM = (double = :assumed, manager = :shown, coding = :assumed, average = :shown)

function check_kinds(answer)
    answer isa NamedTuple && keys(answer) == keys(FROM) || return not_yet("Keep the form `(double = …, manager = …, coding = …, average = …)`.")
    all(ismissing, answer) && return unanswered("Write `:assumed` or `:shown` for each. Could you read it in the formulas and tables, without running anything?")
    any(ismissing, answer) && return not_yet("One of them is still `missing`.")
    all(a -> a === :assumed || a === :shown, answer) || return not_yet("Write `:assumed` or `:shown`, with a colon.")
    answer.double === :shown && return not_yet("You have worked out the first one in exercise 2, with nothing but the formula. So did the model show it, or did somebody put it in?")
    answer.manager === :assumed && return not_yet("No formula has the number 32 in it. Where does it come from?")
    answer.coding === :shown && return not_yet("The 31% are in a table of the model. Running it can't tell you if they are right.")
    answer.average === :assumed && return not_yet("Nobody has written a 30 into the model. What had to happen before somebody could see that?")
    correct("The model can't show you that its formulas are right. It can show you what follows from them, if people have to share the work and chance plays a part.")
end

end
