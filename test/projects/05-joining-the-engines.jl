# Course 3, lesson 5, joining the two engines

const CHANGES_P5 = "function my_changes(before, after)\n\tnames = union(keys(before), keys(after))\n\treturn [name => get(after, name, 0) for name in names\n\t        if get(after, name, 0) != get(before, name, 0)]\nend"
changes_p5(names, number, condition = "get(after, name, 0) != get(before, name, 0)") = "function my_changes(before, after)\n\treturn [name => $number for name in $names if $condition]\nend"
const ALL_P5 = "union(keys(before), keys(after))"
pause_p5(a, b, c) = "my_pause = (before = $a, inside = $b, after = $c)"

const ANSWERS_P5 = [
    ("my_order", "check_order(", "my_order = [:C, :F, :A, :E, :D, :B]",
     ["my_order = [:F, :C, :A, :E, :D, :B]" => "begins with the bank", "my_order = [:C, :A, :F, :E, :D, :B]" => "only know facts", "my_order = [:C, :F, :E, :A, :D, :B]" => "when the rules are done", "my_order = [:C, :F, :A, :D, :E, :B]" => "to whom",
      "my_order = [:C, :F, :A, :E, :B, :D]" => "until somebody tells", "my_order = [:C, :F, :F, :E, :B, :D]" => "twice", "my_order = [:C, :F, :A, :E, :D, missing]" => "still missing", "my_order = [1, 2, 3, 4, 5, 6]" => "with a colon", "my_order = :C" => "list of six"]),
    ("function my_changes", "check_changes(", CHANGES_P5,
     [changes_p5(ALL_P5, "get(after, name, 0)", "true") => "don't need a message", changes_p5("keys(after)", "get(after, name, 0)") => "still has to hear", changes_p5("keys(before)", "get(after, name, 0)") => "wasn't there before",
      changes_p5(ALL_P5, "after[name]") => "looks for a project", changes_p5(ALL_P5, "get(after, name, 0) - get(before, name, 0)") => "a project has now", "function my_changes(before, after)\n\treturn after\nend" => "don't need a message",
      "function my_changes(before, after)\n\treturn 3\nend" => "list of pairs", "function my_changes(before, after)\n\treturn oops\nend" => "stopped with an error", "my_changes = 3" => "a function"]),
    ("my_pause", "check_pause(", pause_p5(":right", ":mixed_up", ":right"),
     [pause_p5(":right", ":right", ":right") => "if a rule waits", pause_p5(":mixed_up", ":mixed_up", ":right") => "nobody has opened", pause_p5(":right", ":mixed_up", ":mixed_up") => "the office is closed", pause_p5(":right", ":mixed_up", "missing") => "still missing",
      pause_p5("1", "2", "3") => "with a colon", "my_pause = :right" => "Keep the form"]),
]

shown_p5(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "\u00a0" => " "), r"\s+" => " ")
run_p5(code) = in_notebook(Meta.parse(code))

open_lesson("05-joining-the-engines.jl"; course = "projects")

@testset "Course 3, lesson 5, joining the two engines" begin

test_untouched()
test_exercises(ANSWERS_P5)

# Two cells are too long to write out here for each answer, so change their comments
function test_comment(start, check, solution, wrong)
    cell = find_cell(start)
    untouched = cell.code
    @test feedback(check)[1] == "Your turn"
    for (text, hint) in wrong
        type!(cell, startswith(text, "my_") ? text : replace(untouched, "# Your turn" => text))
        title, said = feedback(check)
        @test title == "Not yet"
        occursin(hint, said) || println("expected ", hint, ": ", said)
        @test occursin(hint, said)
        @test isempty(red_cells())
    end
    type!(cell, replace(untouched, "# Your turn" => solution))
    @test feedback(check)[1] == "Correct" && isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(solution, c.code), notebook.cells)
    return cell, untouched
end

@testset "check_ask(" begin
    in_office(lines...) = "@inference office begin\n\t\t$(join(lines, "\n\t\t"))\n\tend"
    posit = "@posit request(\$name, \$importance, \$change)"
    cell, untouched = test_comment("function my_ask(", "check_ask(", in_office(posit, "start_inference()"),
        [in_office(posit) => "no rule has read it", in_office("@posit request(name, importance, change)", "start_inference()") => "stands for itself", posit * "\n\tstart_inference()" => "whose facts you mean",
         in_office(posit, "start_inference()") * "\n\treturn 3" => "doesn't return what has changed", in_office("@posit request(\$name, \$importance, 1)", "start_inference()") => "asks for 2", in_office("oops()") => "stopped with an error", "my_ask = 3" => "a function"])
    type!(cell, untouched)
