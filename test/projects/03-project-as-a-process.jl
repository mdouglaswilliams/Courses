# Course 3, lesson 3, a project as a process

learning_p3(body) = "function my_learning(old, new, days)\n\treturn $body\nend"

const ANSWERS_P3 = [
    ("my_planning", "check_planning(", "my_planning = (people = 1, days = 32)",
     ["my_planning = (people = 2, days = 16)" => "busy 71%", "my_planning = (people = 1.4, days = 23)" => "whole people", "my_planning = (people = 1, days = 23)" => "what was planned", "my_planning = (people = 1, days = 46)" => "How long does one person",
      "my_planning = (people = 32, days = 1)" => "look at the rule again", "my_planning = (people = 1, days = missing)" => "still missing", "my_planning = (people = \"one\", days = 32)" => "two numbers", "my_planning = 1" => "Keep the form"]),
    ("my_day", "check_done(", "my_day = 70",
     ["my_day = 60" => "nobody leaves", "my_day = 100" => "three more join", "my_day = 20" => "last part", "my_day = 98" => "start again", "my_day = 75" => "160 are left", "my_day = :late" => "number of a day"]),
    ("my_requests", "check_requests(", "my_requests = [2, 1, 0, -3]",
     ["my_requests = [2, 3, 3, 0]" => "Three is what", "my_requests = [3, 1, 0, -3]" => "has nobody", "my_requests = [2, 1, 3, -3]" => "already there", "my_requests = [2, 1, 0, 3]" => "what is the sign", "my_requests = [2, 1, 0, 2]" => "another area",
      "my_requests = [2, 1, 0, -1]" => "how many developers", "my_requests = [2, 1, 0, 0]" => "any more", "my_requests = [2, 0, 0, -2]" => "three for the detailed", "my_requests = [2, 1, 1, -3]" => "The coding needs three", "my_requests = [2, 1, missing, -3]" => "still missing",
      "my_requests = [2, 1, 0, \"all\"]" => "four numbers", "my_requests = 2" => "a list of four"]),
    ("function my_learning", "check_learning(", learning_p3("days * max(0, new - old)"),
     [learning_p3("days * (new - old)") => "as if the work got less", learning_p3("days * new") => "only four are new", learning_p3("days * abs(new - old)") => "nobody is new", learning_p3("new - old") => "40 person-days", learning_p3("new > old ? 40 : 0") => "From 4 to 8 people, it is right",
      learning_p3("new > old ? days * (new - old) : missing") => "always return a number", learning_p3("days * newcomers") => "stopped with an error", "my_learning = 40" => "a function"]),
]

shown_p3(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1])))), r"\s+" => " ")
run_p3(code) = in_notebook(Meta.parse(code))

open_lesson("03-project-as-a-process.jl"; course = "projects")

@testset "Course 3, lesson 3, a project as a process" begin

test_untouched()
test_exercises(ANSWERS_P3)

# The process is too long to write out here for each answer, so change its comment
@testset "check_activity(" begin
    cell = find_cell("@process my_activity(")
    untouched = cell.code
    @test feedback("check_activity(")[1] == "Not yet" && occursin("nobody works on it", feedback("check_activity(")[2])
    @test occursin("all the time never", shown_p3("show_activity("))
    account, number, day = "left -= people * (current_time() - since)", "people = new", "since = current_time()"
    lines(list...) = replace(untouched, "# Your turn" => join(list, "\n\t\t\t\t"))
    for (text, hint) in [lines(number) => "forgets what was done", lines(number, day) => "forgets what was done", lines(number, account, day) => "with the new people", lines(account, number) => "from the start again",
                         lines(account, day) => "nobody works on it", lines("left -= peple", number) => "stopped with an error", lines("left += 40", number) => "should be done on day 60",
                         lines("left -= people", number, day) => "have worked for", "my_activity = 3" => "a process"]
        type!(cell, text)
        title, said = feedback("check_activity(")
        @test title == "Not yet"
        occursin(hint, said) || println("expected ", hint, ": ", said)
        @test occursin(hint, said)
        @test isempty(red_cells())
    end
    type!(cell, lines(account, number, day))
    @test feedback("check_activity(")[1] == "Correct"
    @test occursin("all the time 60 The changes of exercise 2 70 Nobody from day 20 to day 30 70", shown_p3("show_activity("))
    @test any(c -> startswith(c.code, "solution(") && occursin(join([account, number, day], "\n\t\t\t\t"), c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "the text is right" begin
    @test occursin("Planning managers 32 23 Architecture developers 86 33 Detailed design developers 124 35 Coding developers 194 54 System test testers 135 52", shown_p3("show_plan("))
    @test occursin("Planning managers 1.4 1 Architecture developers 2.6 2 Detailed design developers 3.5 3 Coding developers 3.6 3 System test testers 2.6 2", shown_p3("show_people("))
    @test 32 / 46 ≈ 0.7 atol = 0.01
    @test occursin("Project 51", replace(shown_p3("show_log(run_project(activity_plan(10)),"), "." => " "))
    @test occursin("Project 104", replace(shown_p3("show_log(run_project(activity_plan(10); developers = 2)"), "." => " "))
    # Our project is the same as the model, for many projects and limits
    for type in (:applications, :utility, :systems), k in (1, 3, 10, 35, 120), developers in (1, 3, 20, Inf)
        @test run_p3("our_late($k, :$type, $developers) - model_late($k, :$type; developers = $developers)") ≈ 0 atol = 1e-6
    end
    @test !occursin("?", shown_p3("show_agreement("))
    for row in eachmatch(r"(?:any|\d+) (\d+\.?\d*) (\d+\.?\d*) (?=Appl|Util|Syst|$)", shown_p3("show_agreement("))
        @test row[1] == row[2]
    end
    # Newcomers help until as many days are left as they cost, and their number doesn't matter
    done(day, people, cost) = run_p3("run_learning(Checks.extra_work, 240, [0 => 4, $day => $people], $cost)")
    @test done(20, 4, 20) ≈ 60
    for cost in (10, 20, 30), people in (5, 8, 20)
        @test done(60 - cost, people, cost) ≈ 60 && done(55 - cost, people, cost) < 60 < done(min(59, 65 - cost), people, cost)
    end
    # The mistakes
    @test run_p3("""try; run_activity(deaf_activity, 240, [0 => 4, 20 => 2]); catch e; let s = sprint(showerror, e)
        occursin("at time 60.0", s) && occursin("has terminated, so it can't accept staff", s) end end""") === true
    # If you want more: the changed plan runs
    @test run_p3("length(run_project([(; a..., people = a.people + 1) for a in activity_plan(10)]))") == 5
end

@testset "the slider" begin
    before = find_cell("show_joining(").output.body
    set_control!(:cost, 7)
    @test find_cell("show_joining(").output.body != before && isempty(red_cells())
end

end

close_lesson()
