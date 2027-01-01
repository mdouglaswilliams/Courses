# Course 2, lesson 10, diagnose a reactor

rule4_10(patterns...; finding = "finding(system=containment, problem=integrity)", last = "rules") = "my_rule_4 = let\n\trules = Ruleset()\n\t@rule (rule_4, rules) begin\n\t\ttask(goal=diagnose)\n" *
    join("\t\t$p\n" for p in patterns) * "\t=>\n\t\t@posit $finding\n\tend\n\t$last\nend;"
const RADIATION_10 = "reading(system=containment, name=radiation, value=high)"
const PRESSURE_10 = "reading(system=containment, name=pressure, trend=increasing)"
cases_10(cases...) = "my_cases = [\n" * join("\treadings($c),\n" for c in cases) * "]"
const FOUR_10 = ("pcs_pressure = -10, hpis = :on, sg_level = 10", "pcs_temperature = 10, feedwater_flow = 20", "sg_level = -10, feedwater_flow = 20", "sg_level = -10, steam_flow = 80")
diagnosis_10(rules, accident) = "my_diagnosis = (rules = $rules, accident = $accident)"
reason_10(broken, reading, waiting) = "my_reason = (broken = $broken, reading = $reading,\n             waiting = $waiting)"

const ANSWERS_10 = [
    ("my_diagnosis", "check_diagnosis(", diagnosis_10("[3, 9]", ":steam_line_break"),
     [diagnosis_10("[1, 3, 9]", ":steam_line_break") => "pumps of the hpis", diagnosis_10("[2, 3, 9]", ":steam_line_break") => "counts as steady", diagnosis_10("[3, 6]", ":loss_of_feedwater") => "feedwater flow low",
      diagnosis_10("[9]", ":steam_line_break") => "changed by −8", diagnosis_10("[3]", ":steam_line_break") => "only finds a problem", diagnosis_10("[3]", ":unknown") => "adds a finding", diagnosis_10("[9, 3]", ":steam_line_break") => "the other one finds",
      diagnosis_10("[3, 9]", ":tube_rupture") => "last of your rules", diagnosis_10("[3, 8, 9]", ":steam_line_break") => "Not all of these", diagnosis_10("[3, 9]", "missing") => "still missing", diagnosis_10("3", ":steam_line_break") => "list of numbers",
      diagnosis_10("[3, 9]", "\"steam line break\"") => "with a colon", "my_diagnosis = 3" => "Keep the form"]),
    ("my_reasons", "check_reasons(", "my_reasons = [:pcs_pressure, :hpis, :sg_level]",
     ["my_reasons = [:sg_level]" => "used a finding", "my_reasons = [:pcs_pressure, :sg_level]" => "two readings", "my_reasons = [:pcs_pressure, :hpis]" => "apart from the finding", "my_reasons = [:pcs_pressure, :hpis, :sg_level, :feedwater_flow]" => "looks bad",
      "my_reasons = [:sg_level, :steam_flow]" => "used steam_flow", "my_reasons = [:integrity, :sg_level]" => "isn't one of the readings", "my_reasons = [\"sg_level\"]" => "with a colon", "my_reasons = :sg_level" => "Write a list"]),
    ("my_cases", "check_cases(", cases_10(FOUR_10...),
     [cases_10(FOUR_10[1]) => "2 of the nine rules have run. Next, try rule_2", cases_10(FOUR_10[[1, 2, 4]]...) => "Only rule_6 is missing", cases_10("sg_level = -10") => "1 of the nine rules has run", cases_10("sg_levle = -10") => "no reading called sg_levle",
      cases_10("hpis = true") => "either :on or :off", cases_10("sg_level = :low") => "are numbers", "my_cases = []" => "list is empty", "my_cases = readings()" => "Write a list", "my_cases = [3]" => "written as readings", "my_cases = fill(readings(), 60)" => "that many"]),
    ("my_reason =", "check_reason(", reason_10(":rule_4", ":containment_pressure", ":rule_7"),
     [reason_10(":rule_7", ":containment_pressure", ":rule_4") => "other way round", reason_10(":rule_4", ":containment_radiation", ":rule_7") => "other pattern", reason_10(":rule_4", ":steam_flow", ":rule_7") => "look at steam_flow", reason_10(":rule_1", ":hpis", ":rule_7") => "Look for the 0",
      reason_10(":rule_4", ":containment_pressure", ":rule_8") => "a 0 in the table as well", reason_10(":rule_4", "missing", ":rule_7") => "still missing", reason_10("4", ":containment_pressure", "7") => "with a colon", "my_reason = :rule_4" => "Keep the form"]),
    ("my_rule_4", "check_repair(", rule4_10(RADIATION_10, PRESSURE_10),
     [rule4_10(RADIATION_10) => "the pressure is steady", rule4_10(PRESSURE_10) => "radiation is nominal", rule4_10(RADIATION_10, replace(PRESSURE_10, "increasing" => "high")) => "still doesn't run", rule4_10(RADIATION_10, replace(PRESSURE_10, "increasing" => "decreasing")) => "still doesn't run",
      rule4_10(RADIATION_10, PRESSURE_10; finding = "finding(system=containment, problem=leak)") => "waiting for", rule4_10(RADIATION_10, PRESSURE_10; finding = "accident(loss_of_coolant)") => "waiting for", rule4_10(RADIATION_10, PRESSURE_10; last = "1") => "should be rules",
      rule4_10(RADIATION_10, "reading(system=containment, name=pressure, change=_c:(_c > limit))") => "stopped with an error", "my_rule_4 = Ruleset()" => "one rule in this cell"]),
]

