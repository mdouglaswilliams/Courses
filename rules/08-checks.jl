"""
Checks the exercises of lesson 8, "Why Rete is fast". It also has the small engine of lesson 3, an engine that
remembers, and the pictures of Retiform's networks. They are here so that the notebook doesn't give the answers
away.
"""
module Checks

using ..Tools, ..Watch
using Markdown, Retiform

export check_new_tries, check_join, check_shared, check_time, check_near,
       show_repeats, show_work, show_network, show_first_runs, show_times, show_retiform_times, show_orders, show_same_name,
       join_two, shortest_time, small_engine, memory_engine, network, kept, places, people_in_a_row

# The small engine of lesson 3

is_variable(x) = x isa Symbol && startswith(string(x), "_")

"Match one pattern with one fact, and return the bindings, or nothing."
function match_one(pattern, fact, bindings)
    length(pattern) == length(fact) || return nothing
    bindings = copy(bindings)
    for (p, f) in zip(pattern, fact)
        if !is_variable(p)
            p == f || return nothing
        elseif haskey(bindings, p)
            bindings[p] == f || return nothing
        else
            bindings[p] = f
        end
    end
    return bindings
end

fill_in(adds, bindings) = Tuple(get(bindings, x, x) for x in adds)

const FAMILY_RULES = [(name = :one, patterns = [(:parent, :_person, :_parent)], adds = (:ancestor, :_person, :_parent)),
                      (name = :two, patterns = [(:ancestor, :_parent, :_ancestor), (:parent, :_person, :_parent)], adds = (:ancestor, :_person, :_ancestor))]

"The facts about n people, each of them a child of the next."
people_in_a_row(n) = Any[(:parent, Symbol(:p, k), Symbol(:p, k + 1)) for k in 1:n-1]

"Run rules as in lesson 3. `seen` gets each try, if it is a set. Return the facts and the number of tries."
function small_engine(rules, facts; seen = nothing)
    known, steps, tries = collect(Any, facts), Any[], 0
    function try_one(pattern, fact, bindings)
        tries += 1
        seen === nothing || push!(seen, (pattern, fact, bindings))
        return match_one(pattern, fact, bindings)
    end
    while true
        ready = Any[]
        for rule in rules
            found = [Dict()]
            for pattern in rule.patterns
                found = [new for bindings in found for fact in known for new in (try_one(pattern, fact, bindings),) if new !== nothing]
            end
            append!(ready, (step for step in ((; rule, bindings) for bindings in found) if !(step in steps)))
        end
        isempty(ready) && return (; known, tries)
        step = first(ready)
        new = fill_in(step.rule.adds, step.bindings)
        new in known || push!(known, new)
        push!(steps, step)
    end
end

# An engine that remembers

"The lesson's own `my_join`."
join_two(left, right) = all(v -> get(left, v, right[v]) == right[v], keys(right)) ? merge(left, right) : nothing

"""
Run rules, and keep what fits each pattern (`fits`), and what fits the first patterns of a rule together (`together`).
A new fact is only compared with those. Return the facts, and how many facts were matched with a pattern and how many
pairs were joined.
"""
function memory_engine(rules, facts; join = join_two, limit = 100_000)
    fits = [[Any[] for _ in rule.patterns] for rule in rules]
    together = [Any[k == 0 ? Any[Dict()] : Any[] for k in 0:length(rule.patterns)] for rule in rules]
    known, ready, matches, joins = Any[], Any[], 0, 0
    function pass_on(r, k, bindings)
        push!(together[r][k+1], bindings)
        k == length(rules[r].patterns) && return push!(ready, (rules[r], bindings))
        foreach(fact_bindings -> join_them(r, k + 1, bindings, fact_bindings), copy(fits[r][k+1]))
    end
    function join_them(r, k, left, right)
        joins += 1
        joins > limit && error("After $limit joins, the engine still wasn't done.")
        both = Base.invokelatest(join, left, right)
        both === nothing || pass_on(r, k, both)
    end
    function add(fact)
        fact in known && return
        push!(known, fact)
        # From the last pattern to the first, so that a fact that fits two of them isn't joined twice
        for r in eachindex(rules), k in reverse(eachindex(rules[r].patterns))
            matches += 1
            bindings = match_one(rules[r].patterns[k], fact, Dict())
            bindings === nothing && continue
            push!(fits[r][k], bindings)
            foreach(left -> join_them(r, k, left, bindings), copy(together[r][k]))
        end
    end
    foreach(add, facts)
    while !isempty(ready)
        rule, bindings = popfirst!(ready)
        add(fill_in(rule.adds, bindings))
    end
    return (; known, matches, joins)
