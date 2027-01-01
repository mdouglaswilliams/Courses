"""
Checks the exercises of lesson 3, "Inside a small engine", and has the lesson's own small engine. They are
here so that the notebook doesn't give the answers away.
"""
module Checks

using ..Tools

export match_one, fill_in, match_list, run_engine, pretty, people_in_a_row, NINE_FACTS
export check_bindings, check_match, check_fill, check_run, check_tries

# The small engine

is_variable(x) = x isa Symbol && startswith(string(x), "_")

"Match one pattern with one fact, and return the bindings, or nothing."
function match_one(pattern, fact, bindings)
    length(pattern) == length(fact) || return nothing
    bindings = copy(bindings)
    for (p, f) in zip(pattern, fact)
        if !is_variable(p)
            p == f || return nothing
        elseif haskey(bindings, p)
            bindings[p] == f || return nothing
        else
            bindings[p] = f
        end
    end
    return bindings
end

"Put the values of the variables into a fact."
fill_in(adds, bindings) = Tuple(get(bindings, x, x) for x in adds)

"All ways to match a list of patterns."
function match_list(patterns, facts, match_one)
    found = [Dict()]
    for pattern in patterns
        found = [new for bindings in found for fact in facts for new in (match_one(pattern, fact, bindings),) if new !== nothing]
    end
    return found
end

"Run rules until nothing is ready, and return all facts, the steps, and how often a pattern was matched with a fact."
function run_engine(rules, facts; choose = first, limit = 1000)
    known, steps, tries = collect(Any, facts), [], 0
    count_it(args...) = (tries += 1; match_one(args...))
    while length(steps) < limit
        ready = [(; rule, bindings) for rule in rules for bindings in match_list(rule.patterns, known, count_it) if !((; rule, bindings) in steps)]
        isempty(ready) && break
        step = choose(ready)
        new = fill_in(step.rule.adds, step.bindings)
        new in known || push!(known, new)
        push!(steps, step)
    end
    return (; known, steps, tries)
end

"A fact as Retiform writes it."
pretty(fact) = "$(first(fact))($(join(Base.tail(fact), ", ")))"

"The facts about n people, each of them a child of the next."
people_in_a_row(n) = Any[(:parent, Symbol(:p, k), Symbol(:p, k + 1)) for k in 1:n-1]

const NINE_FACTS = [(:parent, :emma, :clara), (:parent, :emma, :david), (:parent, :clara, :ann), (:parent, :clara, :carl), (:parent, :david, :ben),
                    (:parent, :ann, :fay), (:parent, :ben, :gus), (:ancestor, :ben, :gus), (:ancestor, :ann, :fay)]

const RULES = [(name = :one, patterns = [(:parent, :_person, :_parent)], adds = (:ancestor, :_person, :_parent)),
               (name = :two, patterns = [(:ancestor, :_parent, :_ancestor), (:parent, :_person, :_parent)], adds = (:ancestor, :_person, :_ancestor))]

failed(error) = not_yet("It stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")
call(f, args...) = Base.invokelatest(f, args...)

# Exercise 1

function check_bindings(answer)
    answer isa AbstractDict || return not_yet("Write a `Dict`, such as `Dict(:_parent => :clara)`.")
    answer == Dict(:_parent => :clara) && return unanswered("This is what was known before. Which fact fits, and what does that say about `_person`?")
    answer == Dict(:_parent => :clara, :_person => :emma) && return correct("Only `parent(emma, clara)` has Clara in the place of `_parent`. So `_person` is Emma.")
    all(k -> k isa Symbol, keys(answer)) && all(v -> v isa Symbol, values(answer)) || return not_yet("Write names with a colon and without quotes, such as `:emma`.")
    strange = [k for k in keys(answer) if !(k in (:_person, :_parent))]
    isempty(strange) || return not_yet("The variables of the pattern are `:_person` and `:_parent`. There is no `:$(first(strange))`.")
    get(answer, :_parent, :clara) == :clara || return not_yet("`_parent` already has a value, which is `:clara`. It can't get another one.")
    haskey(answer, :_parent) || return not_yet("Keep what was known before. `_parent` is still `:clara`.")
    answer[:_person] in (:ann, :carl) && return not_yet("In `parent(clara, $(answer[:_person]))`, Clara is the **child**. Look for a fact in which Clara comes second.")
    not_yet("Is there a fact `parent($(answer[:_person]), clara)`?")