end

@testset "check_area(" begin
    loop = "for (name, n) in changed\n\t\t\t@send projects[name] staff(n)\n\t\tend"
    cell, untouched = test_comment("@process my_area(", "check_area(", loop,
        ["isempty(changed) || @send projects[first(changed[1])] staff(last(changed[1]))" => "has two pairs", replace(loop, "staff(n)" => "staff(1)") => "With your area", replace(loop, "projects[name]" => "name") => "stopped with an error", "my_area = 3" => "a process"])
    @test occursin("web 0 64.6 281 83.5 bank 5 37.3 253.6 51.2", shown_p5("show_area_test("))
    type!(cell, untouched)
    @test occursin("No project", shown_p5("show_area_test("))
end

@testset "the text is right" begin
    # The two projects of lesson 1
    @test occursin("web 0 64.6 281 83.5 bank 5 37.3 253.6 51.2", shown_p5("show_projects(run_company("))
    alone = run_p5("Checks.late(run_company(two_projects[1:1], (managers = 1, developers = Inf, testers = Inf)))")
    @test round(Int, alone[:web]) == 51
    # Our company is the model, and so is one whose rules send the messages, as long as that takes no time
    in_notebook(Meta.parse("""begin @process calling_area(people) begin
        projects = Dict()
        office = Inference()
        @inference office begin
            activate(make_policy((name, n) -> @send projects[name] staff(n)))
            @posit staff(0, \$people)
        end
        while true
            r = nothing
            @accept caller request(name, importance, change) begin
                projects[name] = caller
                r = (name, importance, change)
            end
            ask(office, r...)
        end
    end; nothing end"""))
    for run in 1:10
        model = run_p5("model_late($run)")
        for area in ("area", "calling_area")
            ours = run_p5("Checks.late(run_company(random_company($run), Checks.COMPANY; area = $area))")
            @test keys(ours) == keys(model) && all(isapprox(ours[name], model[name]; atol = 1e-6) for name in keys(model))
        end
    end
    @test length(collect(eachmatch(r"20 of 20", shown_p5("show_agreement(")))) == 5
    # In company 4, one project wants more people than there are in an area, and far more than in the others
    most(run) = run_p5("maximum(a.people for p in random_company($run) for a in p.plan if a.area == \"developers\")")
    @test most(4) > 200
    # The trap
    right = "Managers project(shop, 1, 1, 1) , staff(1, 0) Developers project(bank, 2, 2, 2) , staff(2, 1)"
    @test occursin(right, shown_p5("show_offices(two_offices)"))
    @test occursin("Managers project(shop, 1, 1, 0) , staff(0, 1) Developers project(bank, 2, 2, 2) , project(shop, 1, 1, 1) , staff(1, 0) , staff(2, 1)", shown_p5("show_offices(two_offices; inside"))
    facts(kw) = run_p5("[sort(string.(Checks.facts_of(office))) for office in two_offices(; $kw)]")
    @test facts("before = 0.5") == facts("after = 0.5") == facts("before = 0")
    # The mistakes
    @test run_p5("""try; run_company(two_projects, (managers = 1, developers = Inf, testers = Inf); area = forgetful_area); catch e
        s = sprint(showerror, e); occursin("at time 32.3", s) && occursin("@else in needs a delay of 0 or more", s) end""") === true
    @test run_p5("""let office = new_office(0)
        @inference office begin
            @posit staff(0, 3)
            @posit request(web, 0, 1)
            start_inference()
        end
        who_has(office) end""") == Dict(:web => 1)
    @test occursin("web 0 32.3 never", shown_p5("show_projects(at_the_same_moment"))
    for start in ("prevfloat", "nextfloat")
        @test run_p5("let t = run_company(two_projects[1:1], (managers = 1, developers = Inf, testers = Inf))[1].ended
            length(run_company([two_projects[1], (; two_projects[2]..., start = $start(t))], (managers = 1, developers = Inf, testers = Inf))) end") == 10
    end
    # The model of lesson 1 gets stuck as well, and says so
    @test run_p5("""let M = Checks.Model, t = run_company(two_projects[1:1], (managers = 1, developers = Inf, testers = Inf))[1].ended
        try
            M.simulate([:project_management => 1, :development => Inf, :testing => Inf]) do develop
                develop(Checks.application(:web, 1)); develop(Checks.application(:bank, 9); at = t)
            end
        catch e
            occursin("developments are stuck", sprint(showerror, e))
        end end""") === true
end

end

close_lesson()
