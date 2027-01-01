"""
Checks the exercises of lesson 5, "Taking control: the Towers of Hanoi", and draws the towers. They are here
so that the notebook doesn't give the answers away.
"""
module Checks

using ..Tools, ..Watch
using Retiform

export check_moves, check_goals, check_move_ring, check_target, check_count, show_moves, tower, moves_of

const PEGS = (:left, :middle, :right)

failed(error) = not_yet("It stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")

# The puzzle

"The facts about the pegs and some rings, all on the left, and the peg to which they should go."
tower(rings; target = :right) = facts_only(((:peg, p) for p in PEGS)..., (:target, target), ((:ring, k, :left) for k in 1:rings)...)

"The moves among the steps of the engine, each as a ring and the peg where it goes."
function moves_of(steps)
    moves = Tuple{Int,Symbol}[]
    for step in steps, fact in step.so
        m = match(r"^ring\((\d+), (\w+)\)$", fact)
        m === nothing || push!(moves, (parse(Int, m[1]), Symbol(m[2])))
    end
    return moves
end

"Why a move isn't allowed, or nothing. `pegs` has the peg of each ring."
function forbidden(pegs, ring, to)
    from = pegs[ring]
    from == to && return "ring $ring is on the $to peg already"
    above = findfirst(==(from), pegs[1:ring-1])
    isnothing(above) || return "ring $above lies on top of ring $ring"
    smaller = findfirst(==(to), pegs[1:ring-1])
    isnothing(smaller) || return "ring $ring would lie on ring $smaller, which is smaller"
    return nothing
end

"The pegs of the rings at the start and after each move, and the first move that isn't allowed."
function play(rings, moves)
    states = [fill(:left, rings)]
    for (k, (ring, to)) in enumerate(moves)
        why = forbidden(last(states), ring, to)
        isnothing(why) || return states, "Move $k isn't allowed: $why."
        push!(states, [i == ring ? to : p for (i, p) in enumerate(last(states))])
    end
    return states, nothing
end

"What is wrong with the form of a list of rings and pegs, or nothing."
function wrong_form(answer)
    answer isa AbstractVector || return not_yet("Write a list, such as `[(1, :right), (2, :middle)]`.")
    for item in answer
        item isa Tuple && length(item) == 2 || return not_yet("Write each item as a ring and a peg, such as `(1, :right)`.")
        item[1] isa Integer && item[1] in 1:3 || return not_yet("The rings are 1, 2 and 3. There is no ring `$(item[1])`.")
        item[2] in PEGS || return not_yet("The pegs are `:left`, `:middle` and `:right`, with a colon. There is no `$(repr(item[2]))`.")
    end
    return nothing
end

"A picture of the three rings after each move."
function show_moves(moves)
    isnothing(wrong_form(moves)) || return HTML("<p>The list doesn't have the right form yet.</p>")
    states, problem = play(3, moves)
    picture(k) = begin
        pegs, io = states[k], IOBuffer()
        title = k == 1 ? "start" : "$(k - 1): ring $(moves[k-1][1]) to $(moves[k-1][2])"
        print(io, """<svg viewBox="0 0 160 84" role="img" aria-label="$title" style="width:155px;font:12px system-ui,sans-serif" fill="currentColor">""",
              """<text x="80" y="12" text-anchor="middle">$title</text><line x1="4" x2="156" y1="78" y2="78" stroke="currentColor" stroke-opacity=".6"/>""")
        for (x, peg) in zip((28, 80, 132), PEGS)
            print(io, """<line x1="$x" x2="$x" y1="28" y2="78" stroke="currentColor" stroke-width="2" stroke-opacity=".35"/>""")
            for (level, ring) in enumerate(reverse(findall(==(peg), pegs)))
                wide = 12 + 11ring
                color = k > 1 && moves[k-1][1] == ring ? "#d9730d" : "#2f6fb5"
                print(io, """<rect x="$(x - wide / 2)" y="$(78 - 14level)" width="$wide" height="12" rx="4" fill="$color"/>""",
                      """<text x="$x" y="$(88 - 14level)" text-anchor="middle" font-size="10" font-weight="700" style="fill:#fff">$ring</text>""")
            end
        end
        String(take!(io)) * "</svg>"
    end
    note = isnothing(problem) ? "" : "<p><b>$problem</b></p>"
    HTML("""<div style="display:flex;flex-wrap:wrap;gap:.6rem 1rem">$(join(picture(k) for k in eachindex(states)))</div>$note""")
