# Lesson 1, just enough Julia: heads in a row

# my_tosses, with what goes in the loop and what it returns
tosses(loop; result = "return tosses", start = "") =
    "function my_tosses(n, toss)\n\ttosses = 0\n\theads = 0\n$start\twhile heads < n\n$loop\n\tend\n\t$result\nend"
const RIGHT = "\t\ttosses += 1\n\t\tif toss()\n\t\t\theads += 1\n\t\telse\n\t\t\theads = 0\n\t\tend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_1 = [
    ("by_hand", "check_by_hand(", "by_hand = 9",
     ["by_hand = 5" => "third head in all", "by_hand = 7" => "begin", "by_hand = 10" => "last toss",
      "by_hand = 3" => "how many heads you need", "by_hand = 4" => "from the left",
      "by_hand = \"9\"" => "a number"]),
    ("function my_tosses(", "check_tosses(", tosses(RIGHT),
     [tosses("\t\ttosses += 1\n\t\tif toss()\n\t\t\theads += 1\n\t\tend") => "lands on tails",
      # These would never end with a random coin
      tosses("\t\ttosses += 1\n\t\ttoss()") => "still tossing",
      tosses("\t\ttosses += 1\n\t\theads = toss() ? 1 : 0") => "still tossing",
      tosses(RIGHT; result = "return heads") => "heads instead",
      tosses(RIGHT; result = "nothing") => "returns nothing",
      tosses(replace(RIGHT, "tosses += 1" => "tosses += 2")) => "count them right",
      tosses(replace(RIGHT, "toss()" => "rand() < 0.5")) => "never calls",
      tosses(replace(RIGHT, "if toss()" => "if tos()")) => "stopped with an error"]),
    ("my_average", "check_average(", "my_average(list) = sum(list) / length(list)",
     ["my_average(list) = sum(list)" => "That is the sum", "my_average(list) = length(list)" => "Divide the sum",
      "my_average(list) = sum(list) / 4" => "any length", "my_average(list) = summ(list)" => "summ",
      "my_average = 3" => "a function"]),
    ("enough_tries", "check_tries(", "enough_tries = 1_000_000",
     ["enough_tries = 100_000" => "doesn't bring", "enough_tries = 100" => "starting from",
      "enough_tries = 20_000" => "isn't enough", "enough_tries = 500_000" => "closer",
      "enough_tries = 10_000_000" => "fewer would"]),
    ("my_exact", "check_exact(", "my_exact(n) = 2^(n + 1) - 2",
     ["my_exact(n) = 2^n" => "power of 2", "my_exact(n) = 2^(n + 1)" => "2 too many",
      "my_exact(n) = 14" => "should be 2", "my_exact(n) = 2 * my_exact(n - 1) + 2" => "for ever",
      "my_exact(n) = 2n" => "it gives 4"]),
]

open_lesson("01-heads-in-a-row.jl")

@testset "Lesson 1, heads in a row" begin

test_untouched()
test_exercises(LESSON_1; not_yet = ["check_tosses("])

@testset "the other solution of exercise 5" begin
    cell = find_cell("my_exact")
    untouched = cell.code
    type!(cell, "my_exact(n) = n == 1 ? 2 : 2 * my_exact(n - 1) + 2")
    @test first(feedback("check_exact(")) == "Correct"
    @test occursin("2046", find_cell("compare(my_exact").output.body)
    type!(cell, untouched)
end

@testset "the controls" begin
    for n in 1:6
        set_control!(:in_a_row, n)
        @test isempty(red_cells())
        # The bar of the smallest number of tosses is the highest
        @test occursin("The most common number of tosses is $n", find_cell("histogram_chart(").output.body)
    end
    before = in_notebook(:ten_tries)
    set_control!(:again, 1)
    @test in_notebook(:ten_tries) != before
    # What the browser sends for the seventh choice
    set_control!(:guess, "puiselect-7")
    @test occursin("You guessed 8", find_cell("let\n\tquestion").output.body)
    @test isempty(red_cells())
end

# These are random, with room for more than five standard errors
@testset "the numbers in the text are right" begin
    tries = in_notebook(:([tosses_in_a_row(3) for i in 1:1_000_000]))
    mean = sum(tries) / length(tries)
    deviation = sqrt(sum(abs2, tries .- mean) / length(tries))
    @test mean ≈ 14 atol = 0.07
    @test count(==(3), tries) / length(tries) ≈ 1 / 8 atol = 0.002
    @test count(<=(14), tries) / length(tries) ≈ 0.65 atol = 0.005
    @test 2 * deviation / sqrt(10_000) ≈ 0.24 atol = 0.005
    # An average of ten tries is between 7 and 21 nearly always
    @test 14 - 2 * deviation / sqrt(10) ≈ 7 atol = 0.6
    # And a last look at the function that the lesson uses
    @test all(n -> isapprox(in_notebook(:(average([tosses_in_a_row($n) for i in 1:100_000]))),
                            2^(n + 1) - 2; rtol = 0.02), 1:6)
end

end

close_lesson()
