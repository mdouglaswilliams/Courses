# Lesson 4, inside an engine

run_loop(body) = "function my_run!(engine)\n$body\nend"
work_with(body) = "function my_work(engine, minutes)\n\tme = current_task()\n$body\nend"
give_back(body) = "function my_give_back!(engine, tellers)\n$body\nend"
order(events...) = "my_order = [" * join(repr.(events), ", ") * "]"
"Give the teller to the next customer, with parts that can be wrong."
hand_over(; next = "popfirst!(tellers.waiting)", time = "engine.clock", action = "() -> yieldto(next)", more = "") =
    give_back("\tif isempty(tellers.waiting)\n\t\ttellers.free += 1\n\telse\n\t\tnext = $next\n\t\tschedule!(engine, $time, $action)$more\n\tend")

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_4 = [
    ("my_order", "check_order(",
     order("Ann arrives", "Bob arrives", "Cy arrives", "Bob leaves", "Ann leaves", "Cy leaves"),
     [order("Ann arrives", "Bob arrives", "Bob leaves", "Cy arrives", "Ann leaves", "Cy leaves") => "Cy arrives at 3",
      order("Ann arrives", "Bob arrives", "Cy arrives", "Bob leaves", "Cy leaves", "Ann leaves") => "both leave at 6",
      order("Ann arrives", "Bob arrives", "Cy arrives", "Ann leaves", "Bob leaves", "Cy leaves") => "number 4",
      order("Bob arrives", "Ann arrives", "Cy arrives", "Bob leaves", "Ann leaves", "Cy leaves") => "already right",
      "my_order = [\"Ann arrives\", \"Bob arrives\", 3, missing, missing, missing]" => "a name in quotes",
      "my_order = [\"Ann arrives\"]" => "six events"]),
    ("function my_run!(", "check_run(",
     run_loop("\twhile !isempty(engine.events)\n\t\tevent = popfirst!(engine.events)\n\t\tengine.clock = event.time\n\t\tevent.action()\n\tend"),
     [run_loop("\twhile !isempty(engine.events)\n\t\tevent = first(engine.events)\n\t\tengine.clock = event.time\n\t\tevent.action()\n\tend") => "never ends",
      run_loop("\twhile engine.clock >= 0\n\tend") => "never ends",
      run_loop("\twhile !isempty(engine.events)\n\t\tevent = popfirst!(engine.events)\n\t\tevent.action()\n\tend") => "the clock says 0",
      run_loop("\twhile !isempty(engine.events)\n\t\tevent = popfirst!(engine.events)\n\t\tevent.action()\n\t\tengine.clock = event.time\n\tend") => "the clock says 0",
      run_loop("\twhile !isempty(engine.events)\n\t\tevent = popfirst!(engine.events)\n\t\tengine.clock += event.time\n\t\tevent.action()\n\tend") => "the clock says 3",
      run_loop("\twhile !isempty(engine.events)\n\t\tevent = popfirst!(engine.events)\n\t\tengine.clock = event.time\n\tend") => "nothing happens",
      run_loop("\twhile !isempty(engine.events)\n\t\tevent = pop!(engine.events)\n\t\tengine.clock = event.time\n\t\tevent.action()\n\tend") => "in the order 9",
      run_loop("\tfor event in engine.events\n\t\tengine.clock = event.time\n\t\tevent.action()\n\tend") => "left out",
      run_loop("\tevent = popfirst!(engine.events)\n\tengine.clock = event.time\n\tevent.action()") => "Only one event",
      run_loop("\twhile true\n\t\tevent = popfirst!(engine.events)\n\t\tengine.clock = event.time\n\t\tevent.action()\n\tend") => "stopped with an error"]),
    ("my_letters", "check_letters(", "my_letters = \"EAFCBGD\"",
     ["my_letters = \"AEFCBGD\"" => "main code runs first", "my_letters = \"EAB????\"" => "after its first",
      "my_letters = \"EAFCAGD\"" => "started before", "my_letters = \"EAFCBDG\"" => "which task she switches to",
      "my_letters = \"EAFCBGC\"" => "Where did he stop", "my_letters = \"EAFCBGDD\"" => "only seven",
      "my_letters = 3" => "text in quotes"]),
    ("function my_work(", "check_work(",
     work_with("\tschedule!(engine, engine.clock + minutes, () -> yieldto(me))\n\tyieldto(engine.main)"),
     [work_with("\tyieldto(engine.main)") => "no event on the list",
      work_with("\tyieldto(engine.main)\n\tschedule!(engine, engine.clock + minutes, () -> yieldto(me))") => "before",
      work_with("\tschedule!(engine, engine.clock + minutes, () -> yieldto(me))") => "doesn't stop",
      work_with("\tschedule!(engine, minutes, () -> yieldto(me))\n\tyieldto(engine.main)") => "count from now",
      work_with("\tschedule!(engine, engine.clock + 1, () -> yieldto(me))\n\tyieldto(engine.main)") => "should be at 10.25",
      work_with("\tschedule!(engine, engine.clock + minutes, yieldto(me))\n\tyieldto(engine.main)") => "called later",
      work_with("\tschedule!(engine, engine.clock + minutes, () -> yieldto(current_task()))\n\tyieldto(engine.main)") => "doesn't go on",
      work_with("\tschedule!(engine, engine.clock + minutes, () -> yieldto(you))\n\tyieldto(engine.main)") => "when the event happened",
      work_with("\tschedule!(engine, clock + minutes, () -> yieldto(me))") => "stopped with an error"]),
    ("function my_give_back!(", "check_give_back(", hand_over(),
     [give_back("\tnext = popfirst!(tellers.waiting)\n\tschedule!(engine, engine.clock, () -> yieldto(next))") => "when nobody was waiting",
      give_back("") => "one more teller should be free",
      give_back("\tif isempty(tellers.waiting)\n\t\ttellers.free += 1\n\telse\n\t\tyieldto(popfirst!(tellers.waiting))\n\tend") => "directly",
      give_back("\tif isempty(tellers.waiting)\n\t\ttellers.free += 1\n\telse\n\t\tpopfirst!(tellers.waiting)\n\tend") => "no event that wakes them",
      hand_over(more = "\n\t\ttellers.free += 1") => "take the same teller",
      hand_over(next = "first(tellers.waiting)") => "out of the queue",
      hand_over(next = "pop!(tellers.waiting)") => "wrong customer",
      hand_over(time = "0") => "woken at 0", hand_over(action = "() -> next") => "doesn't switch",
      hand_over(action = "yieldto(next)") => "called later"]),
]