end

commas(n) = replace(string(n), r"(?<=\d)(?=(\d{3})+$)" => ",")

function show_repeats()
    rows = map((4, 8, 16)) do n
        seen = Set()
        tries = small_engine(FAMILY_RULES, people_in_a_row(n); seen).tries
        "| $n | $(commas(tries)) | $(commas(length(seen))) | $(floor(Int, 100 * (1 - length(seen) / tries)))% |\n"
    end
    Markdown.parse("| People | Tries | Different ones | Repeated |\n|--:|--:|--:|--:|\n" * join(rows))
end

"The work of the two engines. The second one uses the learner's `my_join`."
function show_work(my_join)
    my_join isa Function || return md"`my_join` isn't a function any more."
    rows = String[]
    for n in (4, 8, 16)
        small = small_engine(FAMILY_RULES, people_in_a_row(n))
        big = try
            memory_engine(FAMILY_RULES, people_in_a_row(n); join = my_join)
        catch
            return md"With your `my_join`, the engine doesn't work yet. The box above says more."
        end
        Set(big.known) == Set(small.known) || return md"With your `my_join`, the engine doesn't find the right ancestors yet. The box above says more."
        push!(rows, "| $n | $(commas(small.tries)) | $(commas(big.matches)) | $(commas(big.joins)) |\n")
    end
    Markdown.parse("| People | Small engine: tries | With a memory: facts matched | Pairs joined |\n|--:|--:|--:|--:|\n" * join(rows))
end

failed(error) = not_yet("It stopped with an error:\n\n```\n$(first(split(sprint(showerror, error), '\n')))\n```")

# Exercise 1

function check_new_tries(answer)
    answer isa NamedTuple && keys(answer) == (:small, :memory) || return not_yet("Keep the form `(small = …, memory = …)`.")
    all(ismissing, answer) && return unanswered("Replace each `missing` with a number.")
    any(ismissing, answer) && return not_yet("One number is still `missing`.")
    answer == (small = 101, memory = 1) && return correct("The 100 old facts haven't changed, and neither has the pattern. Only the new one is a question.")
    answer.small == 100 && return not_yet("The small engine looks at all facts that it knows, and now there is one more.")
    answer.small == 1 && return not_yet("The small engine remembers nothing. In each round, it starts from the beginning.")
    answer.small == 201 && return not_yet("Only count the round **after** the new fact, and not the one before.")
    answer.small == 101 || return not_yet("The small engine matches the pattern with each fact. How many are there now?")
    answer.memory == 0 && return not_yet("Nobody has looked at the new fact before. It might fit.")
    not_yet("The engine with a memory knows which of the 100 old facts fit. What doesn't it know yet?")
end

# Exercise 2

