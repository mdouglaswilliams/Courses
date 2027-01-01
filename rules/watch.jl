"""
Runs rules and writes down what the engine does, for the lessons about Retiform.
"""
module Watch

using Markdown
using Retiform

export facts_only, run_rules, steps_table, trace_text, facts_about

"A ruleset that has only facts, given as tuples such as `(:stock, :apples, 3)`."
function facts_only(facts...)
    rules = Ruleset()
    append!(rules.facts, [Fact(first(f), Base.tail(f)) for f in facts])
    return rules
end

"""
    run_rules(rulesets...; late = [], news = nothing, limit = 2000, strategy = :depth)

Run the rules, and return the facts at the end and the steps to them. A step has the rule, the facts that it
used, and those that it added and removed. `trace` has the lines that the engine printed. The facts of `late` are pairs (child, parent), which arrive when the engine has nothing left
to do, and so does the ruleset `news`. After `limit` steps, it stops, and `finished` is false.
"""
function run_rules(rulesets...; late = [], news = nothing, limit = 2000, strategy = :depth)
    inference = Inference()
    printed = mktemp() do path, io
        # The engine prints its trace, and there is no other way to get at it
        redirect_stdout(io) do
            @inference inference begin
                set_inference_strategy!(strategy)
                inference.trace = true
                foreach(activate, rulesets)
                start_inference(; iterations = limit)
                for (child, parent) in late
                    @posit parent($child, $parent)
                end
                isnothing(news) || activate(news)
                isempty(late) && isnothing(news) || start_inference(; iterations = limit)
            end
        end
        close(io)
        readlines(path)
    end
    known, steps = Dict{String,String}(), NamedTuple[]
    for line in printed
        if (m = match(r"^>>> (f-\d+): (.*)$", line)) !== nothing
            known[m[1]] = m[2]
            isempty(steps) || push!(last(steps).so, m[2])
        elseif (m = match(r"^<<< f-\d+: (.*)$", line)) !== nothing
            isempty(steps) || push!(last(steps).gone, m[1])
        elseif (m = match(r"^--- \d+: (.*) ---$", line)) !== nothing
            push!(steps, (; rule = m[1], because = String[], so = String[], gone = String[]))
        elseif (m = match(r"^<== .*?: \(\[(.*?)\]", line)) !== nothing && !isempty(steps) && isempty(last(steps).because) && isempty(last(steps).so)
            append!(last(steps).because, [known[f] for f in split(m[1], ", ") if haskey(known, f)])
        end
    end
    facts = [a.fact for a in values(inference.working_memory)]
    return (; facts, steps, trace = printed, finished = length(steps) < limit)
end

"The pairs of arguments of all facts with a predicate and two arguments."
facts_about(predicate, facts) =
    [f.arguments for f in facts if f.predicate === predicate && f.arguments isa Tuple && length(f.arguments) == 2]

"A table of steps, from number `first` on. If a step removed something, there is a column for that."
function steps_table(steps; first = 1)
    # With spaces that don't break, a fact stays on one line
    code(facts, none) = isempty(facts) ? none : join(("`$(replace(f, ' ' => '\u00a0'))`" for f in facts), " and ")
    removes = any(s -> !isempty(s.gone), steps)
    rows = ["| $(k + first - 1) | `$(s.rule)` | $(code(s.because, "")) | $(code(s.so, "nothing new")) |" * (removes ? " $(code(s.gone, "")) |" : "") * "\n"
            for (k, s) in enumerate(steps)]
    Markdown.parse("| | Rule | Because of | It adds |" * (removes ? " It removes |" : "") * "\n|--:|:--|:--|:--|" * (removes ? ":--|" : "") * "\n" * join(rows))
end

"The engine's trace, without the values of the variables, which make the lines long."
trace_text(trace) = Markdown.parse("```\n" * join((replace(line, r"\(\d+:\d+\): \(\[(.*?)\].*$" => s": \1") for line in trace), "\n") * "\n```")

end
