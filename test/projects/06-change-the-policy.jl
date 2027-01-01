# Course 3, lesson 6, project: change the policy

case_p6(a, b) = "my_case = (largest_first = $a, smallest_first = $b)"
findings_p6(a, b, c, d) = "my_findings = (smallest_all = $a, smallest_critical = $b, nobody_critical = $c, nobody_first_100 = $d)"
interval_p6(change, margin, result = "(average(change) - margin, average(change) + margin)") = "function my_interval(old, new)\n\tchange = $change\n\tmargin = $margin\n\treturn $result\nend"
const MARGIN_P6 = "1.96 * deviation(change) / sqrt(length(change))"

const ANSWERS_P6 = [
    ("my_case", "check_case(", case_p6(100, 4),
     [case_p6(120, 4) => "by how many days is it", case_p6(50, 4) => "keeps all ten", case_p6(100, 20) => "other eight", case_p6(100, 104) => "On day 104", case_p6(100, 25) => "only eight people", case_p6(100, 10) => "160 of its 1,000",
      case_p6(100, "missing") => "still missing", case_p6(":a", ":b") => "two numbers", "my_case = 3" => "Keep the form"]),
    ("function my_interval", "check_interval(", interval_p6("new .- old", MARGIN_P6),
     [interval_p6("old .- new", MARGIN_P6) => "Take new .- old", interval_p6("new .- old", MARGIN_P6, "(average(change) + margin, average(change) - margin)") => "low end should come first",
      interval_p6("new .- old", "1.96 * deviation(change)") => "the smaller the margin", interval_p6("new .- old", "1.96 * deviation(change) / length(change)") => "square root", interval_p6("new .- old", "0") => "The mean of the differences",
      interval_p6("average(new) - average(old)", "1.96 * sqrt(deviation(old)^2 / length(old) + deviation(new)^2 / length(new))", "(change - margin, change + margin)") => "which numbers belong together",
      interval_p6("new .- old", MARGIN_P6, "margin") => "two numbers", interval_p6("oops", "0") => "stopped with an error", "my_interval = 3" => "a function"]),
    ("my_findings", "check_findings(", replace(findings_p6(":better", ":same", ":worse", ":cannot_tell"), ", nobody_critical" => ",\n\tnobody_critical"),
     [findings_p6(":worse", ":same", ":worse", ":cannot_tell") => "whole interval is below 0", findings_p6(":better", ":cannot_tell", ":worse", ":cannot_tell") => "narrow", findings_p6(":better", ":same", ":same", ":cannot_tell") => "whole interval is above 0",
      findings_p6(":better", ":same", ":worse", ":worse") => "above or below 0", findings_p6(":better", ":same", ":worse", ":same") => "or don't you know", findings_p6(":better", ":same", ":worse", "missing") => "still missing",
      findings_p6("1", "2", "3", "4") => "with a colon", "my_findings = 3" => "Keep the form"]),
    ("my_report", "check_report(", "my_report = [:A, :C, :E]",
     ["my_report = [:A, :B, :C]" => "isn't true", "my_report = [:A, :C, :D]" => "real company", "my_report = [:A, :C, :F]" => "critical projects if nobody", "my_report = [:A, :C, :G]" => "were worse off", "my_report = [:A, :C, :C]" => "three different",
      "my_report = [:A, :C]" => "three different", "my_report = [:A, :C, missing]" => "still missing", "my_report = [1, 2, 3]" => "with a colon", "my_report = 3" => "list of three"]),
]

shown_p6(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "\u00a0" => " "), r"\s+" => " ")
run_p6(code) = in_notebook(Meta.parse(code))

open_lesson("06-change-the-policy.jl"; course = "projects")

@testset "Course 3, lesson 6, project: change the policy" begin

test_untouched()
test_exercises(ANSWERS_P6)

@testset "check_give(" begin
    cell = find_cell("my_give = let")
    untouched = cell.code
    sign, level = "_wants_2 > _wants", "_importance_2 == _importance && "
    @test feedback("check_give(")[1] == "Your turn"
    for (code, hint) in [replace(untouched, level => "") => "Change only the part about the size", replace(untouched, "_importance_2 > _importance ||" => "_importance_2 < _importance ||") => "critical project wants 5",
                         replace(untouched, sign => "false") => r"Not yet|Your turn", replace(untouched, "\n\trules\nend;" => "\n\t3\nend;") => "last line", "my_give = Ruleset()" => "one rule",
                         replace(untouched, "n = min(_wants - _has, _free)" => "n = oops") => "stopped with an error"]
        type!(cell, code)
        title, said = feedback("check_give(")
        # With no order at all, either of two equal projects may be first
        if hint isa Regex
            @test occursin(hint, title)
        else
            occursin(hint, said) || println("expected ", hint, ": ", said)
            @test title == "Not yet" && occursin(hint, said)
        end
        @test isempty(red_cells())
    end
    type!(cell, replace(untouched, sign => "_wants_2 < _wants"))
    @test feedback("check_give(")[1] == "Correct" && isempty(red_cells())
    @test occursin("4 people free 2 2", shown_p6("show_give("))
    # The learner's rule gives the same numbers as the copy in the lesson
    @test run_p6("run_companies(with_give(my_give); runs = 1:40) == yours[1:40]")
    type!(cell, untouched)
    @test run_p6("run_companies(with_give(my_give); runs = 1:40) == today[1:40]")