function check_join(f)
    f isa Function || return not_yet("Keep `my_join` a function.")
    # left, right, the right result, and what is wrong if it's another one
    cases = [
        (Dict(:_parent => :clara, :_ancestor => :ann), Dict(:_person => :emma, :_parent => :clara), Dict(:_parent => :clara, :_ancestor => :ann, :_person => :emma), "Both say that `_parent` is Clara. So they fit, and the result has all three variables."),
        (Dict(:_parent => :clara, :_ancestor => :ann), Dict(:_person => :emma, :_parent => :david), nothing, "For one, `_parent` is Clara, and for the other, it is David. That doesn't fit, so the result is `nothing`."),
        (Dict(), Dict(:_person => :emma), Dict(:_person => :emma), "At the start, nothing is known. An empty `Dict` fits everything."),
        (Dict(:_x => 1), Dict(:_y => 2), Dict(:_x => 1, :_y => 2), "They have no variable in common, so nothing can be wrong between them."),
        (Dict(:_a => 1, :_b => 2, :_c => 3), Dict(:_a => 1, :_b => 9, :_d => 4), nothing, "`_a` is the same in both, but `_b` isn't. **All** common variables have to agree."),
        (Dict(:_a => 1, :_b => 2), Dict(:_b => 2, :_a => 7), nothing, "`_b` is the same in both, but `_a` isn't. **All** common variables have to agree."),
    ]
    results = Any[]
    for (left, right, _, _) in cases
        before = copy(left), copy(right)
        answer = try
            Base.invokelatest(f, left, right)
        catch error
            return failed(error)
        end
        (left, right) == before || return not_yet("Your function changes `$(left == before[1] ? "right" : "left")`. The engine still needs it for other facts. `merge` makes a new `Dict`, and `merge!` doesn't.")
        push!(results, answer)
    end
    all(ismissing, results) && return unanswered("Replace `missing`. When do the two fit, and what is known then?")
    for ((left, right, wanted, why), answer) in zip(cases, results)
        isequal(answer, wanted) || return not_yet("For `$(written(left))` and `$(written(right))`, your function gives `$(written(answer))`. $why")
    end
    correct("This is all that an engine needs to put two patterns together. It never has to look at the old facts again.")
end

written(x) = x isa AbstractDict ? "Dict($(join(("$(repr(k)) => $(repr(v))" for (k, v) in sort(collect(x); by = string)), ", ")))" : repr(x)

# The network of Retiform

"A ruleset with many facts, given as a list of tuples. `facts_only` is slow with thousands of arguments."
function many_facts(tuples)
    rules = Ruleset()
    append!(rules.facts, [Fact(first(t), Base.tail(t)) for t in tuples])
    return rules
end

"Make the network of some rulesets, with the facts that they have, but don't run any rule."
function network(rulesets...)
    inference = Inference()
    @inference inference begin
        foreach(activate, rulesets)
        # The start of the network gets its empty match only when the engine starts
        start_inference(; iterations = 0)
    end
    return inference
end

"The join nodes of a rule, from the start."
function joins_of(rule_node)
    nodes, node = Any[], rule_node.join_node
    while node !== nothing
        pushfirst!(nodes, node)
        node = node.left
    end
    return nodes
end

"How many matches each node keeps, by its name."
function kept(inference)
    counts = Dict{String,Int}()
    for rule_node in inference.rule_nodes
        counts[rule_node.id] = length(rule_node.matches)
        for node in joins_of(rule_node)
            counts[node.id] = length(node.matches)
            node.right === nothing || (counts[node.right.id] = length(node.right.matches))
        end
    end
    return counts
end

escape(text) = replace(string(text), "&" => "&amp;", "<" => "&lt;", ">" => "&gt;")

