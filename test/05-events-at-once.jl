# Lesson 5, events, and the bug when two happen at once

const NEXT_ARRIVAL = "\tif i < length(bank.arrivals)\n\t\t@schedule at bank.arrivals[i + 1] my_arrive(bank, i + 1)\n\tend\n"
arrive_with(body; next = NEXT_ARRIVAL) = "@event my_arrive(bank, i) begin\n$next$body\nend"
choose(yes, no) = "\tif bank.free > 0\n\t\t$yes\n\telse\n\t\t$no\n\tend"
const GO = "@schedule in bank.walk start(bank, i)"
leave_with(body) = "@event my_leave(bank, i) begin\n$body\nend"
serve_next(; take = "popfirst!(bank.queue)", go = "@schedule in bank.walk start(bank, next)") =
    "\tif !isempty(bank.queue)\n\t\tnext = $take\n\t\t$go\n\tend"
careful(; free = "bank.free += 1", take = "popfirst!(bank.queue)", go = "@schedule in bank.walk careful_start(bank, next)") =
    "@event my_careful_leave(bank, i) begin\n\tif isempty(bank.queue)\n\t\t$free\n\telse\n\t\tnext = $take\n\t\t$go\n\tend\nend"
customer(before, inside = "") =
    "@process my_customer(i, form, minutes, tellers, starts) begin\n$before\t@with_resource tellers begin\n$inside\t\tstarts[i] = current_time()\n\t\twork(minutes)\n\tend\nend"
minute_six(events...) = "my_minute_six = [" * join(repr.(events), ", ") * "]"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_5 = [
    ("@event my_arrive(", "check_arrive(", arrive_with(choose(GO, "push!(bank.queue, i)")),
     [arrive_with("\tpush!(bank.queue, i)") => "both tellers are free",
      arrive_with("\t$GO") => "both are busy",
      arrive_with(choose("bank.free -= 1\n\t\t$GO", "push!(bank.queue, i)")) => "C2 finds no teller",
      arrive_with(choose(GO, "pushfirst!(bank.queue, i)")) => "in front of C3",
      arrive_with(choose(GO, "nothing")) => "are lost",
      arrive_with(choose("@schedule now start(bank, i)", "push!(bank.queue, i)")) => "bank.walk",
      arrive_with(choose(GO, "push!(bank.queue, i)"); next = "") => "Only the first customer",
      arrive_with(choose("start(bank, i)", "push!(bank.queue, i)")) * " " => "",
      arrive_with(choose(GO, "push!(queue, i)")) => "stopped with an error",
      arrive_with("\t@schedule now my_arrive(bank, i)") => "for ever"]),
    ("@event my_leave(", "check_leave(", leave_with("\tbank.free += 1\n" * serve_next()),
     [leave_with("\tbank.free += 1") => "C3 and C4 still wait",
      leave_with("\tbank.free += 1\n" * serve_next(take = "pop!(bank.queue)")) => "waited longer",
      leave_with("\tbank.free += 1\n" * serve_next(go = "start(bank, next)")) => "never starts",
      leave_with("\tbank.free += 1\n" * serve_next(go = "@schedule now start(bank, next)")) => "bank.walk",
      leave_with(serve_next()) => "one more teller should be free",
      leave_with("\tif isempty(bank.queue)\n\t\tbank.free += 1\n\telse\n\t\tnext = popfirst!(bank.queue)\n\t\t@schedule in bank.walk start(bank, next)\n\tend") => "every time",
      leave_with("\tbank.free += 1\n\tnext = popfirst!(bank.queue)\n\t@schedule in bank.walk start(bank, next)") => "stopped with an error"]),
    ("my_minute_six", "check_minute_six(", minute_six("C1 leaves", "C5 arrives", "C4 starts", "C5 starts"),
     [minute_six("C1 leaves", "C4 starts", "C5 arrives", "C5 starts") => "Which one is in front",
      minute_six("C1 leaves", "C5 arrives", "C5 starts", "C4 starts") => "Which was first",
      minute_six("C1 leaves", "C5 starts", "C5 arrives", "C4 starts") => "before arriving",
      minute_six("C5 arrives", "C1 leaves", "C4 starts", "C5 starts") => "already right",
      minute_six("C1 leaves", "C5 arrives", "C5 arrives", "C4 starts") => "happens once",
      minute_six("C1 leaves", "lunch", "C4 starts", "C5 starts") => "one of the three",
      "my_minute_six = []" => "four events"]),
    ("@event my_careful_leave(", "check_careful_leave(", careful(),
     [careful(free = "nothing") => "one more teller should be free",
      careful(go = "bank.free += 1\n\t\t@schedule in bank.walk careful_start(bank, next)") => "promised to C3",
      careful(go = "bank.free -= 1\n\t\t@schedule in bank.walk careful_start(bank, next)") => "It should be 0",
      careful(take = "pop!(bank.queue)") => "only C3", careful(take = "first(bank.queue)") => "still wait",
      careful(go = "careful_start(bank, next)") => "never starts",
      careful(go = "@schedule now careful_start(bank, next)") => "bank.walk"]),
    ("@process my_customer(", "check_form(", customer("\twork(form)\n"),
     [customer("", "\t\twork(form)\n") => "The teller waits", customer("\twork(1)\n") => "should start at 2 and 7",
      customer("\twork(paper)\n") => "stopped with an error",
      replace(customer(""), "work(minutes)" => "work(form)\n\t\twork(minutes)") => "too late"]),
]

