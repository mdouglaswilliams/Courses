"""
Checks the exercises of lesson 2, "Facts, patterns and first rules". They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Retiform: Ruleset

export check_matches, check_reorder, check_call, check_trace, check_sell

failed(error) = not_yet("It stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")

number_of_rules(rules) = length(rules.rules)

"Run rules with some facts, and return the facts at the end as tuples, or the box that says what is wrong."
function after(rules, facts...)
    rules isa Ruleset || return nothing, not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    result = try
        run_rules(facts_only(facts...), rules; limit = 200)
    catch error
        return nothing, failed(error)
    end
    result.finished || return nothing, :endless
    return Set((f.predicate, values(f.arguments)...) for f in result.facts), nothing
end

about(predicate, facts) = Set(f for f in facts if first(f) === predicate)
const ENDLESS = "The engine was still busy after 200 steps. Your rule wakes itself up again and again."

# Exercise 1

function check_matches(answer)
    ismissing(answer) && return unanswered()
    answer isa Symbol && return not_yet("Write a list, such as `[:pears]`, even for a single item.")
    answer isa AbstractVector || return not_yet("Write a list, such as `[:pears, :plums]`.")
    any(x -> x isa AbstractString, answer) && return not_yet("Write names with a colon and without quotes, such as `:pears`.")
    strange = [x for x in answer if !(x in (:apples, :pears, :plums, :figs))]
    isempty(strange) || return not_yet("The shop has no $(first(strange)). Write names as in the facts, with a colon: `:pears`.")
    Set(answer) == Set([:apples, :figs]) && return correct("There are 3 apples and 5 figs. The 12 pears are just too many, and there are no plums.")
    :pears in answer && return not_yet("There are 12 pears. Is 12 **less** than 12?")
    :plums in answer && return not_yet("There are 0 plums, and the count has to be at least 3.")
    :apples in answer || return not_yet("One is missing. `3 <= _count` is true for 3 as well.")
    not_yet("One is missing. Go through all four facts about `stock`.")
end

# Exercise 2

function check_reorder(rules)
    stock = [(:stock, :apples, 3), (:stock, :pears, 12), (:stock, :plums, 0), (:stock, :figs, 5), (:stock, :nuts, 4)]
    found, problem = after(rules, stock...)
    problem === :endless && return not_yet(ENDLESS)
    isnothing(problem) || return problem
    number_of_rules(rules) == 0 && return unanswered("There is no rule yet. Write it in the place of the comment.")
    about(:stock, found) == Set(stock) || return not_yet("Your rule changes the stock. To order something, only add a fact `order(…)`.")
    orders = about(:order, found)
    isempty(orders) && return not_yet("Your rule adds no fact `order(…)`. Its pattern should look like the facts about `stock`, with two arguments, and the action should be `@posit order(…)`.")
    all(f -> length(f) == 3, orders) || return not_yet("An order needs two arguments, the item and the amount: `order(_item, 10)`.")
    items = Set(f[2] for f in orders)
    any(x -> !(x in (:apples, :pears, :plums, :figs, :nuts)), items) && return not_yet("Your rule orders `$(first(setdiff(items, (:apples, :pears, :plums, :figs, :nuts))))`, which isn't an item. Use the same variable in the pattern and in the action.")
    :pears in items && return not_yet("Your rule orders everything, even pears, of which there are 12. Put a constraint on the count.")
    :figs in items && return not_yet("Your rule orders figs, and there are 5. That isn't fewer than 5.")
    items == Set([:apples]) && return not_yet("Your rule orders only apples. What about plums? An item without `_` is a constant.")
    :plums in items || return not_yet("There are no plums at all, and your rule doesn't order any. 0 is fewer than 5, too.")
    :nuts in items || return not_yet("With 4 in stock, your rule doesn't order. 4 is fewer than 5.")
    all(f -> f[3] == 10, orders) || return not_yet("It orders the right items, but not 10 of each.")
    correct("It orders apples and plums. It would also order nuts, if the shop had 4 of them. A rule doesn't know which items there are.")
end

# Exercise 3

function check_call(rules)
    suppliers = [(:supplier, :apples, :olga), (:supplier, :pears, :otto), (:supplier, :plums, :olga), (:supplier, :figs, :otto)]
    found, problem = after(rules, suppliers..., (:order, :apples, 10), (:order, :figs, 20))
    problem === :endless && return not_yet(ENDLESS)
    isnothing(problem) || return problem
    number_of_rules(rules) == 0 && return unanswered("There is no rule yet. Write it in the place of the comment.")
    calls = about(:call, found)
    right = Set([(:call, :olga, :apples, 10), (:call, :otto, :figs, 20)])
    calls == right && return correct("Only the supplier of each item is called, as `_item` has to be the same in both facts.")
    isempty(calls) && return not_yet("Your rule adds no fact `call(…)`. Compare each pattern with the facts: the number of arguments, and their order.")
    all(f -> length(f) == 4, calls) || return not_yet("A call needs three arguments: the name, the item and the amount.")
    length(calls) > 2 && return not_yet("There are $(length(calls)) calls, and there should be 2. Your rule combines every order with every supplier. What do the two facts have in common?")
    all(f -> f[2] in (:olga, :otto), calls) || return not_yet("In `call(…)`, the name comes first, then the item, then the amount.")
    all(f -> f[3] in (:apples, :figs), calls) || return not_yet("The name is right. After it comes the item, and then the amount.")
    issubset(calls, right) && return not_yet("One call is missing. Your rule should work for every item and every supplier. A name without `_` is a constant.")
    not_yet("The right people are called, but not about the right amount. It is in the order.")
end

# Exercise 4

function check_trace(answer)
    answer isa AbstractVector || return not_yet("Write a list, such as `[:reorder, :receive]`.")
    any(x -> x isa AbstractString, answer) && return not_yet("Write names with a colon and without quotes, such as `:receive`.")
    all(x -> x in (:reorder, :receive), answer) || return not_yet("There are only two rules, `:reorder` and `:receive`.")
    right = [:reorder, :receive, :reorder, :receive]
    answer == right && return correct("After the first delivery there are 3 plums, which is still too few. After the second there are 6, and nobody has anything to do.")
    answer == [:reorder] && return unanswered("That is the first step. Which fact is new now, and which rule was waiting for it?")
    (isempty(answer) || first(answer) == :receive) && return not_yet("At the start there is no order, so `receive` has to wait.")
    any(k -> answer[k] == answer[k+1], 1:length(answer)-1) && return not_yet("A rule runs only once for the same facts. To run again, `$(answer[findfirst(k -> answer[k] == answer[k+1], 1:length(answer)-1)])` needs a new one, and only the other rule makes that.")
    answer == right[1:2] && return not_yet("Now there are 3 plums. Is anybody waiting for a fact such as `stock(plums, 3)`?")
    answer == right[1:3] && return not_yet("The second order is there. Who was waiting for it?")
    not_yet("That is too many. After the second delivery there are 6 plums. Does a rule still match?")
end

# Exercise 5

function check_sell(rules)
    found, problem = after(rules, (:stock, :apples, 8), (:stock, :pears, 12), (:sold, :apples, 2))
    problem === :endless && return not_yet("It still sells for ever. After your rule has run, the sale is still there, and the stock is new. So the rule matches again.")
    isnothing(problem) || return problem
    number_of_rules(rules) == 0 && return not_yet("There is no rule any more. Keep `sell`, and change it.")
    apples = sort([f[3] for f in about(:stock, found) if f[2] === :apples])
    sales = about(:sold, found)
    length(apples) > 1 && return not_yet("Now there are two facts about apples: `stock(apples, $(apples[1]))` and `stock(apples, $(apples[2]))`. Keep the `@replace`.")
    isempty(apples) && return not_yet("Now there is no fact about apples at all. Remove the sale, and not the stock.")
    only(apples) == 8 && return not_yet(isempty(sales) ? "The sale is gone, but there are still 8 apples. Keep the `@replace`." : "Nothing happens now. There are still 8 apples, and the sale is still there.")
    only(apples) == 6 || return not_yet("It stops, but 2 apples were sold, and $(only(apples)) of the 8 are left. Don't stop it with a number. Remove what has been dealt with.")
    isempty(sales) || return not_yet("There are 6 apples, which is right. But the sale is still there. What happens when new apples arrive?")
    more, problem = after(rules, (:stock, :apples, 20), (:stock, :pears, 12), (:sold, :apples, 2), (:sold, :apples, 3), (:sold, :pears, 5))
    isnothing(problem) || return problem === :endless ? not_yet(ENDLESS) : problem
    more == Set([(:stock, :apples, 15), (:stock, :pears, 7)]) || return not_yet("It is right for one sale of apples, but not for several sales, or for pears.")
    correct("Each sale is dealt with once, and is then gone. So the rule stops by itself.")
end

end
