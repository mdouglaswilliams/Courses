"""
Checks the exercises of lesson 4, "No, any and all". They are here so that the notebook doesn't give the
answers away.
"""
module Checks

using ..Tools, ..Watch
using Retiform: Ruleset

export check_reorder, check_most, check_finished, check_empty, check_announce

failed(error) = not_yet("It stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")
number_of_rules(rules) = length(rules.rules)
list(names) = join(("`$n`" for n in sort(collect(names); by = string)), ", ", " and ")

"Run rules with some facts, and return the facts about a predicate as tuples, or the box that says what is wrong."
function found_by(rules, predicate, facts)
    rules isa Ruleset || return nothing, not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    number_of_rules(rules) == 0 && return nothing, unanswered("There is no rule yet. Write it in the place of the comment.")
    result = try
        run_rules(facts_only(facts...), rules; limit = 200)
    catch error
        return nothing, failed(error)
    end
    result.finished || return nothing, not_yet("The engine was still busy after 200 steps. Your rule wakes itself up again and again.")
    return Set(values(f.arguments) for f in result.facts if f.predicate === predicate), nothing
end

# Exercise 1

function check_reorder(rules)
    stock = [(:stock, :apples, 3), (:stock, :pears, 12), (:stock, :plums, 0), (:stock, :figs, 4), (:stock, :nuts, 9)]
    coming = [(:order, :plums, 20), (:order, :nuts, 5)]
    found, problem = found_by(rules, :order, [stock; coming])
    isnothing(problem) || return problem
    new = setdiff(found, Set(Base.tail(f) for f in coming))
    length(intersect(found, Base.tail.(coming))) == 2 || return not_yet("An order that was there is gone. Your rule should only add facts.")
    any(f -> first(f) === :pears, new) && return not_yet("Your rule orders pears, and there are 12. Keep the constraint `_count < 5`.")
    (:plums, 10) in new && return not_yet("20 plums are on their way, and your rule orders 10 more. Add a second pattern, `no(…)`, about an order for the **same** item. The amount can be anything.")
    isempty(new) && return not_yet("Your rule orders nothing, and apples and figs are running low. There are orders, but only for other items. Does your `no(…)` ask about the same item? And is it **below** the pattern about the stock?")
    new == Set([(:apples, 10), (:figs, 10)]) && return correct("Apples and figs are ordered. The plums are low too, but they are on their way.")
    not_yet("Your rule adds the orders $(list("order($(join(f, ", ")))" for f in new)). It should order 10 apples and 10 figs.")
end

# Exercise 2

function check_most(rules)
    stock = [(:stock, :apples, 3), (:stock, :pears, 12), (:stock, :plums, 0), (:stock, :figs, 5)]
    found, problem = found_by(rules, :most, stock)
    isnothing(problem) || return problem
    isempty(found) && return not_yet("Your rule finds nothing. Is a comparison such as `>=` also true for an item and **itself**? And is `no(…)` below the other pattern?")
    all(f -> length(f) == 1, found) || return not_yet("The fact should have only the item: `most(_item)`.")
    names = Set(only.(found))
    length(names) == 4 && return not_yet("Your rule finds every item. `no(stock(_item, …))` only looks at the **same** item, and nothing is more than itself. It should look at all items.")
    names == Set([:plums]) && return not_yet("Plums have the **least**. For the most, there must be no item with a count that is greater.")
    names == Set([:pears]) || return not_yet("Your rule finds $(list(names)). There are 12 pears, and nothing has more.")
    tie, problem = found_by(rules, :most, [(:stock, :nuts, 7), (:stock, :figs, 7), (:stock, :dates, 1)])
    isnothing(problem) || return problem
    tie == Set([(:nuts,), (:figs,)]) || return not_yet("It is right for this shop. But if there are 7 nuts, 7 figs and 1 date, it should find nuts and figs.")
    correct("Nobody has to go through a list and keep the best so far. The rule says what is true of the greatest: nothing is greater.")
end

# Exercises 3 and 5

const SITE = [(:project, :house), (:project, :shop), (:project, :bridge), (:project, :garden),
              (:task, :house, :walls, :done), (:task, :house, :door, :done), (:task, :shop, :paint, :done),
              (:task, :shop, :roof, :open), (:task, :bridge, :plan, :waiting)]

"The names of the finished projects, or the box that says what is wrong."
function finished_by(rules, facts)
    found, problem = found_by(rules, :finished, facts)
    isnothing(problem) || return nothing, problem
    all(f -> length(f) == 1 && first(f) isa Symbol, found) || return nothing, not_yet("The fact should have only the project: `finished(_project)`.")
    return Set(only.(found)), nothing
end

"What is wrong in both exercises, or nothing."
function wrong_projects(names)
    isempty(names) && return not_yet("Your rule finds no project. If you used `all(task(_project, …))`, it asks if **every** task belongs to this project. Say it with `no` instead: there is no task of this project that …")
    :shop in names && return not_yet("The shop isn't finished. Its roof is still open.")
    :bridge in names && return not_yet("The plan of the bridge is `waiting`. That isn't `done` either. Ask for a task with any state **other than** `done`.")
    :house in names || return not_yet("The house is missing. Both of its tasks are done.")
    return nothing
end

function check_finished(rules)
    names, problem = finished_by(rules, SITE)
    isnothing(problem) || return problem
    wrong = wrong_projects(names)
    isnothing(wrong) || return wrong
    names == Set([:house]) && return correct("The house is finished. And you have even thought of the garden, which has no tasks yet. Exercise 5 is about that.")
    names == Set([:house, :garden]) && return correct("The house is finished. The garden is there too, although nobody has done anything in it. Part 4 is about that.")
    not_yet("Your rule finds $(list(names)). Only the projects should be there.")
end

# Exercise 4

function check_empty(answer)
    answer isa NamedTuple && keys(answer) == (:no, :any, :all) || return not_yet("Keep the form `(no = …, any = …, all = …)`.")
    all(ismissing, answer) && return unanswered("Replace each `missing` with `true` or `false`.")
    any(ismissing, answer) && return unanswered("Now the rest of them.")
    all(x -> x isa Bool, answer) || return not_yet("Each answer should be `true` or `false`.")
    answer.no || return not_yet("`no(task(_, open))` asks if there is an open task. There isn't even a task.")
    answer.any && return not_yet("`any(task(_, open))` needs at least one fact that matches.")
    answer.all || return not_yet("When is *all tasks are done* false? Only if you can show me a task that isn't done. Can you?")
    correct("`all` is true as long as nobody can show a fact that breaks it. Without any facts, nobody can.")
end

# Exercise 5

function check_announce(rules)
    names, problem = finished_by(rules, SITE)
    isnothing(problem) || return problem
    wrong = wrong_projects(names)
    isnothing(wrong) || return wrong
    :garden in names && return not_yet("The garden is still announced, and it has no tasks yet. Which other condition has to be true of a finished project?")
    others = [SITE; (:project, :pond); (:project, :fence); (:task, :fence, :posts, :done)]
    again, problem = finished_by(rules, others)
    isnothing(problem) || return problem
    again == Set([:house, :fence]) || return not_yet("It is right for these projects. But with a `pond` that has no tasks, and a `fence` whose only task is done, it finds $(isempty(again) ? "nothing" : list(again)). Don't write names of projects into the rule.")
    correct("A project is finished if it has tasks, and none of them is still to do. Both halves are needed.")
end

end
