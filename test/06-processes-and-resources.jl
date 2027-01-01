# Lesson 6, processes and resources

patient(with; work = "work(minutes)") =
    "@process my_patient(i, urgency, minutes, doctors, starts) begin\n\t@with_resource doctors$with begin\n\t\tstarts[i] = current_time()\n\t\t$work\n\tend\nend"
job(with) = "@process my_job(i, needed, minutes, nurses, starts) begin\n\t@with_resource nurses$with begin\n\t\tstarts[i] = current_time()\n\t\twork(minutes)\n\tend\nend"
emergency(lines...) = "@process my_emergency(patient, minutes) begin\n" * join("\t" .* lines, "\n") * "\nend"
# A consultation that takes one thing, and then the other
consultation(first, second; between = "", inside = "\t\t\twork(5)               # talk\n\t\t\twork(10)              # examine\n") =
    "@process my_consultation(room, doctor) begin\n\t@with_resource $first begin\n$between\t\t@with_resource $second begin\n$inside\t\tend\n\tend\nend"

# For each exercise: the start of its cell, the check, the solution, and wrong answers with a
# part of the hint that each one should get
const LESSON_6 = [
    ("@process my_patient(", "check_patient(", patient(" priority=urgency"),
     [patient(" priority=-urgency") => "least urgent", patient(" priority=1") => "still seen in that order",
      patient(" priority=min(urgency, 1)") => "treated alike",
      patient(" priority=urgent") => "stopped with an error",
      patient(" priority=urgency"; work = "end\n\tbegin\n\t\twork(minutes)") => "at the same time",
      patient(" priority=urgency patience=1") => "Not all of them"]),
    ("@process my_job(", "check_job(", job(" needed"),
     [job(" 2") => "but not for all", job(" 1") => "only one nurse left", job(" 3 * needed") => "stopped with an error",
      job(" 3") => "20 minutes of nursing",
      "@process my_job(i, needed, minutes, nurses, starts) begin\n\tstarts[i] = current_time()\n\twork(minutes)\nend" => "No nurse is busy"]),
    ("@process my_emergency(", "check_emergency(",
     emergency("notice = interrupt(patient)", "work(minutes)", "resume(patient, notice)"),
     [emergency("notice = interrupt(patient)", "work(minutes)") => "never goes on",
      emergency("notice = interrupt(patient)", "resume(patient, notice)", "work(minutes)") => "two people at once",
      emergency("work(minutes)", "notice = interrupt(patient)", "resume(patient, notice)") => "two people at once",
      emergency("interrupt(patient)", "work(minutes)", "resume(patient, notice)") => "stopped with an error",
      emergency("notice = interrupt(patient)", "work(minutes)", "notice.time = 1", "resume(patient, notice)") => "done at 8",
      emergency("notice = interrupt(patient)", "hold(1)", "resume(patient, notice)") => "isn't treated"]),
    ("bad_minute", "check_bad_minute(", "bad_minute = 3",
     ["bad_minute = 10" => "has the room and the doctor", "bad_minute = 30" => "Come earlier",
      "bad_minute = -1" => "from 0 on", "bad_minute = \"3\"" => "to be a number"]),
    ("@process my_consultation(", "check_consultation(", consultation("room", "doctor"),
     [consultation("doctor", "room") => "still gets stuck",   # both inside, but still the doctor first
      consultation("room", "doctor"; between = "\t\twork(5)\n", inside = "\t\t\twork(10)\n") => "for 10",
      consultation("room", "doctor"; inside = "\t\t\twork(5)\n\t\t\twork(10)\n\t\t\twork(5)\n") => "15 are enough",
      "@process my_consultation(room, doctor) begin\n\t@with_resource doctor begin\n\t\twork(15)\n\tend\nend" => "needs the room",
      "@process my_consultation(room, doctor) begin\n\t@with_resource doctors begin\n\tend\nend" => "stopped with an error"]),
]

printed(start) = join(log["msg"][1] for log in find_cell(start).logs)