end

# Exercise 1

function check_moves(answer)
    problem = wrong_form(answer)
    isnothing(problem) || return problem
    states, problem = play(3, answer)
    isnothing(problem) || return not_yet(problem)
    if !all(==(:right), last(states))
        answer == [(1, :right)] && return unanswered("That is a good first move. Go on from there.")
        ring = findlast(!=(:right), last(states))
        return not_yet("So far, every move is allowed. But ring $ring is still on the $(last(states)[ring]) peg.")
    end
    length(answer) > 7 && return not_yet("It works, in $(length(answer)) moves. But 7 are enough. When does ring 3 move, and where must the other two be just before that?")
    correct("7 moves, and fewer aren't possible. Ring 3 moves only once, and just before that, the other two are in the middle.")
end

# Exercise 2

function check_goals(answer)
    problem = wrong_form(answer)
    isnothing(problem) || return problem
    right = [(3, :right), (2, :middle), (1, :right)]
    answer == right && return correct("Ring 1 can go at once. And now you know why the first move is to the **right**, and not to the middle.")
    answer == right[1:1] && return unanswered("This is the big goal. What is the largest ring that is in its way, and where should it go?")
    (isempty(answer) || first(answer) != right[1]) && return not_yet("Start with the big goal, `(3, :right)`.")
    if answer[2][1] == 1
        return not_yet("Ring 1 is in the way too. But take the **largest** ring that is in the way of ring 3.")
    elseif answer[2] != right[2]
        return not_yet("Ring $(answer[2][1]) has to get out of the way of ring 3, which goes from left to right. Which peg do the two not need?")
    end
    length(answer) == 2 && return not_yet("Can ring 2 go to the middle now? What lies on top of it?")
    answer[3][1] == 1 || return not_yet("Only ring 1 lies on ring 2.")
    answer[3] != right[3] && return not_yet("Ring 2 wants to go from left to the middle. So ring 1 has to go to the peg that is neither of them.")
    not_yet("The first three goals are right. The third one can be reached at once, so stop there.")
end

# Exercise 3

"Run rules with some facts, and return the facts at the end as tuples, or the box that says what is wrong."
function after(rules, facts)
    rules isa Ruleset || return nothing, not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    isempty(rules.rules) && return nothing, unanswered("There is no rule yet. Write it in the place of the comment.")
    result = try
        run_rules(facts_only(facts...), rules; limit = 100)
    catch error
        return nothing, failed(error)
    end
    result.finished || return nothing, not_yet("The engine was still busy after 100 steps. Your rule wakes itself up again and again.")
    return Set((f.predicate, values(f.arguments)...) for f in result.facts), nothing
end

const ALL_PEGS = [(:peg, p) for p in PEGS]
ring_facts(pegs) = [(:ring, k, p) for (k, p) in enumerate(pegs)]

function check_move_ring(rules)
    # Where the rings are, the goal, and if it can be reached at once
    cases = [([:left], (1, :left, :right), true, "Ring 1 is alone on the left, and should go to the right."),
             ([:middle, :left, :left], (2, :left, :right), true, "Ring 2 should go from left to right, and ring 1 is in the middle. Ring 3 is below ring 2, and doesn't matter."),
             ([:middle, :left, :right], (2, :left, :right), true, "Ring 2 should go from left to right, where ring 3 is. A smaller ring may lie on a larger one."),
             ([:left, :left], (2, :left, :right), false, "Ring 2 should go from left to right, but ring 1 lies **on top** of it."),
             ([:right, :left], (2, :left, :right), false, "Ring 2 should go from left to right, but the **smaller** ring 1 is there already.")]
    for (pegs, (ring, from, to), possible, why) in cases
        found, problem = after(rules, [ALL_PEGS; ring_facts(pegs); (:move, ring, from, to)])
        isnothing(problem) || return problem
        places = [p for (name, k, p) in (f for f in found if first(f) === :ring && length(f) == 3) if k == ring]
        goal = (:move, ring, from, to) in found
        if possible
            places == [from] && return not_yet("$why Your rule doesn't move it.")
            length(places) > 1 && return not_yet("$why Now it is in two places at once. Remove the old fact about the ring: `@replace` does both.")
            places == [to] || return not_yet("$why Your rule doesn't put it there.")
            goal && return not_yet("The ring moves, but the goal is still there. Nobody can set a new one, as long as there is an old one.")
        else
            places == [from] || return not_yet("$why Your rule moves it anyway.")
            goal || return not_yet("$why Your rule removes the goal, although the ring hasn't moved.")
        end
        others = [f for f in ring_facts(pegs) if f[2] != ring]
        issubset(others, found) || return not_yet("$why Your rule changes another ring.")
    end
    correct("It moves a ring only if both pegs allow it, and then the goal is done and gone.")
