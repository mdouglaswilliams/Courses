"""
Checks the exercises of lesson 2, "Time in steps". They are here so that the notebook doesn't
give the answers away.
"""
module Checks

using ..Tools

export check_table, check_step, check_accuracy, check_bounce, check_too_large

number(x) = x isa Real && !(x isa Bool)
pair(x) = x isa Union{Tuple,AbstractVector} && length(x) == 2 && all(number, x)

"The first line of an error's message."
reason(error) = first(split(sprint(showerror, error), '\n'))

"What the learner's function returns, or the box that says why it returns nothing useful."
function call(f, name, arguments)
    result = try
        # Called directly, Julia can take it for a function that never fails, and leave out the try
        Base.invokelatest(f, arguments...)
    catch error
        return nothing, not_yet("Your function stopped with an error:\n\n```\n$(reason(error))\n```")
    end
    pair(result) && return result, nothing
    nothing, not_yet("`$name($(join(arguments, ", ")))` should return two numbers, a height and a velocity. It returns `$(repr(result))`.")
end

same(x, y) = all(isapprox.(Tuple(x), y; atol = 1e-9))

# Exercise 1

function check_table(heights)
    heights isa AbstractVector && length(heights) == 5 ||
        return not_yet("Keep `my_heights` a list of five numbers.")
    all(ismissing, heights[4:5]) && return unanswered("Replace each `missing` with a height.")
    for (i, answer) in enumerate((20, 20, 17.5, 12.5, 5))
        time = plain_time((i - 1) / 2)
        ismissing(heights[i]) && return unanswered("Good so far. Now the height at $time seconds.")
        number(heights[i]) || return not_yet("The height at $time seconds needs to be a number.")
        heights[i] ≈ answer && continue
        i <= 3 && return not_yet("The first three heights were already right. Put back `20, 20, 17.5`.")
        return not_yet(
            i == 4 && heights[4] ≈ 10 || i == 5 && heights[5] ≈ 2.5 ?
                "You used the velocity at the **end** of the step. Use the one at its start, from the row above." :
            i == 4 ? "Look at 1.5 seconds again. The step starts at 17.5 meters with a velocity of -10, and takes half a second." :
                "Look at 2 seconds again. The step starts at 12.5 meters with a velocity of -15, and takes half a second.")
    end
    correct("After 2 seconds the ball is still 5 meters up. Remember that number.")
end

plain_time(t) = isinteger(t) ? string(Int(t)) : string(t)

# Exercise 2

function check_step(f)
    f isa Function || return not_yet("Keep `my_step` a function.")
    # The second goes up, so that a function that only falls is found out
    for (height, velocity, dt) in ((17.5, -10.0, 0.5), (3.0, 8.0, 0.25), (20.0, 0.0, 0.1))
        result, problem = call(f, "my_step", (height, velocity, dt))
        isnothing(result) && return problem
        answer = (height + velocity * dt, velocity - 10dt)
        same(result, answer) && continue
        with = "`my_step($height, $velocity, $dt)` returns a height of $(short(result[1])) and a velocity of $(short(result[2])). "
        result[2] ≈ answer[2] ||
            return not_yet(with * "The velocity was already right, so put back `new_velocity = velocity - 10 * dt`.")
        result[1] ≈ height && return not_yet(with * "The height hasn't changed. How far does the ball move in `dt` seconds?")
        result[1] ≈ height + answer[2] * dt &&
            return not_yet(with * "You used the new velocity for the height. That is a method too, but it isn't the one that you did by hand. Use `velocity`.")
        result[1] ≈ height - velocity * dt &&
            return not_yet(with * "The ball goes the wrong way. A falling ball already has a negative velocity, so add.")
        result[1] ≈ height + velocity &&
            return not_yet(with * "That moves the ball for a whole second. The step takes only `dt`.")
        return not_yet(with * "The height should be $(short(answer[1])).")
    end
    correct("It gives the same numbers as by hand, and it is right for a ball on its way up too.")
end

short(x) = string(round(x; digits = 3))

# Exercise 3

function check_accuracy(dt)
    ismissing(dt) && return unanswered()
    number(dt) || return not_yet("The answer needs to be a number, such as `0.05`.")
    dt <= 0 && return not_yet("Time has to move forward, so the step must be more than 0.")
    dt ≈ 0.001 && return correct("The error is 10 times the step here, so 0.001 gives 0.01 meters. That takes 2,000 steps for a fall of 2 seconds.")
    dt < 0.001 && return not_yet("That is close enough, but a larger step would be too, and take less work.")
    not_yet("With that step the height is off by $(short(10dt)) meters. Halving the step halves the error. What does a step ten times smaller do?")
end

# Exercise 4

function check_bounce(f)
    f isa Function || return not_yet("Keep `my_bounce` a function.")
    for (height, velocity) in ((-1.0, -20.0), (5.0, -10.0), (3.0, 8.0))
        result, problem = call(f, "my_bounce", (height, velocity))
        isnothing(result) && return problem
        answer = height < 0 ? (0.0, -0.75velocity) : (height, velocity)
        same(result, answer) && continue
        with = "`my_bounce($height, $velocity)` returns a height of $(short(result[1])) and a velocity of $(short(result[2])). "
        height >= 0 && return not_yet(with * "This ball isn't below the ground, so nothing should change.")
        same(result, (height, velocity)) && return not_yet("Nothing happens yet when the ball is below the ground. Change what the function returns then.")
        result[2] ≈ 0.75velocity && return not_yet(with * "The ball has slowed down, but it is still on its way down. Turn it around.")
        result[2] ≈ -velocity && return not_yet(with * "The ball has turned around, but it should keep only 75% of its speed.")
        result[2] ≈ answer[2] || return not_yet(with * "A ball that comes down at -20 should go up at 15.")
        return not_yet(with * "The velocity is right. Now put the ball back on the ground, at 0.")
    end
    correct("The ball turns around on the ground, and nothing happens to it in the air.")
end

# Exercise 5

function check_too_large(dt)
    ismissing(dt) && return unanswered("Move the slider, and look at the top of the first bounce.")
    number(dt) || return not_yet("The answer needs to be a number, such as `0.05`.")
    dt ≈ 0.5 && return correct("In steps of half a second, the ball bounces up to 22.5 meters. It should reach 11.25.")
    dt ≈ 1 && return not_yet("That one is too large, but it isn't the smallest. Try the one before it.")
    dt < 0.5 && return not_yet("With that step, the first bounce is still lower than 20 meters. Look at the scale on the left.")
    not_yet("Choose one of the steps of the slider.")
end

end
