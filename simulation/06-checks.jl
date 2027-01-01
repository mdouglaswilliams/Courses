"""
Checks the exercises of lesson 6, "Processes and resources". They are here so that the notebook
doesn't give the answers away.
"""
module Checks

using EventLoom
using ..Tools

export check_patient, check_job, check_emergency, check_bad_minute, check_consultation

# A process that never ends would stop the notebook
const LIMIT = 1000.0

"The error inside the ones that Julia and EventLoom wrap it in."
function cause(error)
    while true
        if error isa TaskFailedException
            error = error.task.exception
        elseif error isa CompositeException
            error = first(error.exceptions)
        elseif hasproperty(error, :exception) && error.exception isa Exception
            error = error.exception
        else
            return error
        end
    end
end

failed(error) =
    not_yet("Your process stopped with an error:\n\n```\n$(first(split(sprint(showerror, cause(error)), '\n')))\n```")

short(x) = isinteger(x) ? string(Int(x)) : string(round(x; digits = 2))

"The minutes for which units of a resource were in use, each unit counted."
busy(resource) = (stats = resource.allocated.stats; stats.n > 0 ? stats.mean * stats.n : 0.0)

# Exercise 1

function check_patient(process)
    doctors, starts = Resource(1, "doctors"), fill(-1.0, 5)
    try
        @simulation begin
            for (i, urgency) in enumerate((0, 0, 1, 2, 1))
                @schedule at i - 1 process(i, urgency, 10, doctors, starts)
            end
            start_simulation(until = LIMIT)
        end
    catch error
        return failed(error)
    end
    test = "Five patients come one after another, with urgency 0, 0, 1, 2 and 1. "
    any(<(0), starts) && return not_yet(test * "Not all of them are seen by the doctor.")
    allunique(starts) && all(>=(10), diff(sort(starts))) ||
        return not_yet(test * "The doctor sees several of them at the same time. Keep the work inside `@with_resource`.")
    order = sortperm(starts)
    order == [1, 4, 3, 5, 2] && return correct("The most urgent one goes first, and those with the same urgency go in the order in which they came.")
    order == 1:5 && return not_yet(test * "They are still seen in that order. Give `@with_resource` a `priority`, between `doctors` and `begin`.")
    order == [1, 2, 3, 5, 4] && return not_yet(test * "Now the least urgent go first. The **highest** priority is served first.")
    order == [1, 3, 4, 5, 2] && return not_yet(test * "Both levels are treated alike. The one with 2 should go before those with 1.")
    not_yet(test * "They are seen in the order $(join(order, ", ")), and it should be 1, 4, 3, 5, 2.")
end

# Exercise 2

"Run jobs, each with the time when it comes and the nurses it needs."
function try_jobs(process, jobs)
    nurses, starts = Resource(3, "nurses"), fill(-1.0, length(jobs))
    @simulation begin
        for (i, (time, needed)) in enumerate(jobs)
            @schedule at time process(i, needed, 5, nurses, starts)
        end
        start_simulation(until = LIMIT)
    end
    starts, busy(nurses)
end

function check_job(process)
    two, one = try
        try_jobs(process, [(0, 2), (1, 2)]), try_jobs(process, [(0, 1), (1, 1)])
    catch error
        return failed(error)
    end
    test = "Two jobs of 5 minutes come at 0 and 1, and each needs two of the three nurses. "
    starts, used = two
    any(<(0), starts) && return not_yet(test * "One of them never starts.")
    starts == [0, 1] && used < 1 && return not_yet(test * "No nurse is busy while they are done. Keep the work inside `@with_resource`.")
    starts == [0, 1] && return not_yet(test * "The second one starts at 1, with only one nurse left for it. Take `needed` nurses, and not just one.")
    starts == [0, 5] || return not_yet(test * "They should start at 0 and 5, and they start at $(short(starts[1])) and $(short(starts[2])).")
    used ≈ 20 || return not_yet(test * "That makes 20 minutes of nursing, and it came to $(short(used)). Is the work inside `@with_resource`?")
    one[1] == [0, 1] && one[2] ≈ 10 || return not_yet("Two nurses each time is right for some jobs, but not for all. The number is in `needed`.")
    correct("The second job waits until two nurses are free, although one is free all the time.")
end

# Exercise 3