end

# Exercise 2

function check_match(f)
    f isa Function || return not_yet("Keep `my_match` a function.")
    # pattern, fact, what is known, the right result, and what is wrong if it's another one
    cases = [
        ((:parent, :_person, :_parent), (:parent, :emma, :clara), Dict(), Dict(:_person => :emma, :_parent => :clara), "Both variables are new there. Give them their values: `bindings[p] = f`."),
        ((:parent, :emma, :_parent), (:parent, :ann, :fay), Dict(), nothing, "`emma` is a constant, and the fact has `ann` in its place."),
        ((:parent, :emma, :clara), (:parent, :emma, :clara), Dict(), Dict(), "There is no variable in it, and it fits. So nothing new is known, and the result is an empty `Dict`."),
        ((:parent, :_person, :_parent), (:ancestor, :emma, :clara), Dict(), nothing, "The predicates are different. They are constants, like any other."),
        ((:parent, :_person, :_parent), (:parent, :emma, :clara), Dict(:_parent => :clara), Dict(:_person => :emma, :_parent => :clara), "`_parent` was known to be Clara, and Clara is what the fact has. That fits."),
        ((:parent, :_person, :_parent), (:parent, :emma, :clara), Dict(:_parent => :ann), nothing, "`_parent` was known to be Ann, and it can't become Clara now. What do you have to do with a variable that already has a value?"),
        ((:likes, :_x, :_x), (:likes, :emma, :emma), Dict(), Dict(:_x => :emma), "`_x` is twice in the pattern, and has the same value in both places."),
        ((:likes, :_x, :_x), (:likes, :emma, :otto), Dict(), nothing, "`_x` is twice in the pattern, and would need two different values."),
        ((:stock, :_item, 12), (:stock, :pears, 12), Dict(), Dict(:_item => :pears), "Numbers are constants, too."),
        ((:stock, :_item), (:stock, :pears, 12), Dict(), nothing, "The pattern is shorter than the fact. Keep the first line of the function."),
    ]
    results = Any[]
    for (pattern, fact, known, _, _) in cases
        before = copy(known)
        answer = try
            call(f, pattern, fact, known)
        catch error
            return failed(error)
        end
        known == before || return not_yet("Your function changes the bindings that it was given. Somebody else may still need them, so keep the line with `copy`.")
        push!(results, answer)
    end
    # Untouched, the loop does nothing, and everything of the right length fits
    all(k -> results[k] == cases[k][3], 1:9) && return unanswered("So far, everything fits, and no variable gets a value. Write the three cases into the loop.")
    for ((pattern, fact, known, right, why), answer) in zip(cases, results)
        (answer === right || (answer isa AbstractDict && right isa AbstractDict && answer == right)) && continue
        answer === nothing || answer isa AbstractDict || return not_yet("The function should return the bindings, or `nothing`. It returned `$(repr(answer))`.")
        known_text = isempty(known) ? "" : ", where `$(only(keys(known)))` is known to be `$(only(values(known)))`"
        return not_yet("For the pattern `$(pretty(pattern))` and the fact `$(pretty(fact))`$known_text, the result isn't right. $why")
    end
    correct("This is the heart of every rule engine. All the rest decides what to match, and when.")
end

# Exercise 3

