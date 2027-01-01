# Course 3, lesson 2, where the estimates come from

estimate_p2(work, months; last = "return (work, months)") = "function my_estimate(thousands)\n\twork = $work\n\tmonths = $months\n\t$last\nend"
const WORK_P2, MONTHS_P2 = "2.4 * thousands^1.05", "2.5 * work^0.38"
kinds_p2(double, manager, coding, average) = "my_kinds = (double = $double, manager = $manager,\n            coding = $coding, average = $average)"

const ANSWERS_P2 = [
    ("function my_estimate", "check_estimate(", estimate_p2(WORK_P2, MONTHS_P2),
     [estimate_p2("2.4 * thousands * 1.05", MONTHS_P2) => "where the formula has a power", estimate_p2("(2.4 * thousands)^1.05", MONTHS_P2) => "only to the size", estimate_p2("3.6 * thousands^1.2", MONTHS_P2) => "those of an application",
      estimate_p2(WORK_P2, "missing") => "Now the months", estimate_p2(WORK_P2, "2.5 * thousands^0.38") => "come from the work", estimate_p2(WORK_P2, "2.5 * work^0.35") => "Did you use 2.5", estimate_p2("missing", "3") => "still missing",
      estimate_p2(WORK_P2, MONTHS_P2; last = "return work") => "two numbers", estimate_p2(WORK_P2, MONTHS_P2; last = "return missing") => "returns missing", estimate_p2("2.4 * size_of_it", MONTHS_P2) => "stopped with an error", estimate_p2("\"much\"", "1") => "should be numbers"]),
    ("my_doubling", "check_doubling(", "my_doubling = (work = 2.3, months = 1.3)",
     ["my_doubling = (work = 2, months = 1.3)" => "if b were 1", "my_doubling = (work = 2.07, months = 1.3)" => "right for an application", "my_doubling = (work = 131, months = 12)" => "what factor", "my_doubling = (work = 1, months = 1)" => "nothing has changed",
      "my_doubling = (work = 2.3, months = 1.24)" => "doubled the work", "my_doubling = (work = 2.3, months = 2.3)" => "c is 0.32", "my_doubling = (work = 4, months = 2)" => "a goes away", "my_doubling = (work = 2.3, months = missing)" => "still missing", "my_doubling = 2" => "Keep the form"]),
    ("my_range", "check_range(", "my_range = (shortest = 6.7, longest = 11.4)",
     ["my_range = (shortest = 4.4, longest = 17.5)" => "halved and doubled the time", "my_range = (shortest = 13.5, longest = 53.9)" => "person-months of work", "my_range = (shortest = 11.4, longest = 6.7)" => "come first", "my_range = (shortest = 6.7, longest = 8.7)" => "Now double",
      "my_range = (shortest = 8.7, longest = 11.4)" => "half of the work", "my_range = (shortest = 1, longest = 2)" => "between 13.5 and 54", "my_range = (shortest = 6.7, longest = missing)" => "still missing", "my_range = 7" => "Keep the form"]),
    ("my_factor", "check_factor(", "my_factor = 1.44",
     ["my_factor = 1" => "as it is", "my_factor = 0.7" => "other way round", "my_factor = 1.3" => "some of the projects", "my_factor = 1.6" => "worst of them", "my_factor = 63" => "what factor", "my_factor = 3" => "15 / 10.3", "my_factor = :more" => "one number"]),
    ("my_kinds", "check_kinds(", kinds_p2(":assumed", ":shown", ":assumed", ":shown"),
     [kinds_p2(":shown", ":shown", ":assumed", ":shown") => "nothing but the formula", kinds_p2(":assumed", ":assumed", ":assumed", ":shown") => "number 32", kinds_p2(":assumed", ":shown", ":shown", ":shown") => "can't tell you", kinds_p2(":assumed", ":shown", ":assumed", ":assumed") => "written a 30",
      kinds_p2(":assumed", "missing", ":assumed", ":shown") => "still missing", kinds_p2("\"assumed\"", ":shown", ":assumed", ":shown") => "with a colon", "my_kinds = :assumed" => "Keep the form"]),
]

shown_p2(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1])))), r"\s+" => " ")
run_p2(code) = in_notebook(Meta.parse(code))

open_lesson("02-estimates.jl"; course = "projects")

@testset "Course 3, lesson 2, where the estimates come from" begin

test_untouched()
test_exercises(ANSWERS_P2)

