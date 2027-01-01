"""
Checks the exercises of lesson 7, "Classes of facts", and shows what rules find. They are here so that the
notebook doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Markdown, Retiform

export check_matches, check_ancestors, check_adoption, check_insurance, check_postage,
       show_classes, show_steps, show_change, show_found, show_zoe, show_error

first_line(error) = first(split(sprint(showerror, error), '\n'))
failed(error) = not_yet("It stopped with an error:\n\n```\n$(first_line(error))\n```")

"Run rules, and return the facts at the end, or the box that says what is wrong."
function after(rulesets...)
    result = try
        run_rules(rulesets...; limit = 300)
    catch error
        return nothing, failed(error)
    end
    result.finished || return nothing, not_yet("The engine was still busy after 300 steps. Your rule wakes itself up again and again.")
    return result.facts, nothing
end

is_ruleset(rules) = rules isa Ruleset
no_ruleset() = not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")

"The arguments of the facts with one of these predicates."
about(facts, predicates...) = [f.arguments for f in facts if f.predicate in predicates]

# What the lesson shows. The learner's rules can be wrong in any way, so these show text, and not an error

show_classes() = tree_chart([("ancestor", 0.5, 1), ("parent", 0.5, 2), ("mother", 0.35, 3), ("father", 0.65, 3)],
                            [("ancestor", "parent"), ("parent", "mother"), ("parent", "father")];
                            words = "The classes. Ancestor is at the top, parent is below it, and mother and father are below parent.")

show_steps(rulesets...) = steps_table(run_rules(rulesets...).steps)

code(f) = "`$(replace(string(f), ' ' => '\u00a0'))`"

"What the only step of some rules removes and adds. With long facts, a table would be too wide."
function show_change(rulesets...)
    step = only(run_rules(rulesets...).steps)
    Markdown.parse("- It removes $(join(code.(step.gone), " and "))\n- It adds $(join(code.(step.so), " and "))")
end

"The facts with a predicate that some rules find."
function show_found(predicate, rulesets...)
    all(is_ruleset, rulesets) || return md"There are no rules to run yet."
    facts, problem = after(rulesets...)
    isnothing(problem) || return md"The rules stopped with an error, or didn't stop at all. The box above says more."
    found = sort([string(f) for f in facts if f.predicate === predicate])
    isempty(found) && return Markdown.parse("No fact `$predicate(…)`.")
    Markdown.parse(join(code.(found), ", ", " and "))
end

"The message of the error that some rules stop with."
function show_error(rulesets...)
    message = try
        run_rules(rulesets...)
        "no error"
    catch error
        first_line(error)
    end
    Markdown.parse("> " * replace(message, "_" => "\\_"))
end

# The families

const FAMILY = [(:mother, :emma, :clara), (:father, :emma, :david), (:mother, :clara, :ann), (:father, :clara, :carl),
                (:father, :david, :ben), (:mother, :ann, :fay), (:father, :ben, :gus)]
const OTHERS = [(:father, :lea, :max), (:father, :max, :otto), (:mother, :otto, :ida), (:mother, :ida, :eva), (:parent, :eva, :kim)]

"All pairs (person, ancestor) that follow from pairs (child, parent)."
function closure(parents)
    known = Set(parents)
    while true
        more = union(known, [(c, a) for (c, p) in parents for (q, a) in known if p == q])
        length(more) == length(known) && return known
        known = more
    end
end

family = let
    rules = Ruleset()
    @class rules parent (ancestor)
    @class rules mother (parent)
    @class rules father (parent)
    @rule (find_ancestor, rules) begin
        parent(_person, _parent)
        ancestor(_parent, _ancestor)
    =>
        @posit ancestor(_person, _ancestor)
    end
    rules
end

# Exercise 1

const PATTERNS = [:mother, :father, :parent, :ancestor]

function check_matches(answer)
    answer isa AbstractVector || return not_yet("Write a list, such as `[:mother, :father]`.")
    all(a -> a isa Symbol, answer) || return not_yet("Write each name with a colon, such as `[:mother, :father]`.")
    unknown = findfirst(!in(PATTERNS), answer)
    isnothing(unknown) || return not_yet("`$(answer[unknown])` isn't one of the four patterns.")
    answer == [:mother] && return unanswered("It matches its own kind. What is above `mother` in the picture?")
    Set(answer) == Set([:mother, :parent, :ancestor]) && return correct("Its own kind, and everything above it.")
    :father in answer && return not_yet("`father` is beside `mother`, and not above it. A mother isn't a father.")
    :mother in answer || return not_yet("A fact always matches its own kind, too.")
    :parent in answer || return not_yet("The way from `mother` to `ancestor` goes through `parent`.")
    not_yet("Go on upwards. What is a parent?")
end

# Exercise 2

"The superclasses that a ruleset gives a kind."
supers(rules, kind) = get(rules.classes, kind, Symbol[])

function check_ancestors(rules)
    is_ruleset(rules) || return no_ruleset()
    isempty(rules.rules) && isempty(rules.classes) && return unanswered("Write the classes and the rule in the place of the comment.")
    isempty(rules.rules) && return not_yet("The classes are there. Now a rule that goes on to the next generation.")
    length(rules.rules) > 1 && return not_yet("One rule is enough. Which of yours says something that the classes say already?")
    for people in (FAMILY, OTHERS)
        facts, problem = after(facts_only(people...), rules)
        isnothing(problem) || return problem
        pairs = [(c, p) for (_, c, p) in people]
        Set(about(facts, :mother, :father, :parent)) == Set(pairs) ||
            return not_yet("Your rule says that somebody is a parent, and they are only an ancestor. Look at what it adds.")
        for (special, general) in ((:parent, :ancestor), (:mother, :parent), (:father, :parent))
            special in supers(rules, general) && return not_yet("`@class rules $general ($special)` says that each $general is a $special. Is that what you mean?")
            isempty(supers(rules, special)) && return not_yet("The engine doesn't know yet what a `$special` is. That needs a class.")
        end
        :parent in supers(rules, :mother) && :parent in supers(rules, :father) || return not_yet("Mothers and fathers should both be a `parent`.")
        :ancestor in supers(rules, :parent) || return not_yet("A `parent` should be an `ancestor`.")
        found, right = Set(about(facts, :mother, :father, :parent, :ancestor)), closure(pairs)
        wrong = setdiff(found, right)
        if !isempty(wrong)
            person, ancestor = first(sort(collect(wrong)))
            return not_yet("Your rule says that $ancestor is an ancestor of $person. Which variable has to be the same in both patterns?")
        end
        missed = setdiff(right, found)
        if !isempty(missed)
            person, ancestor = first(sort(collect(missed)))
            return not_yet("The classes are right. But your rule doesn't find that $ancestor is an ancestor of $person. It has to go from a person to a parent, and on to that parent's **ancestors**.")
        end
    end
    correct("One rule, instead of two for each kind of parent.")
end

# Exercise 3

const ZOE = facts_only((:adopter, :zoe, :emma))

ancestors_of_zoe(facts) = sort(unique(a for (c, a) in about(facts, :ancestor, :adopter) if c === :zoe))

function check_adoption(rules)
    is_ruleset(rules) || return no_ruleset()
    isempty(rules.rules) || return not_yet("It should work without a new rule. What is an adopter?")
    isempty(rules.classes) && return unanswered("One line is enough. Which kind of fact should an `adopter` be as well?")
    facts, problem = after(facts_only(FAMILY...), family, ZOE, rules)
    isnothing(problem) || return problem
    general = supers(rules, :adopter)
    isempty(general) && return not_yet("The class should be about `adopter`, and its superclass is in parentheses.")
    if length(ancestors_of_zoe(facts)) == 8
        (:mother in general || :father in general) && return not_yet("It works. But it says that each adopter is a $(:mother in general ? "mother" : "father"). Which kind is more general?")
        return correct("The rule was written long before, and it works for adopters, too.")
    end
    :ancestor in general && return not_yet("Now Emma is an ancestor of Zoe. But the rule doesn't go on from there, to Emma's ancestors. Look at its first pattern.")
    not_yet("Zoe still has no ancestors before Emma. What should an adopter count as?")
end

function show_zoe(rules)
    is_ruleset(rules) || return md"There are no rules to run yet."
    facts, problem = after(facts_only(FAMILY...), family, ZOE, rules)
    isnothing(problem) || return md"The rules stopped with an error. The box above says more."
    isempty(rules.classes) && isempty(rules.rules) && return md"Nobody, as far as the engine knows."
    Markdown.parse(join((uppercasefirst(string(a)) for a in ancestors_of_zoe(facts)), ", ", " and ") * ".")
end

# Exercises 4 and 5: shops

thing(kind; fields...) = Fact(kind, NamedTuple(fields))

function shop_of(things...)
    rules = Ruleset()
    append!(rules.facts, things)
    return rules
end

"The kinds of the lesson, and one that the learner's rule has never heard of."
more_kinds = let
    rules = Ruleset()
    @class rules book (item)
    @class rules game (item)
    @class rules ebook (book)
    @class rules lamp (item)
    rules
end

function check_insurance(rules)
    is_ruleset(rules) || return no_ruleset()
    isempty(rules.rules) && return unanswered("There is no rule yet. Write it in the place of the comment.")
    things = [thing(:book; title = :bible, price = 90, pages = 1200), thing(:game; title = :go, price = 51, players = 2),
              thing(:ebook; title = :course, price = 70, megabytes = 9), thing(:lamp; title = :sun, price = 200, color = :red),
              thing(:book; title = :tales, price = 50, pages = 80), thing(:game; title = :cards, price = 5, players = 4)]
    facts, problem = after(shop_of(things...), more_kinds, rules)
    isnothing(problem) || return problem
    found = Set{Any}(f.arguments for f in facts if f.predicate === :insure)
    isempty(found) && return not_yet("Your rule doesn't find anything. Does its pattern name the fields, as in `title=_title`? And are the names right?")
    all(a -> a isa Tuple && length(a) == 1, found) || return not_yet("The new fact should have only the title, as in `insure(atlas)`.")
    found = Set(only.(found))
    found ⊆ Set(t.arguments.title for t in things) || return not_yet("The new fact should have the **title** of the item.")
    (:tales in found && :cards in found) && return not_yet("Your rule takes cheap items, too. Where is the constraint for the price?")
    :tales in found && return not_yet("A book for exactly 50 doesn't cost **more** than 50.")
    :cards in found && return not_yet("Your rule insures a game for 5, which isn't more than 50.")
    for (title, kind) in ((:bible, "book"), (:go, "game"), (:course, "ebook"), (:sun, "lamp"))
        title in found || return not_yet("Your rule misses a `$kind` that costs more than 50. Which fields does each item have, and which kind is above all of them?")
    end
    length(rules.rules) > 1 && return not_yet("It works, but one rule is enough.")
    correct("I also tried it with a lamp, which your rule had never heard of. A lamp is an item, so it was insured.")
end

function check_postage(rules)
    is_ruleset(rules) || return no_ruleset()
    isempty(rules.rules) && return not_yet("The rules are gone. Without them, there is no postage at all.")
    things = [thing(:book; title = :tales, price = 50, pages = 80), thing(:game; title = :go, price = 51, players = 2),
              thing(:ebook; title = :course, price = 70, megabytes = 9), thing(:ebook; title = :guide, price = 3, megabytes = 1)]
    facts, problem = after(shop_of(things...), rules)
    isnothing(problem) || return problem
    postage = about(facts, :postage)
    all(a -> a isa Tuple && length(a) == 2, postage) || return not_yet("Keep the form of the facts: `postage(atlas, 3)`.")
    prices(title) = sort([p for (t, p) in postage if t === title])
    if prices(:course) == [0, 3] && prices(:tales) == prices(:go) == [3]
        any(r -> !iszero(r.priority), rules.rules) && return not_yet("E-books still have both. A priority says who goes first, but the other rule runs all the same.")
        return unanswered("E-books have two postages, 0 and 3. Why is the first rule about them as well?")
    end
    for (title, kind, right) in ((:tales, "book", 3), (:go, "game", 3), (:course, "ebook", 0), (:guide, "ebook", 0))
        found = prices(title)
        found == [right] && continue
        isempty(found) && return not_yet("A `$kind` has no postage now. It should be $right.")
        return not_yet("The postage of a `$kind` should be $right, and your rules say $(join(found, " and ")).")
    end
    how = any(r -> length(r.preconditions) > 1, rules.rules) ? "The general rule now says what it isn't about. That is short, but each new exception makes it longer." :
          "Now each kind has one rule about its postage. A new kind only has to say if it is a parcel, or whatever you called it."
    correct(how)
end

end
