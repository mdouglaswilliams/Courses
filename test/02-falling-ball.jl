# Lesson 2, time in steps: a falling and bouncing ball

step(height; velocity = "velocity - 10 * dt", result = "new_height, new_velocity") =
    "function my_step(height, velocity, dt)\n\tnew_height = $height\n\tnew_velocity = $velocity\n\treturn $result\nend"
bounce(below; other = "height, velocity") =
    "function my_bounce(height, velocity)\n\tif height < 0\n\t\treturn $below\n\telse\n\t\treturn $other\n\tend\nend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_2 = [
    ("my_heights", "check_table(", "my_heights = [20, 20, 17.5, 12.5, 5]",
     ["my_heights = [20, 20, 17.5, 10, missing]" => "end of the step",
      "my_heights = [20, 20, 17.5, 12.5, 2.5]" => "end of the step",
      "my_heights = [20, 20, 17.5, 15, 5]" => "1.5 seconds again",
      "my_heights = [20, 20, 17.5, 12.5, 0]" => "2 seconds again",
      "my_heights = [20, 17.5, 12.5, 5, -5]" => "already right",
      "my_heights = [20, 20]" => "five numbers",
      "my_heights = [20, 20, 17.5, \"a\", 5]" => "to be a number"]),
    ("function my_step(", "check_step(", step("height + velocity * dt"),
     [step("height + new_velocity * dt"; result = "height + (velocity - 10dt) * dt, new_velocity") => "stopped with an error",
      step("height + (velocity - 10 * dt) * dt") => "the new velocity",
      step("height - velocity * dt") => "wrong way",
      step("height + velocity") => "whole second",
      step("height + 1") => "should be 12.5",
      step("height + velocity * dt"; velocity = "velocity") => "velocity was already right",
      step("height + velocity * dt"; result = "new_height") => "two numbers"]),
    ("good_step", "check_accuracy(", "good_step = 0.001",
     ["good_step = 0.01" => "off by 0.1 meters", "good_step = 0.0001" => "larger step",
      "good_step = 0" => "more than 0", "good_step = \"x\"" => "to be a number"]),
    ("function my_bounce(", "check_bounce(", bounce("0.0, -0.75 * velocity"),
     [bounce("0.0, 0.75 * velocity") => "Turn it around", bounce("0.0, -velocity") => "only 75%",
      bounce("height, -0.75 * velocity") => "back on the ground", bounce("0.0, 3") => "go up at 15",
      bounce("0.0, -0.75 * velocity"; other = "0.0, -0.75 * velocity") => "nothing should change",
      bounce("0.0") => "two numbers", bounce("0.0, -0.75 * speed") => "speed"]),
    ("too_large", "check_too_large(", "too_large = 0.5",
     ["too_large = 1.0" => "isn't the smallest", "too_large = 0.25" => "still lower",
      "too_large = 0.7" => "of the slider"]),
]

open_lesson("02-falling-ball.jl")

@testset "Lesson 2, a falling ball" begin

test_untouched()
test_exercises(LESSON_2; not_yet = ["check_step(", "check_bounce("])

@testset "the controls" begin
    for (i, off) in enumerate(("0.1", "0.5", "1.0", "2.5", "5.0"))
        set_control!(:dt, i)
        @test isempty(red_cells())
        @test occursin("<strong>$off meters</strong>", string(find_cell("show_fall(dt").output.body))
    end
    for (i, dt) in enumerate((0.01, 0.05, 0.1, 0.25, 0.5, 1.0))
        set_control!(:bounce_dt, i)
        @test in_notebook(:bounce_dt) == dt
        @test isempty(red_cells())
        @test !occursin("NaN", find_cell("show_bounce(bounce_dt").output.body)
    end
end

@testset "the playback" begin
    html = string(find_cell("playback(").output.body)
    println("size of the playback: ", sizeof(html))
    top(dt) = in_notebook(:(let (t, h) = fall_and_bounce($dt, 10), down = findall(==(0), h); maximum(h[down[1]:down[2]]) end))
    shown_tops = [parse(Float64, m[1]) for m in eachmatch(r"</td><td>([\d.]+)</td></tr>", html)]
    println("first bounces: ", shown_tops)
    @test shown_tops == [11.25; [round(top(dt); digits = 1) for dt in (0.5, 0.25, 0.1, 0.01)]]
    # The page gets what the simulation gave
    heights = [parse.(Float64, split(m[1], ",")) for m in eachmatch(r"heights:\[([^\]]*)\]", html)]
    @test heights ≈ [last(in_notebook(:(fall_and_bounce($dt, 10)))) for dt in (0.5, 0.25, 0.1, 0.01)] atol = 0.006 * sqrt(1200)
    @test all(length(h) == 10 / dt + 1 for (h, dt) in zip(heights, (0.5, 0.25, 0.1, 0.01)))
    # "So it hits the ground too late, and has become too fast by then"
    @test all(findfirst(==(0), h) - 1 > 2 / dt for (h, dt) in zip(heights, (0.5, 0.25, 0.1, 0.01)))
end

@testset "the numbers in the text are right" begin
    @test in_notebook(:(fall(0.5, 2))) == ([0, 0.5, 1, 1.5, 2], [20, 20, 17.5, 12.5, 5])
    @test abs(in_notebook(:(last(fall(0.001, 2)[2])))) ≈ 0.01 atol = 1e-9
    # The top of the first bounce, exactly and in steps
    @test in_notebook(:(maximum(exact_height, 2:0.001:5))) ≈ 11.25
    top(dt) = in_notebook(:(let (t, h) = fall_and_bounce($dt, 4.5); maximum(h[t .> 2]) end))
    @test top(0.25) ≈ 16.4 atol = 0.01
    @test top(0.5) == 22.5
    @test top(0.01) ≈ 11.25 atol = 0.2
    # It lands at 2 seconds, and comes to rest at 14
    @test abs(in_notebook(:(exact_height(2)))) < 1e-9
    @test 2 + sum(2 * 20 * 0.75^k / 10 for k in 1:200) ≈ 14
    # Adding 0.1 ten times isn't enough, so that the loop takes 11 steps
    @test foldl(+, fill(0.1, 10)) == 0.9999999999999999
    @test occursin("11", string(find_cell("let\n\ttime = 0.0").output.body))
end

end

close_lesson()