open_lesson("06-processes-and-resources.jl")

@testset "Lesson 6, processes and resources" begin

test_untouched()
test_exercises(LESSON_6; not_yet = ["check_patient(", "check_job(", "check_emergency(", "check_consultation("])

@testset "every bad minute is accepted" begin
    cell = find_cell("bad_minute")
    for minute in (0, 1, 2.5, 5)
        type!(cell, "bad_minute = $minute")
        @test first(feedback("check_bad_minute(")) == "Correct"
    end
    type!(cell, "bad_minute = missing")
end

@testset "the slider" begin
    waits = [(18.0, 5.5, 9.75, 16.0, 12.5, 12.5), (5.0, 2.5, 1.75, 3.25, 2.83, 3.0), (1.5, 1.5, 0.0, 0.0, 0.5, 0.5)]
    for doctors in 1:3
        set_control!(:n_doctors, doctors)
        @test isempty(red_cells())
        shown = string(find_cell("show_clinic(arrivals").output.body)
        cells = [parse(Float64, m[1]) for m in eachmatch(r">(\d+\.\d+)<", shown)]
        @test Tuple(cells[1:6]) == waits[doctors]
    end
    @test occursin("Patient 4 arrives at 5", string(find_cell("show_clinic(arrivals").output.body))
end

@testset "what the text says" begin
    @test in_notebook(:(clinic_starts(arrivals, minutes, urgent))) == [0, 21, 27, 10, 31, 18]
    @test in_notebook(:(clinic_starts(arrivals, minutes, zero(urgent)))) == [0, 10, 16, 20, 28, 33]
    # If the short ones go first, the mean wait goes down
    @test in_notebook(:(sum(clinic_starts(arrivals, minutes, -minutes) .- arrivals) / 6)) < 12.5
    @test occursin("4.0", string(find_cell("let\n\tnurses = Resource(3").output.body))
    @test in_notebook(:(let nurses = Resource(3, "nurses"), starts = zeros(3)
        @simulation begin
            for (i, needed) in enumerate((2, 2, 1))
                @schedule at i - 1 job(i, needed, 4, nurses, starts)
            end
            start_simulation()
        end
        starts
    end)) == [0, 4, 4]
    @test printed("@simulation begin\n\tpatient") == "0.0: the check-up starts\n13.0: the check-up is done\n"
    @test printed("@simulation begin\n\tnurses") == "0.0: Job A has one nurse\n0.0: Job B has one nurse\nNot finished: 2\n"
    morning(version, minute) = in_notebook(:(let r = run_morning($version, $minute); (r.ended, length(r.unfinished)) end))
    @test morning(:consultation, 10) == (40, 0)
    @test morning(:consultation, 3) == (8, 2)
    @test [morning(:consultation, m)[2] for m in 0:30] == [fill(2, 6); fill(0, 25)]
    @test all(morning(:safe_consultation, m)[2] == 0 for m in 0:30)
    @test morning(:safe_consultation, 10) == (40, 0)
    @test in_notebook(:(string(run_morning(consultation, 3).unfinished[1]))) |> endswith("[delayed]")
    # Interrupting a check-up that is over is an error, and its state says so before
    @test in_notebook(:(try
        @simulation begin
            patient = check_up()
            @schedule at 0 patient
            @schedule at 12 emergency(patient, 3)
            start_simulation()
        end
        false
    catch
        true
    end))
    @test in_notebook(:(@simulation begin
        patient = check_up()
        @schedule at 0 patient
        start_simulation(until = 5)
        working = patient.state === :working
        start_simulation()
        working && patient.state !== :working
    end))
    # Without release, the next one waits for ever
    @test in_notebook(quote
        @process forgetful(nurses) begin
            request(nurses)
            work(5)
        end
        @simulation begin
            nurses = Resource(1, "nurses")
            @schedule at 0 forgetful(nurses)
            @schedule at 1 forgetful(nurses)
            start_simulation()
            length(waiting_processes())
        end
    end) == 1
end

end

close_lesson()