@testset "the table of the learner's estimates" begin
    cell = find_cell("function my_estimate")
    untouched = cell.code
    @test occursin("10,000 ? ? 26.9 8.7", shown_p2("show_compare("))
    type!(cell, "my_estimate = 3")
    @test isempty(red_cells())
    type!(cell, estimate_p2(WORK_P2, MONTHS_P2))
    @test occursin("5,000 13 6.6 13 6.6 10,000 26.9 8.7 26.9 8.7 50,000 145.9 16.6 145.9 16.6", shown_p2("show_compare("))
    type!(cell, untouched)
end

@testset "the text is right" begin
    model(k, type = :applications) = run_p2("let e = model_estimate($k, :$type); (e.work, e.months) end")
    by_hand(k, a, b, c) = (w = a * k^b; (w, 2.5 * w^c))
    # The formulas and their numbers are those of the model
    for (type, a, b, c) in ((:applications, 2.4, 1.05, 0.38), (:utility, 3.0, 1.12, 0.35), (:systems, 3.6, 1.2, 0.32)), k in (1, 10, 80)
        @test all(model(k, type) .≈ by_hand(k, a, b, c))
    end
    @test occursin("Application 2.4 1.05 0.38 Utility 3.0 1.12 0.35 System software 3.6 1.2 0.32", shown_p2("show_types("))
    work, months = model(10)
    # Lesson 1 adds the planning: 29 person-months and 197 days
    shares = run_p2("(sum(a.effort for a in Checks.Model.ACTIVITIES), sum(a.schedule for a in Checks.Model.ACTIVITIES), Checks.Model.DAYS_PER_MONTH, [a.schedule for a in Checks.Model.ACTIVITIES if a.name === :coding_and_unit_test])")
    @test shares[1] ≈ 1.06 && shares[2] ≈ 1.13 && shares[3] == 20 && shares[4] == [0.31]
    @test round(Int, work * 1.06) == 29 && round(Int, months * 1.13 * 20) == 197 && round(months * 1.13; digits = 1) == 9.9
    late = run_p2("""let p = Checks.Model.Project(:P, Checks.Model.PROJECT_TYPES[1], Checks.Model.PROJECT_SIZES[3], 10_000, 5)
        sum(20 * ((staff, used) = Checks.Model.activity_staffing(a, p); Checks.Model.programmer_months(a, p) / (staff * used) - Checks.Model.development_time(a, p)) for a in Checks.Model.ACTIVITIES) end""")
    @test round(Int, late) == 51 && 50 < 20 * (2.5 * (2work)^0.38 - months) < 54
    # Exercise 2
    small, large = model(10, :systems), model(20, :systems)
    @test round.(Int, (small[1], large[1])) == (57, 131) && round.(large ./ small; digits = 1) == (2.3, 1.3)
    @test round.(Int, (small[1] / small[2], large[1] / large[2])) == (6, 11)
    # Part 3, with the 2.0 that the model had before
    @test round(Int, by_hand(10, 2.0, 1.12, 0.35)[1]) == 26 && round(Int, model(10, :utility)[1]) == 40
    @test round(by_hand(10, 2.0, 1.12, 0.35)[2]; digits = 1) == 7.9 && round(model(10, :utility)[2]; digits = 1) == 9.1
    # "If you want more": with 2.0, a utility was less work up to about 13,500 lines
    @test by_hand(13, 2.0, 1.12, 0.35)[1] < model(13)[1] && by_hand(14, 2.0, 1.12, 0.35)[1] > model(14)[1]
    # Part 4
    @test occursin("4 7 to 108", shown_p2("show_stages(")) && occursin("2 13 to 54", shown_p2("show_stages("))
    @test round.((2.5 * (work / 2)^0.38, 2.5 * (2work)^0.38); digits = 1) == (6.7, 11.4)
    # Part 5
    factors = [w / model(k)[1] for (k, w) in run_p2("history()")]
    @test round.(factors; digits = 2) == [1.46, 1.36, 1.59, 1.27, 1.49]
    @test round(sum(factors) / 5; digits = 2) == 1.44 == round(sum(last, run_p2("history()")) / sum(model(k)[1] for (k, _) in run_p2("history()")); digits = 2)
    # The mistakes
    wrong = run_p2("2.4 * 10_000^1.05")
    @test round(Int, wrong / 1000) == 38 && wrong / 12 > 3000
    @test round(Int, work / months) == 3
end

end

close_lesson()