# Without @schedule nothing happens, for which the box says "Your turn", and why
const UNSCHEDULED = arrive_with(choose("start(bank, i)", "push!(bank.queue, i)"))
filter!(((answer, _),) -> answer != UNSCHEDULED * " ", LESSON_5[1][4])

"Everything that a cell shows, as text."
shown(start) = string(find_cell(start).output.body)
printed(start) = join(log["msg"][1] for log in find_cell(start).logs)

open_lesson("05-events-at-once.jl")

@testset "Lesson 5, events at once" begin

test_untouched()
test_exercises(LESSON_5; not_yet = ["check_careful_leave(", "check_form("])

@testset "an event without @schedule" begin
    cell = find_cell("@event my_arrive(")
    untouched = cell.code
    type!(cell, UNSCHEDULED)
    title, text = feedback("check_arrive(")
    @test title == "Your turn"
    @test occursin("needs @schedule in front", replace(text, "`" => ""))
    type!(cell, untouched)
end

@testset "the slider" begin
    # With a quarter of a minute, the old rule is right by luck
    for (i, (walk, most)) in enumerate((0.0 => 3, 0.25 => 2, 0.5 => 3, 1.0 => 4))
        set_control!(:walk, i)
        @test in_notebook(:walk) == walk
        @test isempty(red_cells())
        @test in_notebook(:(most_at_once(run_bank(arrive, arrivals, services; walk)))) == most
        @test in_notebook(:(most_at_once(run_bank(careful_arrive, arrivals, services; walk)))) == 2
    end
end

@testset "the banks" begin
    right = [0, 1, 5, 6, 10, 13, 14]
    @test in_notebook(:(run_bank(arrive, arrivals[1:4], services[1:4]).starts)) == right[1:4]
    @test in_notebook(:(seven.starts)) == [0, 1, 5, 6, 6, 9, 10]
    @test in_notebook(:(seven.free)) == 2
    @test in_notebook(:(sum(seven.starts .- arrivals) / 7)) == 1
    @test in_notebook(:(run_bank(careful_arrive, arrivals, services).starts)) == right
    @test in_notebook(:(process_bank(arrivals, services))) == right
    # The careful bank is the same as the one with processes, with and without a walk
    @test in_notebook(:(all(1:300) do i
        a, s, walk = cumsum(rand(0:4, 30)), rand(1:9, 30), rand((0, 0.5, 1))
        run_bank(careful_arrive, a, s; walk).starts ≈ process_bank(a, s; walk)
    end))
    # The events that are watched do the same as those that aren't
    log = in_notebook(:(watch_bank(arrivals, services)))
    @test [t for i in 1:7 for (t, what, _, _) in log if what == "C$i starts"] == [0, 1, 5, 6, 6, 9, 10]
    @test [(what, free) for (t, what, free, _) in log if t == 6] ==
          [("C1 leaves", 1), ("C5 arrives", 1), ("C4 starts", 0), ("C5 starts", -1)]
    @test all(free >= 0 for (t, _, free, _) in log if t < 6)
