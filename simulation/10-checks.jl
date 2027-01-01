"""
Checks the exercises of lesson 10, "Processes that talk to each other". They are here so that the
notebook doesn't give the answers away.
"""
module Checks

using ..Tools

export check_finish, check_change, check_master, check_largest, check_shares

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

"An answer that can't be used, with the hint that says why."
struct Unusable <: Exception
    hint::String
end

function failed(error, what = "Your function")
    error = cause(error)
    error isa Unusable && return not_yet(error.hint)
    not_yet("$what stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")
end

short(x) = replace(string(round(x; digits = 2)), "-" => "−")
number(x) = x isa Real && !(x isa Bool)
same(a, b) = length(a) == length(b) && all(isapprox.(a, b; atol = 1e-6))

# Exercise 1

function check_finish(finish)
    finish isa Union{Tuple,AbstractVector} && length(finish) == 2 || return not_yet("Keep `my_finish` a list of two numbers.")
    all(ismissing, finish) && return unanswered("Start with ship A. How much work is left when ship B comes, at hour 6?")
    a, b = finish
    ismissing(a) || number(a) || return not_yet("The answers need to be numbers.")
    ismissing(b) || number(b) || return not_yet("The answers need to be numbers.")
    if !ismissing(a) && !(a ≈ 18)
        a == 12 && return not_yet("Ship A would be done at 12 if it stayed alone. But at hour 6, it loses a crane.")
        a == 24 && return not_yet("Ship A has one crane only from hour 6 on. Before that, it had two.")
        return not_yet("Look at ship A again. In 6 hours with two cranes, 12 of its 24 crane-hours are done. The rest goes on with one crane.")
    end
    ismissing(a) && return unanswered("Now ship A. How much work is left when ship B comes, at hour 6?")
    ismissing(b) && return unanswered("Ship A is right. How much work does ship B have left at hour 18?")
    b ≈ 22 && return correct("Ship A gets slower at hour 6, and ship B gets faster at hour 18.")
    b == 26 && return not_yet("Ship B would be done at 26 with one crane. But when ship A leaves, at hour 18, it gets the second one.")
    b == 16 && return not_yet("Ship B has only one crane at first, as ship A is still there.")
    b == 4 && return not_yet("Ship B needs 4 more hours after ship A has left. At which hour is that?")
    not_yet("Look at ship B again. From hour 6 to 18, it has one crane. The rest goes twice as fast.")
end

# Traffic for the tests: the ships of exercise 1, and then one more, who has to wait in the queue
const TWO = (; arrivals = [0, 6], work = [24, 20])
const THREE = (; arrivals = [0, 6, 8], work = [24, 20, 10])
# When they are done: A leaves at 18, B has 8 left then and shares with C until 26, and C has 2 left
const TWO_DONE = [18, 22]
const THREE_DONE = [18, 26, 27]

# Exercise 2

function check_change(f, run_interrupts)
    f isa Function || return not_yet("Keep `my_change` a function.")
    function change(ship, old, new)
        Base.invokelatest(f, ship, old, new)
        # Stop here, as the next change would fail with an error that doesn't say why
        ship.state === :interrupted &&
            throw(Unusable("The ship is interrupted, and never goes on. After `interrupt`, a ship stands still until you `resume` it."))
    end
    two, three = try
        run_interrupts(TWO; change), run_interrupts(THREE; change)
    catch error
        return failed(error)
    end
    same(two, TWO_DONE) && same(three, THREE_DONE) &&
        return correct("The two ships of exercise 1 are done at 18 and 22.")
    test = "For the two ships of exercise 1, "
    any(isnan, two) && return not_yet(test * "ship $(isnan(two[1]) ? "A" : "B") is never done.")
    same(two, [12, 26]) && return not_yet(test * "they are done at 12 and 26, as if nobody had changed their cranes. Change `notice.time` between `interrupt` and `resume`.")
    same(two, [9, 43]) && return not_yet(test * "ship A gets faster when it loses a crane. The change is the wrong way round.")
    not_yet(test * "they should be done at 18 and 22, and with your function it is $(short(two[1])) and $(short(two[2])). The work left is `notice.time * old`. How long does that take with `new` cranes?")
end

# Exercise 3