@process test_patient(done) begin
    work(10)
    push!(done, current_time())
end

@event look(patient, states) begin
    push!(states, patient.state)
end

function check_emergency(process)
    done, states, ended = Float64[], Symbol[], Ref(0.0)
    try
        @simulation begin
            patient = test_patient(done)
            urgent = process(patient, 3)
            @schedule at 0 patient
            @schedule at 4 urgent
            @schedule at 5 look(patient, states)
            @schedule at 6.5 look(urgent, states)
            start_simulation(until = LIMIT)
        end
    catch error
        return failed(error)
    end
    test = "A check-up of 10 minutes starts at 0, and an emergency of 3 minutes comes at 4. "
    during, urgent = states
    isempty(done) && return not_yet(test * "The check-up stops, but never goes on. Use `resume`, with the notice from `interrupt`.")
    time = only(done)
    if during === :interrupted
        urgent === :working || return not_yet(test * "The check-up stops for it, but the emergency isn't treated. Keep `work(minutes)`.")
        time ≈ 13 && return correct("The check-up is done at 13, which is 3 minutes later than without the emergency.")
        return not_yet(test * "The check-up should be done at 13, and it is done at $(short(time)).")
    end
    time ≈ 10 && return not_yet(test * "The check-up goes on during the emergency, and is done at 10. The doctor treats two people at once. Interrupt the patient **before** the work, and resume them **after** it.")
    not_yet(test * "The check-up should be done at 13, and it is done at $(short(time)). It should stop at 4, and go on at 7.")
end

# Exercises 4 and 5

@process test_operation(room, doctor, done) begin
    @with_resource room begin
        work(5)
        @with_resource doctor begin
            work(20)
        end
    end
    push!(done, :operation)
end

@process test_consultation(room, doctor) begin
    @with_resource doctor begin
        work(5)
        @with_resource room begin
            work(10)
        end
    end
end

"Whether an operation at 0 and a consultation at a minute get stuck."
function gets_stuck(consultation, minute)
    room, doctor, done = Resource(1, "room"), Resource(1, "doctor"), Symbol[]
    @simulation begin
        @schedule at 0 test_operation(room, doctor, done)
        @schedule at minute consultation(room, doctor)
        start_simulation(until = LIMIT)
        !isempty(waiting_processes()) || isempty(done)
    end
end

function check_bad_minute(minute)
    ismissing(minute) && return unanswered("Try some minutes with `run_morning(consultation, ...)`, in a new cell or in the one above.")
    minute isa Real && !(minute isa Bool) || return not_yet("The answer needs to be a number, such as `10`.")
    0 <= minute <= 500 || return not_yet("Choose a minute from 0 on, and not a very late one.")
    gets_stuck(test_consultation, minute) &&
        return correct("The operation has the room and needs the doctor. The consultation has the doctor and needs the room.")
    minute < 25 && return not_yet("At minute $(short(minute)), the operation has the room **and** the doctor. So the consultation has to wait, and then everything goes well. When does the operation have only the room?")
    not_yet("At minute $(short(minute)), the operation is over, so there is nobody to get stuck with. Come earlier.")
end

function check_consultation(process)
    room, doctor = Resource(1, "room"), Resource(1, "doctor")
    stuck = try
        # By itself, to see what it uses
        @simulation begin
            @schedule at 0 process(room, doctor)
            start_simulation(until = LIMIT)
        end
        [minute for minute in 0:0.5:30 if gets_stuck(process, minute)]
    catch error
        return failed(error)
    end
    busy(doctor) < 14.99 && return not_yet("The patient needs the doctor for 15 minutes, to talk and for the examination. Your consultation has the doctor for $(short(busy(doctor))).")
    busy(room) < 9.99 && return not_yet("The patient needs the room for the 10 minutes of the examination. Your consultation has it for $(short(busy(room))).")
    isempty(stuck) || return not_yet("It still gets stuck if the consultation comes at minute $(short(last(stuck))). The operation takes the room first, and then the doctor. In which order does the consultation take them?")
    busy(doctor) > 15.01 && return not_yet("It can't get stuck, but the doctor is busy for $(short(busy(doctor))) minutes, and 15 are enough.")
    correct("It never gets stuck, whenever the consultation comes. Both now take the room first.")
end

end