end

# Exercise 4

function check_target(rules)
    cases = [([:left, :left, :left], :right, (3, :left, :right)), ([:left, :left, :left], :middle, (3, :left, :middle)),
             ([:left, :left, :middle], :middle, (2, :left, :middle)), ([:right, :middle, :right], :left, (3, :right, :left)),
             ([:left, :middle, :middle], :middle, (1, :left, :middle)), ([:middle, :middle, :middle], :middle, nothing)]
    # In both orders, as the engine takes the newest fact first, and a rule may be right by luck
    for (pegs, target, right) in cases, order in (identity, reverse)
        found, problem = after(rules, [ALL_PEGS; (:target, target); order(ring_facts(pegs))])
        isnothing(problem) || return problem
        goals = [Base.tail(f) for f in found if first(f) === :move]
        where_they_are = join(("ring $k is $(p == :middle ? "in the middle" : "on the $p")" for (k, p) in enumerate(pegs)), ", ")
        (:target, target) in found || return not_yet("The fact `target($target)` is gone. Later goals still need it.")
        if right === nothing
            isempty(goals) || return not_yet("All rings are on the target already, and your rule still sets the goal `move($(join(goals[1], ", ")))`.")
        elseif isempty(goals)
            return not_yet("The target is `$target`, and $where_they_are. Your rule sets no goal.")
        elseif length(goals) > 1
            return not_yet("The target is `$target`, and your rule sets $(length(goals)) goals at once. Keep `no(move(__))`, and the line about larger rings.")
        elseif goals[1] != right
            target != :right && goals[1][3] == :right && return not_yet("The target is `$target`, and your rule still wants to go to the right. Get the peg from the fact `target(…)`, and use it in all three places.")
            return not_yet("The target is `$target`, and $where_they_are. The goal should be `move($(join(right, ", ")))`, and your rule sets `move($(join(goals[1], ", ")))`.$(goals[1][1] < right[1] ? " The largest ring that isn't on the target goes first: keep the line about larger rings." : "")")
        end
    end
    # An old goal must be reached before a new one is set
    found, problem = after(rules, [ALL_PEGS; (:target, :middle); ring_facts([:left, :left]); (:move, 1, :left, :right)])
    isnothing(problem) || return problem
    count(f -> first(f) === :move, found) == 1 || return not_yet("Your rule sets a new goal, although there is one already. Keep `no(move(__))`.")
    correct("The other two rules stay as they are. They never knew where the tower goes, as they only look at the goal.")
end

# Exercise 5

function check_count(f)
    f isa Function || return not_yet("Keep `my_count` a function.")
    answers = try
        [Base.invokelatest(f, n) for n in 1:20]
    catch error
        error isa StackOverflowError && return not_yet("It calls itself for ever. Say what the answer is for a single ring.")
        return failed(error)
    end
    all(ismissing, answers) && return unanswered()
    all(x -> x isa Real, answers) || return not_yet("The function should return a number.")
    right = [2^n - 1 for n in 1:20]
    answers == right && return correct("Each ring more doubles the moves, and adds one. 64 rings would take 18,446,744,073,709,551,615 moves.")
    answers[1:4] == right[1:4] && return not_yet("It is right up to 4 rings. But for 5, the rules make 31 moves, and your function says $(answers[5]).")
    answers == right .+ 1 && return not_yet("Very close. It is always one too many.")
    wrong = findfirst(answers .!= right)
    not_yet("For $wrong $(wrong == 1 ? "ring" : "rings"), the answer is $(right[wrong]), and your function says $(answers[wrong]). To move ring $wrong$(wrong == 1 ? "" : ", how often does the tower above it have to move")?")
end

end
