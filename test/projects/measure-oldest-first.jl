# Measures what lesson 4 of course 3 says in part 5: what changes if the model serves the oldest of equal projects first.
# It isn't one of the tests, as it takes longer. From the courses' folder:
#
#     julia --project=. test/projects/measure-oldest-first.jl

import SoftwareDevelopmentModel as Model

"The delay of each of 50 projects in each of 100 runs."
delays(managers) = [p.cum_delay for run in 0:99 for p in
    Model.simulate_projects(50, run, [:project_management => managers, :development => 1000, :testing => 500, :maintenance => 1]).projects]

const MANAGERS = (40, 20)
newest = map(delays, MANAGERS)

# The model's rules again. A development has one more argument, the number in the order in which it asked the area
Model.eval(Meta.parse(raw"""
begin
function functional_area_ruleset(changes::Vector{Pair{Symbol, Int}})
    ruleset = Ruleset(:functional_area)
    counter = Ref(0)
    # which project goes first if everything else is the same
    first_give(n2, n) = n2 < n
    first_take(n2, n) = n2 < n
    first_lose(n3, n2) = n3 > n2
    @rule (initial_request, ruleset) begin
        _request = request_staffing(_development, _criticality, _initial)
        no(development(_development, __))
      =>
        retract(_request)
        number = (counter[] += 1)
        @posit development(_development, _criticality, $number, _initial, 0)
    end
    @rule (subsequent_request, ruleset) begin
        _request = request_staffing(_development, _, _delta)
        _fact = development(_development, _criticality, _number, _desired, _current)
      =>
        retract(_request)
        @replace(_fact, development(_development, _criticality, _number, $(_current + _delta), _current))
    end
    @rule (assign_staff, ruleset) begin
        _staffing = staffing(_assigned, _unassigned > 0)
        _fact = development(_development, _criticality, _number, _desired, _current < _desired)
        no(development(_, _criticality_2, _number_2,
                       _desired_2:(_criticality_2 > _criticality ||
                                   (_criticality_2 == _criticality && _desired_2 > _desired) ||
                                   (_criticality_2 == _criticality && _desired_2 == _desired && first_give(_number_2, _number))),
                       _current_2 < _desired_2))
      =>
        use = Int(min(_desired - _current, _unassigned))
        @replace(_fact, development(_development, _criticality, _number, _desired, $(_current + use)))
        @replace(_staffing, staffing($(_assigned + use), $(_unassigned - use)))
        push!(changes, _development => _current + use)
    end
    @rule (reassign_staff, ruleset) begin
        staffing(_, 0)
        _fact_1 = development(_development_1, _criticality_1, _number_1, _desired_1, _current_1 < _desired_1)
        _fact_2 = development(_development_2, _criticality_2 < _criticality_1, _number_2, _desired_2, _current_2 > 0)
        no(development(_, _criticality_3 < _criticality_1, _number_3,
                       _desired_3:(_criticality_3 < _criticality_2 ||
                                   (_criticality_3 == _criticality_2 && _desired_3 > _desired_2) ||
                                   (_criticality_3 == _criticality_2 && _desired_3 == _desired_2 && first_lose(_number_3, _number_2))),
                       _current_3 > 0))
        no(development(_, _criticality_4, _number_4,
                       _desired_4:(_criticality_4 == _criticality_1 && _desired_4 == _desired_1 && first_take(_number_4, _number_1)),
                       _current_4 < _desired_4))
      =>
        use = min(_desired_1 - _current_1, _current_2)
        @replace(_fact_1, development(_development_1, _criticality_1, _number_1, _desired_1, $(_current_1 + use)))
        @replace(_fact_2, development(_development_2, _criticality_2, _number_2, _desired_2, $(_current_2 - use)))
        push!(changes, _development_2 => _current_2 - use)
        push!(changes, _development_1 => _current_1 + use)
    end
    @rule (release_staff, ruleset) begin
        _staffing = staffing(_assigned, _unassigned)
        _fact = development(_development, _criticality, _number, _desired, _current > _desired)
      =>
        excess = _current - _desired
        @replace(_fact, development(_development, _criticality, _number, _desired, _desired))
        @replace(_staffing, staffing($(_assigned - excess), $(_unassigned + excess)))
        push!(changes, _development => _desired)
    end
    @rule (remove_completed_development, ruleset) begin
        _fact = development(_, _, _, 0, 0)
      =>
        retract(_fact)
    end
    ruleset
end
end
"""))

oldest = map(managers -> Base.invokelatest(delays, managers), MANAGERS)

mean(list) = sum(list) / length(list)
for (managers, a, b) in zip(MANAGERS, newest, oldest)
    change = abs.(a .- b)
    println(managers, " managers: mean delay ", round(mean(a); digits = 1), " days with the newest first, ", round(mean(b); digits = 1), " with the oldest first; ",
            round(100 * mean(change .> 1e-6); digits = 1), "% of the projects have another delay, and ", count(>(240), change), " of ", length(a), " by more than 240 days")
end