"""
Draw the network of up to three rules, each in a column. With `news`, the nodes that have something new after these
facts are filled. With `counts`, each node says how much it keeps.
"""
function show_network(rulesets...; news = nothing, counts = false)
    before = kept(network(rulesets...))
    inference = news === nothing ? network(rulesets...) : network(rulesets..., news)
    now = kept(inference)
    changed(id) = news !== nothing && now[id] != before[id]
    rules = inference.rule_nodes
    column, row, wide, narrow, tall, width = 240, 88, 144, 62, 42, 740
    left = (width - column * length(rules)) / 2
    # Each join node is in the middle of its rules, with its pattern on the left
    users = Dict{String,Vector{Int}}()
    for (c, rule_node) in enumerate(rules), node in joins_of(rule_node)
        push!(get!(users, node.id, Int[]), c)
    end
    x_join(node) = left + column * (sum(users[node.id]) / length(users[node.id]) - 1) + wide + 20 + narrow / 2
    place, drawn, io = Dict{String,Tuple{Float64,Float64}}(), Set{Any}(), IOBuffer()
    deepest = maximum(length(joins_of(r)) for r in rules)
    words = join(("The rule $(r.rule.name) uses $(join((n.right === nothing ? n.id : "$(n.right.id) and $(n.id)" for n in joins_of(r)), ", then ")), and ends in $(r.id)." for r in rules), " ")
    print(io, """<figure style="margin:0"><div style="overflow-x:auto"><svg viewBox="0 0 $width $(row * deepest + tall + 16)" role="img" aria-label="$words" """,
          """style="width:100%;min-width:640px;height:auto;font:12.5px system-ui,sans-serif" fill="currentColor">""")
    function arrow(x1, y1, x2, y2, label = "")
        (x1, y1, x2, y2) in drawn && return
        push!(drawn, (x1, y1, x2, y2))
        size = hypot(x2 - x1, y2 - y1)
        a, b = (x2 - x1) / size, (y2 - y1) / size
        r(v) = round(v; digits = 1)
        print(io, """<line x1="$(r(x1))" y1="$(r(y1))" x2="$(r(x2 - 8a))" y2="$(r(y2 - 8b))" stroke="currentColor" stroke-opacity=".6" stroke-width="1.5"/>""",
              """<polygon points="$(r(x2)),$(r(y2)) $(r(x2 - 9a - 4b)),$(r(y2 - 9b + 4a)) $(r(x2 - 9a + 4b)),$(r(y2 - 9b - 4a))" fill-opacity=".7"/>""")
        isempty(label) || print(io, """<text x="$(r((x1 + x2) / 2 + 8))" y="$(r((y1 + y2) / 2 + 2))">$label</text>""")
    end
    function box(id, x, y, w, lines; round = 4)
        id in drawn && return
        push!(drawn, id)
        place[id] = (x, y)
        look = changed(id) ? """fill="#2f6fb5" fill-opacity=".25" stroke="#2f6fb5" stroke-width="2.5" """ : """fill="none" stroke="currentColor" stroke-opacity=".6" """
        print(io, """<rect x="$(x - w / 2)" y="$(y - tall / 2)" width="$w" height="$tall" rx="$round" $look/>""")
        for (k, line) in enumerate(lines)
            print(io, """<text x="$x" y="$(y + 4 + 16 * (k - (length(lines) + 1) / 2))" text-anchor="middle">$(escape(line))</text>""")
        end
    end
    name(id) = counts ? "$id keeps $(now[id])" : id
    for (c, rule_node) in enumerate(rules)
        nodes = joins_of(rule_node)
        for (k, node) in enumerate(nodes)
            x, y = x_join(node), 8 + tall / 2 + row * (k - 1)
            kind = hasproperty(node, :existential) ? "$(node.id) ($(node.existential))" : node.id
            box(node.id, x, y, narrow, counts ? [kind, "keeps $(now[node.id])"] : [kind]; round = 20)
            if node.right !== nothing
                x_match = x - narrow / 2 - 20 - wide / 2
                box(node.right.id, x_match, y, wide, [name(node.right.id), repr(node.right.precondition.match_pattern)])
                arrow(x_match + wide / 2, y, x - narrow / 2, y)
            end
            if k > 1
                x_before = x_join(nodes[k-1])
                together = length(users[node.id])
                arrow(x_before, y - row + tall / 2, x, y - tall / 2, together > 1 ? "$together rules" : "")
            end
        end
        x, y = x_join(last(nodes)), 8 + tall / 2 + row * length(nodes)
        arrow(x, y - row + tall / 2, x, y - tall / 2)
        box(rule_node.id, x, y, narrow + 20, [rule_node.id * ": " * string(rule_node.rule.name); counts ? ["$(now[rule_node.id]) ready"] : String[]])
    end
    print(io, "</svg></div></figure>")
    HTML(String(take!(io)))
end

# Exercise 3