shown_10(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "\u00a0" => " "), r"\s+" => " ")
run_10(code) = in_notebook(Meta.parse(code))

open_lesson("10-reactor.jl"; course = "rules")

@testset "Course 2, lesson 10, diagnose a reactor" begin

test_untouched()

# The solution to exercise 5 shows the rule without the lines around it, so that exercise is done below
test_exercises(ANSWERS_10[1:4])

@testset "the repair" begin
    start, check, solution, wrong = ANSWERS_10[5]
    cell = find_cell(start)
    untouched = cell.code
    @test first(feedback(check)) == "Your turn"
    for (answer, hint) in wrong
        type!(cell, answer)
        title, text = feedback(check)
        (title == "Not yet" && occursin(hint, text)) || println("expected ", hint, ": ", title, " ", text)
        @test title == "Not yet" && occursin(hint, text)
        @test isempty(red_cells())
    end
    # There is more than one right way
    for answer in (solution, rule4_10(PRESSURE_10, RADIATION_10), rule4_10(RADIATION_10, "reading(system=containment, name=pressure, change=_change > 3)"))
        type!(cell, answer)
        @test first(feedback(check)) == "Correct"
    end
    @test any(c -> startswith(c.code, "solution(") && occursin("$RADIATION_10\n\t$PRESSURE_10\n=>", c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "the table of the learner's cases" begin
    cell = find_cell("my_cases")
    untouched = cell.code
    type!(cell, "my_cases = [3]")
    @test occursin("no cases to run", shown_10("show_coverage("))
    type!(cell, cases_10(FOUR_10...))
    text = shown_10("show_coverage(")
    @test occursin("1 rule_1 , rule_8 tube rupture", text) && occursin("4 rule_3 , rule_9 steam line break", text)
    @test occursin("Not run so far: rule_4 , rule_7", text)
    type!(cell, untouched)
end

@testset "the text is right" begin
    # All cases, and how often each rule runs
    @test run_10("length(all_cases())") == 4374 == 3^3 * 3^4 * 2 && run_10("allunique(all_cases())")
    counts = run_10("[count(r -> Symbol(:rule_, k) in r.rules, before) for k in 1:9]")
    println("rules run: ", counts)
    @test findall(==(0), counts) == [4, 7]
    @test occursin("rule_4 0", shown_10("show_all(")) && occursin("rule_7 0", shown_10("show_all("))
    @test all(>(0), run_10("[count(r -> Symbol(:rule_, k) in r.rules, after) for k in 1:9]"))
    # Exercises 1 and 2
    @test occursin("rule_3 sg level decreasing finding: sg inventory rule_9", run_10("let t = show_steps(program; pcs_pressure = -12, pcs_temperature = 2, sg_level = -8, steam_flow = 80); replace(sprint(show, MIME(\"text/html\"), t), r\"<[^>]*>\" => \" \", r\"\\s+\" => \" \") end") |> t -> replace(t, r"\s+" => " "))
    @test occursin("accident: tube rupture", shown_10("show_steps(program; pcs_pressure = -12, hpis"))
    # A reading that isn't among the reasons doesn't matter: the accident stays the same whatever it is
    @test run_10("all(r -> r.accident === :tube_rupture, [diagnose(program, merge(readings(pcs_pressure = -12, hpis = :on, sg_level = 9), (; feedwater_flow = f, steam_flow = s, pcs_temperature = 0))) for f in (50, 90) for s in (10, 50, 90)])")
    # After the repair
    @test occursin("unknown loss of coolant 36 the same as before 4,338", shown_10("show_effect("))
    fits = "c.pcs_pressure < 0 && c.hpis === :on && c.containment_radiation > 66 && c.containment_pressure > 0"
    @test run_10("count(c -> $fits, all_cases())") == 81
    @test run_10("count(((c, r),) -> $fits && r.accident === :loss_of_coolant, collect(zip(all_cases(), after)))") == 36
    @test run_10("count(((c, r),) -> $fits && r.accident === :unknown, collect(zip(all_cases(), after)))") == 0
    # Two accidents at once: both rules fit, and one of them runs
    text = shown_10("show_steps(repaired;")
    @test occursin("rule_4", text) && occursin("accident: tube rupture", text) && !occursin("coolant", text)
    @test last(split(text, "rule_1 ")) |> t -> occursin("rule_8", t) && !occursin("rule_4", t)
    # The first task under "If you want more": without the task, both are found
    @test run_10("diagnose(with_rule(repaired, :rule_8, let rules = Ruleset(); @rule (rule_8, rules) begin\ntask(goal=diagnose)\nfinding(system=pcs, problem=integrity)\nreading(system=sg, name=level, trend=increasing)\n=>\n@posit accident(tube_rupture)\nend\nrules end), readings(pcs_pressure = -10, hpis = :on, sg_level = 10, containment_radiation = 90, containment_pressure = 10)).rules") |> r -> :rule_7 in r && :rule_8 in r
    # The second task: every rule has patterns that can be read, and only that of rule 4 asks for a field its reading lacks
    @test run_10("""let has = Dict((f.arguments.system, f.arguments.name) => keys(f.arguments) for f in Checks.case_facts(readings()).facts if f.predicate === :reading)
        [r.name for r in diagnosis.rules for p in r.preconditions if p.match_pattern.predicate === :reading && !issubset(keys(p.match_pattern.arguments), has[(p.match_pattern.arguments.system, p.match_pattern.arguments.name)])] end""") == [:rule_4]
    # The mistakes
    @test occursin("no_diagnosis", shown_10("show_steps(program; pcs_pressure = -10")) && occursin("accident: unknown", shown_10("show_steps(program; pcs_pressure = -10"))
    @test occursin("accident: unknown", shown_10("show_steps(mixed_up;"))
    @test run_10("count(r -> :rule_9 in r.rules, run_all(mixed_up, all_cases()[1:3:end]))") > 50
    @test occursin("accident: loss of coolant", shown_10("show_steps(too_eager;"))
    @test run_10("diagnose(repaired, readings(pcs_pressure = -10, hpis = :on, containment_radiation = 90)).accident") === :unknown
    # The table of words
    for (number, word) in ((32, "low"), (33, "nominal"), (66, "nominal"), (67, "high"))
        @test run_10("[f.arguments.value for f in run_rules(Checks.case_facts(readings(steam_flow = $number)), program...).facts if f.predicate === :reading && f.arguments.system === :steam]") == [Symbol(word)]
    end
    for (change, word) in ((-4, "decreasing"), (-3, "steady"), (3, "steady"), (4, "increasing"))
        @test run_10("[f.arguments.trend for f in run_rules(Checks.case_facts(readings(sg_level = $change)), program...).facts if f.predicate === :reading && f.arguments.system === :sg]") == [Symbol(word)]
    end
    # What the text shows is what the lesson runs
    text = replace(join((c.code for c in notebook.cells), "\n"), "\t" => "")
    unseen = String[]
    for name in ("classification", "diagnosis", "new_rule_4", "mixed_rule_9")
        cell = only(c.code for c in notebook.cells if occursin(Regex("(?m)^$name = let"), c.code))
        for part in split(replace(match(r"rules = Ruleset\(\)\n(.*)\trules\nend"s, cell)[1], "\t" => ""), r"(?<=\nend)\n"; keepempty = false)
            count(strip(part), text) >= 2 || push!(unseen, match(r"@rule \((\w+)", part)[1])
        end
    end
    @test sort(unseen) == ["decreasing", "high", "no_diagnosis", "nominal", "steady"]
end

# These are the rules of Retiform's own example, in a shorter form
@testset "the same as the example" begin
    example = read(joinpath(dirname(dirname(run_10("pathof(Retiform)"))), "examples", "ReactorFields.jl"), String)
    @test occursin("so the rule never runs", example)
    @test occursin(r"name=pressure, trend=unknown"s, example) && occursin("fact(system=containment, name=pressure, value=high)", example)
end

end

close_lesson()