"What a cell printed."
printed(start) = join(log["msg"][1] for log in find_cell(start).logs)

open_lesson("04-inside-an-engine.jl")

@testset "Lesson 4, inside an engine" begin

test_untouched()
test_exercises(LESSON_4; not_yet = ["check_give_back("])

@testset "the slider" begin
    for step in 0:19
        set_control!(:step, step + 1)
        @test in_notebook(:step) == step
        @test isempty(red_cells())
    end
    @test occursin("none, so the run ends", string(find_cell("show_step(bank_steps").output.body))
end

@testset "the bank" begin
    starts = [0, 1, 5, 6, 10, 13, 14]
    @test in_notebook(:(run_bank(arrivals, services))) == starts
    # The same as EventLoom, for other numbers of tellers and for many random banks too
    @test in_notebook(:(all(1:200) do i
        a, s = cumsum(rand(0:4, 30)), rand(1:9, 30)
        all(n -> run_bank(a, s; tellers = n) == eventloom_bank(a, s; tellers = n), 1:4)
    end))
    # The bank that the slider shows
    steps = in_notebook(:([(s.clock, s.happened, s.free, s.queue, length(s.events)) for s in bank_steps]))
    @test length(steps) == 20
    count_of(what) = count(s -> !isnothing(s[2]) && s[2][2] == what, steps)
    @test count_of.(["arrives", "is done", "goes to a teller"]) == [7, 7, 5]
    went = Dict(s[2][1] => s[1] for s in steps if !isnothing(s[2]) && s[2][2] == "goes to a teller")
    @test went == Dict(i => starts[i] for i in 3:7)
    @test steps[end][3:5] == (2, [], 0)
end

@testset "what the lesson says and prints" begin
    museum = "0.0: Ann arrives\n1.0: Bob arrives\n3.0: Cy arrives\n3.0: Bob leaves\n6.0: Ann leaves\n6.0: Cy leaves\n"
    @test printed("let\n\tengine = Engine()\n\tfunction arrive(") == museum
    @test printed("let\n\tengine = Engine()\n\tfunction visit(") == museum
    # EventLoom does the same with the code of part 1
    @test in_notebook(quote
        seen = String[]
        EventLoom.@process test_visitor(name, minutes) begin
            push!(seen, "$(EventLoom.current_time()): $name arrives\n")
            EventLoom.work(minutes)
            push!(seen, "$(EventLoom.current_time()): $name leaves\n")
        end
        EventLoom.@simulation begin
            EventLoom.@schedule at 0 test_visitor("Ann", 6)
            EventLoom.@schedule at 1 test_visitor("Bob", 2)
            EventLoom.@schedule at 3 test_visitor("Cy", 3)
            EventLoom.start_simulation()
        end
        join(seen)
    end) == museum
    @test in_notebook(:(string([2.0, 5.0, 9.0]))) == "[2.0, 5.0, 9.0]"
    @test occursin("2.0", string(find_cell("let\n\tengine = Engine()\n\tschedule!(engine, 5, () -> println(").output.body))
    @test printed("let\n\tengine = Engine()\n\tschedule!(engine, 5, () -> begin") == "The clock says 5.0\nThe clock says 2.0\n"
    @test occursin("main is back, and switches to Ann again\n    Ann looks at a statue\nmain is back", printed("let\n\tmain = current_task()"))
    # The code of exercise 3, as the lesson shows it
    text = only(c.code for c in notebook.cells if occursin("### Exercise 3", c.code))
    code = match(r"```julia\n(.*?)```"s, text)[1]
    letters = in_notebook(:(let seen = IOBuffer()
        include_string(Module(), replace($code, "print(" => "print(out, ") |> c -> "f(out) = begin\n$c\nend") |>
            f -> Base.invokelatest(f, seen)
        String(take!(seen))
    end))
    @test letters == "EAFCBGD"
    # A heap of a million events is 20 levels deep
    @test ceil(Int, log2(1_000_000)) == 20
    # Scheduling into the past, and a process that fails, end a run in EventLoom
    @test in_notebook(quote
        EventLoom.@process test_late() begin
            EventLoom.work(5)
            EventLoom.@schedule at 2 test_visitor("Dee", 1)
        end
        try
            EventLoom.@simulation begin
                EventLoom.@schedule at 0 test_late()
                EventLoom.start_simulation()
            end
            ""
        catch error
            sprint(showerror, error)
        end
    end) |> message -> occursin("test_late", message) && occursin("at time 5.0", message)
end

end

close_lesson()