function check_master(new_master, run_messages)
    new_master isa Function || return not_yet("Keep `my_master` a process.")
    make() = Base.invokelatest(new_master)
    two, three = try
        run_messages(TWO, make), run_messages(THREE, make)
    catch error
        return failed(error, "The harbor")
    end
    same(two, TWO_DONE) && same(three, THREE_DONE) &&
        return correct("Ships that leave hand on their cranes, to the next one in the queue or to the one who stays.")
    any(isnan, two) && return not_yet("Of the two ships of exercise 1, not all are done. Somebody waits for ever. Look at `waiting_processes()`, and at section 7.")
    if !same(two, TWO_DONE)
        same(two, [18, 26]) && return not_yet("When ship A leaves, ship B goes on with one crane. If the queue is empty and a ship is still at the dock, it should get two.")
        return not_yet("With the two ships of exercise 1, they should be done at 18 and 22, and with your master it is $(short(two[1])) and $(short(two[2])).")
    end
    test = "Two ships work. Then a third ship comes, and has to wait in the queue. "
    isnan(three[3]) && return not_yet(test * "It is never let in. If the queue isn't empty, take the first one out with `popfirst!`, put it at the dock, and put its crane on the list `changes`.")
    same(three[1:1], THREE_DONE[1:1]) || return not_yet(test * "That shouldn't change when ship A is done.")
    not_yet(test * "The ships should be done at 18, 26 and 27, and with your master it is $(join(short.(three), ", ", " and ")). Did you put the next ship at the `dock`, and give it **one** crane?")
end

# Exercise 4

function check_largest(f)
    f isa Function || return not_yet("Keep `my_largest_difference` a function.")
    cases = [([1.0, 5.0, 3.0], [1.5, 2.0, 3.0]) => 3.0, ([1.0, 2.0, 3.0], [1.0, 6.0, 2.0]) => 4.0]
    found = try
        [Base.invokelatest(f, copy(a), copy(b)) for ((a, b), _) in cases]
    catch error
        return failed(error)
    end
    all(ismissing, found) && return unanswered("Take the differences, drop their signs, and find the largest.")
    all(number, found) || return not_yet("The function should return one number.")
    found ≈ [3, 4] && return correct("It doesn't matter which of the two lists has the larger number.")
    test = "For `[1, 2, 3]` and `[1, 6, 2]`, the largest difference is 4, and yours is $(short(found[2])). "
    found ≈ [3, 1] && return not_yet(test * "Here the second list has the larger number, so the difference is negative. Drop the sign with `abs.(…)`.")
    found ≈ [0.5, 4] && return not_yet("For `[1, 5, 3]` and `[1.5, 2, 3]`, the largest difference is 3, and yours is 0.5. Drop the sign with `abs.(…)`.")
    found ≈ [3.5, 5] && return not_yet(test * "You add up all the differences. Take only the largest, with `maximum`.")
    not_yet(test * "First take the differences, then drop the signs, and then find the largest.")
end

# Exercise 5

function check_shares(f)
    f isa Function || return not_yet("Keep `my_shares` a function.")
    cases = [(2, 1) => [2], (2, 2) => [1, 1], (3, 2) => [2, 1], (4, 3) => [2, 1, 1], (5, 3) => [2, 2, 1], (2, 3) => [1, 1, 0]]
    for ((cranes, ships), right) in cases
        found = try
            Base.invokelatest(f, cranes, ships)
        catch error
            return failed(error)
        end
        found isa Union{Tuple,AbstractVector} && all(number, found) || return not_yet("The function should return a list of numbers.")
        found = collect(found)
        found == right && continue
        test = "For $cranes cranes and $ships ship$(ships == 1 ? "" : "s"), it should be `$right`, and yours is `$found`. "
        length(found) == ships || return not_yet(test * "There should be one number for each ship.")
        all(isinteger, found) || return not_yet(test * "A crane can't be cut into pieces. `div` leaves out the fraction.")
        sum(found) > cranes && return not_yet(test * "That is more cranes than there are.")
        sum(found) < cranes && return not_yet(test * "Some cranes are left over. Give one more to each of the first `rem(cranes, ships)` ships.")
        found == reverse(right) && return not_yet(test * "The extra ones go to the **first** ships.")
        return not_yet(test * "Share them as equally as you can.")
    end
    correct("It works for any number of cranes and ships. With 2 cranes for 3 ships, the last one gets none.")
end

end
