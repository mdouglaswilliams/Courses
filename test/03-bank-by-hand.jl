# Lesson 3, a bank by hand, then in code

measures(w, q, u) = "begin\n\tmy_mean_wait = $w\n\tmy_average_queue = $q\n\tmy_utilization = $u\nend;"
ten(w, q) = "begin\n\tten_mean_wait = $w\n\tten_longest_queue = $q\nend;"
process(body) = "@process my_customer(minutes, tellers) begin\n$body\nend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const EXERCISES = [
    ("my_starts", "check_starts(", "my_starts = [0, 1, 5, 6, 10, 13, 14]",
     ["my_starts = [0, 1, 5, 6, 14, missing, missing]" => "customer 5",
      "my_starts = [0, 1, 5, 6, 10, 14, 14]" => "customer 6",
      "my_starts = [0, 1, 5, 6, 10, 13, 15]" => "customer 7",
      "my_starts = [0, 1, 3, 4, 10, 13, 14]" => "already right",
      "my_starts = [0, 1, 5]" => "seven numbers",
      "my_starts = [0, 1, 5, 6, \"10\", 13, 14]" => "needs a number"]),
    ("begin\n\tmy_mean_wait", "check_measures(", measures("19 / 7", "19 / 16", "29 / 32"),
     [measures("19 / 5", 1, 1) => "all seven",
      measures("19 / 16", 1, 1) => "each customer",
      measures("19 / 7", "19 / 7", 1) => "over time",
      measures("19 / 7", "19 / 16", "29 / 16") => "two tellers",
      measures("19 / 7", "19 / 16", "90.6") => "percentage",
      measures("19 / 7", "\"x\"", 1) => "needs a number"]),
    ("begin\n\tten_mean_wait", "check_ten(", ten(4.8, 5),
     [ten(48, 5) => "all of the waiting", ten(4.8, 4) => "minute 9.5",
      ten(3, 5) => "Carry on"]),
    ("@process my_customer(", "check_process(",
     process("\t@with_resource tellers begin\n\t\twork(minutes)\n\tend"),
     [process("\twork(minutes)") => "Nobody takes a teller",
      process("\t@with_resource tellers begin\n\tend\n\twork(minutes)") => "at once",
      process("\t@with_resource tellers begin\n\t\twork(1)\n\tend") => "by hand it was 4.8",
      process("\trequest(tellers)\n\twork(minutes)") => "never give",
      process("\t@with_resource tellers begin\n\t\thold(minutes)\n\t\twork(minutes)\n\tend") => "by hand it was 4.8",
      process("\twrok(minutes)") => "wrok"]),
    ("enough_tellers", "check_tellers(", "enough_tellers = 3",
     ["enough_tellers = 2" => "4.8", "enough_tellers = 4" => "fewer",
      "enough_tellers = 0" => "nobody", "enough_tellers = 2.5" => "whole number"]),
]

open_lesson("03-bank-by-hand.jl")

@testset "Lesson 3, a bank by hand" begin

test_untouched()
test_exercises(EXERCISES; not_yet = ["check_process("])

@testset "the slider" begin
    for n in 1:5
        set_control!(:n_tellers, n)
        @test in_notebook(:n_tellers) == n
        @test isempty(red_cells())
        @test !occursin("NaN", string(find_cell("show_bank(run_bank").output.body))
    end
end

# If one of these fails after an update, the text needs new numbers
@testset "the numbers in the text are the model's" begin
    waits(a, s, ns) = [round(in_notebook(:(run_bank($a, $s; tellers = $n).mean_wait)); digits = 2)
                       for n in ns]
    @test waits(:arrivals, :services, 1:4) == [11, 2.71, 0.29, 0]
    @test waits(:ten_arrivals, :ten_services, 1:4) == [17.6, 4.8, 0.8, 0]
    busy(a, s, n) = round(Int, 100 * in_notebook(:(run_bank($a, $s; tellers = $n).utilization)))
    @test busy(:arrivals, :services, 1) == 100
    @test busy(:arrivals, :services, 4) == 60
    @test [busy(:ten_arrivals, :ten_services, n) for n in 2:3] == [98, 79]
    @test in_notebook(:(seven.starts)) == [0, 1, 5, 6, 10, 13, 14]
    @test in_notebook(:(run_bank(ten_arrivals, ten_services).longest_queue)) == 5
end

end

close_lesson()