function check_fill(f)
    f isa Function || return not_yet("Keep `my_fill` a function.")
    cases = [((:ancestor, :_person, :_parent), Dict(:_person => :emma, :_parent => :clara), (:ancestor, :emma, :clara)),
             ((:order, :_item, 10), Dict(:_item => :apples, :_count => 3), (:order, :apples, 10)),
             ((:call, :_name, :_item, :_amount), Dict(:_name => :olga, :_item => :figs, :_amount => 20), (:call, :olga, :figs, 20))]
    results = Any[]
    for (adds, bindings, _) in cases
        answer = try
            call(f, adds, bindings)
        catch error
            error isa KeyError && !is_variable(error.key) && return not_yet("It looks for `$(repr(error.key))` in the bindings. That is a constant, and it stays as it is.")
            return failed(error)
        end
        push!(results, answer)
    end
    results == first.(cases) && return unanswered("So far, the fact still has its variables.")
    all(r -> r isa AbstractVector, results) && collect.(last.(cases)) == results && return not_yet("The values are right, but a fact is a tuple, and this is a list. Put `Tuple(…)` around it.")
    any(r -> r isa Base.Generator, results) && return not_yet("That is a recipe for the values, and not yet a tuple. Put `Tuple(…)` around it.")
    for ((adds, bindings, right), answer) in zip(cases, results)
        answer == right || return not_yet("From `$(pretty(adds))`, your function should make `$(pretty(right))`, and it returns `$(repr(answer))`.")
    end
    correct("A variable is replaced by its value, and everything else stays.")
end

# Exercise 4

struct TooMany <: Exception end

function check_run(f)
    f isa Function || return not_yet("Keep `my_run` a function.")
    for (rules, facts) in ((RULES, NINE_FACTS[1:7]), (reverse(RULES), people_in_a_row(7)))
        asked = Ref(0)
        find(rules, known) = (asked[] += 1) > 500 ? throw(TooMany()) :
            [(; rule, bindings) for rule in rules for bindings in match_list(rule.patterns, known, match_one)]
        result = try
            call(f, rules, copy(facts), find, fill_in)
        catch error
            error isa TooMany && return not_yet("It doesn't stop. Keep the brake, `length(steps) < 50`, until it works.")
            return failed(error)
        end
        result isa NamedTuple && haskey(result, :known) && haskey(result, :steps) || return not_yet("Keep the last line, `return (; known, steps)`.")
        found = count(fact -> first(fact) === :ancestor, result.known)
        all_of_them = count(fact -> first(fact) === :ancestor, run_engine(rules, facts).known)
        different = length(unique(result.steps))
        length(result.steps) >= 50 && different == 1 && return not_yet("It runs the same match 50 times, and then the brake stops it. `steps` has everything that has run. Leave those matches out of `ready`.")
        different < length(result.steps) && return not_yet("Some matches still run more than once. There are $(length(result.steps)) steps, and only $different different ones.")
        found < all_of_them && return not_yet("It stops too early, with $found of $all_of_them facts about ancestors. Only stop when **nothing** is left in `ready`.")
        length(result.steps) < all_of_them && return not_yet("All the facts are there, but not all the steps. Keep `push!(steps, step)`.")
    end
    correct("Each match runs once. So the engine stops by itself, and doesn't need its brake any more.")
end

# Exercise 5

function check_tries(answer)
    ismissing(answer) && return unanswered()
    answer isa Real || return not_yet("The answer needs to be a number.")
    answer == 27 && return correct("9 for the first pattern. Two facts fit, and for each of them, the second pattern is tried with all 9 again: 9 + 2 × 9.")
    answer == 9 && return not_yet("That is only the first pattern. Then the second one is tried, too.")
    answer == 18 && return not_yet("The second pattern isn't tried only once with each fact, but once for **each** of the bindings that the first one has found.")
    answer == 11 && return not_yet("After the first pattern, there are 2 sets of bindings. For each of them, the second pattern has to look at **all** facts.")
    answer in (81, 90) && return not_yet("Not all 9 facts fit the first pattern. Only those that do are carried on.")
    answer == 72 && return not_yet("That would be right if `parent(…)` came first. But the first pattern is `ancestor(…)`.")
    not_yet("Take it in two parts. How many facts does the first pattern look at, and how many of them fit? Then, for each that fits, how many does the second one look at?")
end

end