function check_shared(answer)
    answer isa AbstractVector || return not_yet("Write a list, such as `[:J1, :M2]`.")
    all(a -> a isa Symbol, answer) || return not_yet("Write each name with a colon, such as `[:J1, :M2]`.")
    unknown = findfirst(a -> !(a in (:J1, :J2, :J3, :J4, :J5, :M1, :M2, :M3, :M4, :R1, :R2, :R3)), answer)
    isnothing(unknown) || return not_yet("There is no node `$(answer[unknown])` in the picture.")
    answer == [:J1] && return unanswered("`J1` is where all rules start. Follow the arrows from there.")
    Set(answer) == Set([:J1, :J2, :M1]) && return correct("All three rules start with the same pattern, so that part is there only once.")
    (:M2 in answer || :M3 in answer) && return not_yet("`M2` and `M3` are both about the stock, but the patterns are different, and each is used by one rule.")
    any(in((:R1, :R2, :R3)), answer) && return not_yet("Each rule has an end of its own. Look for nodes that are on the way to **all three**.")
    extra = findfirst(a -> !(a in (:J1, :J2, :M1)), answer)
    isnothing(extra) || return not_yet("Only one rule uses `$(answer[extra])`.")
    :J1 in answer || return not_yet("The start, `J1`, is used by all rules, too.")
    not_yet(:J2 in answer ? "`J2` gets its facts from somewhere. From where?" : "`M1` hands its facts on to a node. Who uses that one?")
end

# Exercise 4

"The lesson's own `my_time`."
shortest_time(f) = minimum(@elapsed(f()) for _ in 1:9)

function check_time(my_time)
    my_time isa Function || return not_yet("Keep `my_time` a function.")
    calls = Ref(0)
    # Slow when it is called first, as with compiling, and once more in between, as if something else was running
    work() = (calls[] += 1; sleep(calls[] in (1, 3) ? 0.15 : 0.02))
    answer = try
        Base.invokelatest(my_time, work)
    catch error
        return failed(error)
    end
    ismissing(answer) && return unanswered("Replace `missing`. Start with `@elapsed f()`.")
    answer isa Real || return not_yet("The function should return a number of seconds, and yours gives `$(first(repr(answer), 60))`.")
    calls[] == 0 && return not_yet("Your function doesn't run `f` at all. To run it, write `f()`.")
    calls[] < 3 && return not_yet("Your function runs `f` $(calls[] == 1 ? "once" : "twice"). In the first run, Julia is still compiling. Run it at least three times.")
    answer < 0.005 && return not_yet("That is shorter than any of the runs. Is `f()` inside of `@elapsed`?")
    answer > 0.1 && return not_yet("That is as long as the slowest run, or longer. Which of the times says most about `f` itself?")
    answer > 0.045 && return not_yet("One of the runs was slow for a reason that has nothing to do with `f`. In an average, that still counts. Take the **shortest** one.")
    correct("Everything else on your computer can make a run slower, but nothing can make it faster than it is.")
end

"A time in a unit that is easy to read."
function readable(seconds)
    value, unit = seconds >= 1 ? (seconds, "s") : seconds >= 1e-3 ? (1e3 * seconds, "ms") : (1e6 * seconds, "µs")
    return "$(value >= 10 ? round(Int, value) : round(value; digits = 1)) $unit"
end

"The times of the first runs of a function that Julia has never seen."
function show_first_runs()
    fresh = Core.eval(Module(), :(n -> sum(sqrt(k) for k in 1:n if isodd(k))))
    times = [@elapsed(Base.invokelatest(fresh, 1000)) for _ in 1:4]
    Markdown.parse("| Run |" * join(" $k |" for k in 1:4) * "\n|:--|" * "--:|"^4 * "\n| **Time** |" * join(" $(readable(t)) |" for t in times))
end

family = let
    rules = Ruleset()
    @rule (one, rules) begin
        parent(_person, _parent)
    =>
        @posit ancestor(_person, _parent)
    end
    @rule (two, rules) begin
        ancestor(_parent, _ancestor)
        parent(_person, _parent)
    =>
        @posit ancestor(_person, _ancestor)
    end
    rules
end

"Activate some rulesets and run them. Return the inference."
function run_retiform(rulesets...)
    inference = network(rulesets...)
    @inference inference begin
        start_inference()
    end
    return inference
end

function show_times()
    rows = map((4, 8, 16, 20)) do n
        people = people_in_a_row(n)
        facts = many_facts(people)
        # Large ones take long, and were compiled by the small ones
        small = n < 16 ? shortest_time(() -> small_engine(FAMILY_RULES, people)) : @elapsed(small_engine(FAMILY_RULES, people))
        retiform = shortest_time(() -> run_retiform(facts, family))
        "| $n | $(readable(small)) | $(readable(retiform)) | $(commas(round(Int, small / retiform))) times |\n"
    end
    Markdown.parse("| People | Small engine | Retiform | Retiform is faster |\n|--:|--:|--:|--:|\n" * join(rows))