end

@testset "what the text says" begin
    @test printed("@simulation begin") == "5.0: bus 1 stops here\n15.0: bus 2 stops here\n25.0: bus 3 stops here\n35.0: bus 4 stops here\n"
    # An event that is only called does nothing
    @test isempty(find_cell("bus(1)").logs)
    in_notebook(quote
        @event now_arrive(bank, i) begin
            i < length(bank.arrivals) && @schedule at bank.arrivals[i + 1] now_arrive(bank, i + 1)
            bank.free > 0 ? (@schedule now now_start(bank, i)) : push!(bank.queue, i)
        end
        @event now_start(bank, i) begin
            @assert bank.free >= 1
            bank.free -= 1
            bank.starts[i] = current_time()
            @schedule in bank.services[i] now_leave(bank, i)
        end
        @event now_leave(bank, i) begin
            bank.free += 1
            isempty(bank.queue) || @schedule now now_start(bank, popfirst!(bank.queue))
        end
        @event lone_arrive(bank, i) begin
            bank.free > 0 ? (@schedule in bank.walk start(bank, i)) : push!(bank.queue, i)
        end
        @event strict_start(bank, i) begin
            bank.free -= 1
            @assert bank.free >= 0
            bank.starts[i] = current_time()
            @schedule in bank.services[i] strict_leave(bank, i)
        end
        @event strict_arrive(bank, i) begin
            i < length(bank.arrivals) && @schedule at bank.arrivals[i + 1] strict_arrive(bank, i + 1)
            bank.free > 0 ? (@schedule in bank.walk strict_start(bank, i)) : push!(bank.queue, i)
        end
        @event strict_leave(bank, i) begin
            bank.free += 1
            isempty(bank.queue) || @schedule in bank.walk strict_start(bank, popfirst!(bank.queue))
        end
        nothing
    end)
    right = [0, 1, 5, 6, 10, 13, 14]
    # `now` hides the bug, and so do arrivals that are all on the list before the run
    @test in_notebook(:(run_bank(now_arrive, arrivals, services).starts)) == right
    @test in_notebook(:(let bank = Bank(; arrivals, services)
        @simulation begin
            for i in 1:7
                @schedule at arrivals[i] lone_arrive(bank, i)
            end
            start_simulation()
        end
        bank.starts
    end)) == right
    # With @assert, the run stops at minute 6
    @test in_notebook(:(let bank = Bank(; arrivals, services)
        @simulation begin
            @schedule at 0 strict_arrive(bank, 1)
            time = try
                start_simulation()
                -1.0
            catch
                current_time()
            end
            time
        end
    end)) == 6
    @test in_notebook(:(run_bank(arrive, arrivals, services; walk = 0.25).starts ==
                        process_bank(arrivals, services; walk = 0.25)))
    # The table of random banks: old rule and careful, in percent
    table = [parse(Int, m[1]) for m in eachmatch(r"(\d+)(?:%|&#37;)", shown("failure_table()"))]
    println("random banks that go wrong, in percent: ", table)
    @test table[1] > 60
    @test table[2] == table[3] == table[4] == table[6] == 0
    @test table[5] > 50
end

end

close_lesson()