end

@testset "the text is right" begin
    # Exercise 1, in the engine: both wait until the people are free
    late = run_p6("""let c = [one_activity(:before, 0, 10, 10), one_activity(:big, 1, 10, 100), one_activity(:small, 2, 2, 20)]
        [Dict(p.name => p.late for p in run_company(c, (managers = 1, developers = 10, testers = 1), policy)) for policy in (largest_first, smallest_first)] end""")
    @test late[1][:small] - late[2][:small] ≈ 100 && late[2][:big] - late[1][:big] ≈ 4
    # Today's policy is the model
    in_notebook(Meta.parse("begin\nCore.eval(@__MODULE__, :(module Lesson5\nimport ..Tools\ninclude(raw\"$(joinpath(@__DIR__, "..", "..", "projects", "05-checks.jl"))\")\nend))\nnothing end"))
    for run in 1:10
        ours, model = run_p6("Dict(p.name => p.late for p in today[$run])"), run_p6("Lesson5.Checks.model_late($run)")
        @test keys(ours) == keys(model) && all(isapprox(ours[name], model[name]; atol = 1e-6) for name in keys(model))
    end
    # Step 3
    runs = shown_p6("show_runs(")
    @test occursin("10 −1,684 −3,935 to 567", runs) && occursin("50 −631 −1,163 to −99", runs) && occursin("200 −1,086 −1,613 to −560 −2,315 to 142", runs)
    @test run_p6("let d = sort(mean_delays(yours) .- mean_delays(today)); round(Int, 100 * sum(d[1:10]) / sum(d)) end") == 70
    # Step 4
    policies = shown_p6("show_policies(")
    for row in ("Smallest first −1,613 to −560 0 to 0 188 3", "Nobody is taken 33 to 572 548 to 2,121 92 98", "first 100 companies −54 to 695")
        occursin(row, policies) || println(policies)
        @test occursin(row, policies)
    end
    half(policy) = run_p6("[round(Int, Checks.middle([p.late for c in $policy for p in c if p.importance == 0])) ]")[1]
    @test (half("today"), half("the_deputys")) == (240, 128)
    @test occursin("The largest 5% 6,860 6,183 10% 61%", shown_p6("show_sizes("))
    later = run_p6("let d = [b - a for (_, a, b) in last(Checks.size_groups(today, yours)[4]) if b > a + 0.5]; Checks.middle(d) end")
    println("half of the largest that are later, are later by less than ", later)
    stated = match(r"half of these by less than (\d+) days", join(c.code for c in notebook.cells))
    @test stated !== nothing && parse(Int, stated[1]) - 1 <= later <= parse(Int, stated[1])
    # The mistakes: today's policy in ten groups of 20 companies
    groups = run_p6("[round(Int, Checks.average(mean_delays(today[s:s+19]))) for s in 1:20:200]")
    @test extrema(groups) == (356, 6674)
    # "If you want more": with enough people, the idea still helps, and taking one person at a time changes nothing
    @test run_p6("let s = (managers = 60, developers = 300, testers = 150); last(Checks.interval(mean_delays(run_companies(largest_first; staff = s)), mean_delays(run_companies(smallest_first; staff = s)))) end") < 0
    in_notebook(Meta.parse(raw"""begin one_by_one = Ruleset()
        @rule (take, one_by_one) begin
            staff(_, 0)
            _to = project(_name, _importance, _wants, _has < _wants)
            _from = project(_name_2, _importance_2 < _importance, _wants_2, _has_2 > 0)
            no(project(_, _importance_3, _wants_3:(_importance_3 < _importance_2 || (_importance_3 == _importance_2 && _wants_3 > _wants_2)), _has_3 > 0))
        =>
            @replace(_to, project(_name, _importance, _wants, $(_has + 1)))
            @replace(_from, project(_name_2, _importance_2, _wants_2, $(_has_2 - 1)))
        end; nothing end"""))
    @test run_p6("maximum(abs.(mean_delays(run_companies((Checks.requests, Checks.make_give(>), one_by_one, Checks.release); runs = 1:40)) .- mean_delays(today)[1:40]))") < 1e-6
end

end

close_lesson()
