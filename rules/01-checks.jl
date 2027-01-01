"""
Checks the exercises of lesson 1, "Rules aren't if statements". They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Retiform: Ruleset

export check_ancestors, check_repeat, check_family, check_news, check_adoption

const FAMILY = [(:emma, :clara), (:emma, :david), (:clara, :ann), (:clara, :carl), (:david, :ben), (:ann, :fay), (:ben, :gus)]

"All pairs (person, ancestor) that follow from pairs (child, parent)."
function closure(parents)
    known = Set(parents)
    while true
        more = union(known, [(c, a) for (c, p) in parents for (q, a) in known if p == q])
        length(more) == length(known) && return known
        known = more
    end
end

failed(error) = not_yet("It stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")

# Exercise 1

function check_ancestors(answer)
    answer isa AbstractVector || return not_yet("Write a list, such as `[:clara, :david]`.")
    any(x -> x isa AbstractString, answer) && return not_yet("Write names with a colon and without quotes, such as `:ann`.")
    people = union(first.(FAMILY), last.(FAMILY))
    strange = [x for x in answer if !(x in people)]
    isempty(strange) || return not_yet("There is no $(first(strange)) in this family. Write names as in the facts, with a colon: `:ann`.")
    :emma in answer && return not_yet("Nobody is their own ancestor. Neither rule says so.")
    right = [a for (c, a) in closure(FAMILY) if c == :emma]
    missed = length(setdiff(right, answer))
    missed == 0 && return correct("Seven ancestors. Rule 1 gave you the first two, and rule 2 all the others.")
    Set(answer) == Set([:clara, :david]) && return unanswered("These two come from rule 1. Now use rule 2, again and again, and add the others.")
    any(x -> x in (:fay, :gus), answer) || return not_yet("$(missed == 1 ? "One is" : "$missed are") missing. Use rule 2 on what it has just given you, too.")
    not_yet("$(missed == 1 ? "One is" : "$missed are") missing. Look at each ancestor that you have: does a fact say who their parents are?")
end

# Exercise 2

struct TooMany <: Exception end

function check_repeat(f, one_pass)
    f isa Function || return not_yet("Keep `my_repeat` a function.")
    calls = Ref(0)
    function pass(parents, known)
        (calls[] += 1) > 100 && throw(TooMany())
        return one_pass(parents, known)
    end
    chain(n) = [(Symbol(:p, k), Symbol(:p, k + 1)) for k in 1:n]
    found = Any[]
    for parents in (FAMILY, chain(9), chain(25))
        calls[] = 0
        answer = try
            Base.invokelatest(f, parents, pass)
        catch error
            error isa TooMany && return not_yet("It didn't stop after 100 passes. Stop when a pass finds nothing new: then `length(known)` is the same before and after it.")
            return failed(error)
        end
        answer isa AbstractSet || return not_yet("The function should return the set `known`, and it returned $(answer === nothing ? "nothing" : "something else").")
        push!(found, answer)
    end
    right = closure.((FAMILY, chain(9), chain(25)))
    found[1] == one_pass(FAMILY, Set()) && return not_yet("That is still a single pass. Put the call of `pass` into a loop, and give it the `known` from the last time.")
    all(found .== right) && return correct("It finds everybody, in this family and in longer ones, whatever the order of the list. The price is that **you** had to think of the loop, and of when it ends.")
    found[1] == right[1] && return not_yet("It is right for this family, but not for one with more generations. Don't count the passes. Go on until one finds nothing new.")
    not_yet("It finds $(length(found[1])) pairs, and there are $(length(right[1])). Start each pass with the `known` that the last one returned.")
end

# Exercise 3

number_of_rules(rules) = length(rules.rules)

"Run rules, and return the pairs of ancestors, or the box that says what is wrong."
function ancestors_of_rules(rulesets...; late = [])
    all(r -> r isa Ruleset, rulesets) || return nothing, not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    result = try
        run_rules(rulesets...; late)
    catch error
        return nothing, failed(error)
    end
    result.finished || return nothing, not_yet("The engine was still busy after 2,000 steps. A rule makes new facts for ever.")
    return Set(facts_about(:ancestor, result.facts)), nothing
end

function check_family(rules)
    found, problem = ancestors_of_rules(rules)
    isnothing(problem) || return problem
    # A longer family as well, which comes later
    longer = [(:gus, :hans), (:hans, :ida), (:ida, :jon)]
    with_longer, problem = ancestors_of_rules(rules; late = longer)
    isnothing(problem) || return problem
    right, direct = closure(FAMILY), Set(FAMILY)
    found == right && with_longer == closure([FAMILY; longer]) &&
        return correct("All 14, and in longer families too. You never said how often, or in which order.")
    if found == direct
        number_of_rules(rules) < 2 && return unanswered("So far, the rules find only the parents. Write the second rule in the place of the comment.")
        return not_yet("Your second rule adds nothing to the first. Its patterns should match facts that exist: write `parent` and `ancestor` exactly as in the first rule, and start each variable with `_`.")
    end
    isempty(intersect(found, direct)) && !isempty(found) && return not_yet("The parents are missing now. Keep the first rule as it was.")
    extra = setdiff(found, right)
    if !isempty(extra)
        (a, b) = first(sort!(collect(extra)))
        any(((x, y),) -> (y, x) in right, extra) && !any(((x, y),) -> x == y, extra) &&
            return not_yet("Your rules say that `$b` is an ancestor of `$a`, and it is the other way round. In `ancestor(_person, _ancestor)`, the younger one comes first.")
        return not_yet("Your rules say that `$b` is an ancestor of `$a`, which is wrong. The two patterns have to speak about the **same** parent. So that variable needs the same name in both.")
    end
    generations = Set((c, b) for (c, a) in FAMILY for (d, b) in FAMILY if a == d)
    found == union(direct, generations) && return not_yet("It finds grandparents, but nobody before them. The first pattern should be about an `ancestor` of the parent, and not about a `parent`.")
    not_yet("The rules find $(length(found)) of the 14 pairs. Say rule 2 aloud, and write a pattern for each of its two conditions.")
end

# Exercise 4

function check_news(answer)
    ismissing(answer) && return unanswered()
    answer isa Real || return not_yet("The answer needs to be a number.")
    answer == 4 && return correct("Hans is an ancestor of Gus, Ben, David and Emma. Nothing that was known before had to be worked out again.")
    answer == 1 && return not_yet("That is `ancestor(gus, hans)`. But now rule 2 has something to do as well.")
    answer == 3 && return not_yet("Nearly. Did you count Gus, and everybody below?")
    answer == 5 && return not_yet("Count only the facts that the **rules** add. `parent(gus, hans)` is the news itself.")
    answer == 18 && return not_yet("That is how many there are in the end. How many of them are **new**?")
    not_yet("Who has Gus as an ancestor? All of them get Hans too, and so does Gus.")
end

# Exercise 5

function check_adoption(family, rules)
    found, problem = ancestors_of_rules(family, rules)
    isnothing(problem) || return problem
    before = closure(FAMILY)
    right = closure([FAMILY; (:fay, :ida); (:ida, :jon)])
    found == right && return correct("Ida and Jon are now ancestors of Fay, Ann, Clara and Emma. You didn't touch the two rules from before, and you didn't even have to look at them.")
    # Jon is Ida's parent in the facts, so he is found without any new rule
    if found == union(before, [(:ida, :jon)])
        number_of_rules(rules) == 0 && return unanswered("Nobody is related to Ida yet. Write a rule in the place of the comment.")
        return not_yet("Your rule is there, but Fay has no new ancestors yet. What does an adoption make of the two people? Say it with a predicate that the other rules know.")
    end
    extra = setdiff(found, right)
    if !isempty(extra)
        (:ida, :fay) in found && return not_yet("Now Fay is an ancestor of Ida. In `parent(_child, _parent)`, the child comes first.")
        (a, b) = first(sort!(collect(extra)))
        return not_yet("Your rules say that `$b` is an ancestor of `$a`, which is wrong.")
    end
    (:emma, :ida) in found && !((:emma, :jon) in found) &&
        return not_yet("Ida is an ancestor now, but Jon, a parent of Ida, isn't one of Fay. Don't conclude `ancestor`. What does the adoption make Ida, so that the other rules do the rest?")
    not_yet("The rules find $(length(found)) of the $(length(right)) pairs. What does an adoption make of the two people?")
end

end
