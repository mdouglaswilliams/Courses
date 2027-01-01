"""
Checks the exercises of lesson 1, "Just enough Julia". They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using ..Tools

export check_by_hand, check_tosses, check_average, check_exact, check_tries

number(x) = x isa Real && !(x isa Bool)

"The first line of an error's message."
reason(error) = first(split(sprint(showerror, error), '\n'))
stopped(error) = not_yet("Your function stopped with an error:\n\n```\n$(reason(error))\n```")

# Exercise 1

function check_by_hand(answer)
    ismissing(answer) && return unanswered()
    number(answer) || return not_yet("The answer needs to be a number.")
    answer == 9 && return correct("Tosses 7, 8 and 9 are the first three heads in a row. The heads at 2 and 3 don't help, as the tails at 4 undoes them.")
    answer == 5 && return not_yet("Toss 5 is the third head in all, but these three heads aren't in a row.")
    answer == 7 && return not_yet("That is where the three heads begin. How many tosses have been made when the third one lands?")
    answer == 10 && return not_yet("You can stop as soon as the third head lands, so the last toss isn't needed.")
    answer == 3 && return not_yet("That is how many heads you need. How many tosses did it take to get them?")
    not_yet("Go through the tosses from the left, and count heads. At every T, start counting from 0 again.")
end

# Exercise 2

struct NoMoreTosses <: Exception end

"A coin that lands as `script` says. It then throws an error, so that no loop goes on for ever."
function scripted_coin(script, used)
    function ()
        used[] += 1
        used[] > length(script) && throw(NoMoreTosses())
        script[used[]] == 'H'
    end
end

# How many heads in a row, the coin, and the number of tosses that it takes
const SCRIPTS = [(3, "THHTHTHHHT", 9), (1, "TTHT", 3), (2, "HTHHT", 4), (4, "HHHTHHHHT", 8)]

function check_tosses(f)
    f isa Function || return not_yet("Keep `my_tosses` a function.")
    for (n, script, answer) in SCRIPTS
        used = Ref(0)
        result = try
            f(n, scripted_coin(script, used))
        catch error
            error isa NoMoreTosses || return stopped(error)
            return not_yet("With $n in a row and the tosses `$script`, your function was still tossing at the end. Does `heads` go up at every head, and back to 0 only at tails?")
        end
        used[] == 0 && return not_yet("Your function never calls `toss()`, so this box can't give it a coin.")
        result == answer && continue
        with = "With $n in a row and the tosses `$script`, your function returns `$(repr(result))`, and it should be $answer. "
        isnothing(result) && return not_yet("Your function returns nothing. End it with `return tosses`.")
        return not_yet(with * (
            result == n ? "Does it return the heads instead of the tosses?" :
            used[] < answer ? "It counts all of the heads, even those before a tails. What should happen to `heads` when the coin lands on tails?" :
            "It makes the right number of tosses, but doesn't count them right."))
    end
    correct("Your function gives 9 for the tosses of exercise 1, the same as by hand, and it is right for three other coins too.")
end

# Exercise 3

function check_average(f)
    f isa Function || return not_yet("Keep `my_average` a function.")
    for (list, answer) in (([1, 2, 3, 6], 3), ([4, 5], 4.5), ([7], 7))
        result = try
            f(list)
        catch error
            return stopped(error)
        end
        ismissing(result) && return unanswered("Replace `missing` with a calculation that uses `list`.")
        number(result) || return not_yet("`my_average($list)` should be a number.")
        result ≈ answer && continue
        result == sum(list) && return not_yet("That is the sum. Divide it by how many numbers there are.")
        result == length(list) && return not_yet("That is how many numbers there are. Divide the sum by it.")
        return not_yet("`my_average($list)` is $result, and it should be $answer. It has to work for a list of any length.")
    end
    correct("It works for lists of any length.")
end

# Exercise 4

function check_exact(f)
    f isa Function || return not_yet("Keep `my_exact` a function.")
    for n in 1:10
        result = try
            # Called directly, Julia can take it for a function that never fails, and leave out
            # the try. An endless recursion then isn't caught.
            Base.invokelatest(f, n)
        catch error
            error isa StackOverflowError && return not_yet("Your function calls itself for ever. Give it a first case: for `n == 1` the answer is 2.")
            return stopped(error)
        end
        ismissing(result) && return unanswered("Replace `missing` with a calculation that uses `n`.")
        number(result) || return not_yet("`my_exact($n)` should be a number.")
        answer = 2^(n + 1) - 2
        result ≈ answer && continue
        result == 2^(n + 1) && return not_yet("You are close. It is 2 too many for every `n`.")
        # 2^n is right for n = 1, so this shows at n = 2
        n > 1 && result == 2^n && return not_yet("That is right for one head, but for two in a row it gives 4. The rule gives 2 × 2 + 2 = 6. How far is each of 2, 6, 14 and 30 from a power of 2?")
        return not_yet("For $n in a row you get $result, and it should be " * (n == 1 ? "2." : "2 × $(2^n - 2) + 2 = $answer."))
    end
    correct("It is right for 1 to 10 in a row. Ten heads in a row take 2,046 tosses on average.")
end

# Exercise 5

function check_tries(tries)
    ismissing(tries) && return unanswered()
    number(tries) || return not_yet("The answer needs to be a number, such as `50_000`.")
    900_000 <= tries <= 1_100_000 && return correct("Ten times closer takes a hundred times as many tries. That is true of nearly every average that you estimate this way.")
    tries == 100_000 && return not_yet("Ten times as many tries doesn't bring you ten times closer. Compare the rows of 100 and 10,000 tries: how much narrower is the second?")
    tries == 100 && return not_yet("A hundred times as many is right. So how many tries is that, starting from 10,000?")
    tries < 100_000 && return not_yet("That isn't enough. Compare the rows of 100 and 10,000 tries: how much narrower is the second?")
    not_yet(tries < 900_000 ? "That is closer, but not ten times. Compare the rows of 100 and 10,000 tries." :
            "That would do it, but fewer would too. Compare the rows of 100 and 10,000 tries.")
end

end