end

function show_retiform_times()
    rows = map((20, 40, 80, 160)) do n
        facts = many_facts(people_in_a_row(n))
        "| $n | $(commas(n * (n - 1) ÷ 2)) | $(readable(shortest_time(() -> run_retiform(facts, family)))) |\n"
    end
    Markdown.parse("| People | Facts about ancestors | Retiform |\n|--:|--:|--:|\n" * join(rows))
end

# Exercise 5

const CITIES = [:paris, :rome, :oslo, :lima, :cairo]

"Customers and shops in five cities, and the favorite shop of each customer."
places(customers, shops) = many_facts([[(:customer, Symbol(:c, k), CITIES[mod1(k, 5)]) for k in 1:customers]; [(:shop, Symbol(:s, k), CITIES[mod1(k, 5)]) for k in 1:shops];
                                       [(:favorite, Symbol(:c, k), Symbol(:s, mod1(7k, shops))) for k in 1:customers]])

"How many matches the joins of a rule keep, without the start."
joined(inference) = [length(node.matches) for node in joins_of(only(inference.rule_nodes))[2:end]]

"The matches and the times of rules with other orders of the same patterns, each a pair `name => ruleset`."
function show_orders(rulesets...; customers = 200, shops = 50)
    facts = places(customers, shops)
    rows = map(rulesets) do (name, rules)
        rules isa Ruleset && length(rules.rules) == 1 || return "| $name | | |\n"
        try
            "| $name | $(join(commas.(joined(network(facts, rules))), ", then ")) | $(readable(shortest_time(() -> run_retiform(facts, rules)))) |\n"
        catch
            "| $name | an error | |\n"
        end
    end
    Markdown.parse("| Rule | Matches after each pattern | Time |\n|:--|:--|--:|\n" * join(rows))
end

function check_near(rules)
    rules isa Ruleset || return not_yet("The last line of the cell should be `rules`, so that the cell returns the ruleset.")
    length(rules.rules) == 1 || return not_yet("There should be exactly one rule.")
    length(rules.rules[1].preconditions) == 3 || return not_yet("Keep all three patterns, and change only their order.")
    facts = places(200, 50)
    found, matches = try
        inference = run_retiform(facts, rules)
        [a.fact.arguments for a in values(inference.working_memory) if a.fact.predicate === :near], joined(network(facts, rules))
    catch error
        return failed(error)
    end
    right = Set((Symbol(:c, k), Symbol(:s, mod1(7k, 50))) for k in 1:200 if mod1(k, 5) == mod1(mod1(7k, 50), 5))
    Set(found) == right || return not_yet("The rule doesn't find the same facts any more. Change only the **order** of the patterns, and nothing in them.")
    matches[2] > 2000 && return not_yet("Now the first two patterns have no variable in common, and there are $(commas(matches[2])) pairs.")
    if matches[2] == 2000
        names = [p.match_pattern.predicate for p in rules.rules[1].preconditions]
        names[1] === :customer && return unanswered("After the second pattern, there are 2,000 matches: each customer with each shop in the same city. Which pattern says more about a customer?")
        return not_yet("You start with the shops now, but the first two patterns still give 2,000 pairs. Which pattern should not be the last one?")
    end
    correct("At most 200 matches at a time, instead of 2,000. Each customer has only one favorite shop, so that pattern belongs near the top.")
end

# The same name, or a comparison

function show_same_name(same, compared; orders = 1000)
    facts = many_facts([[(:order, Symbol(:c, k), Symbol(:i, k)) for k in 1:orders]; [(:stock, Symbol(:i, k), k) for k in 1:orders]])
    time(rules) = readable(minimum(@elapsed(network(facts, rules)) for _ in 1:3))
    Markdown.parse("| | $(commas(orders)) orders and $(commas(orders)) items |\n|:--|--:|\n| the same name | $(time(same)) |\n| a comparison | $(time(compared)) |\n")
end

end
