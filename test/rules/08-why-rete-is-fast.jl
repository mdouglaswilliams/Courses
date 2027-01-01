# Course 2, lesson 8, why Rete is fast

join_8(body) = "function my_join(left, right)\n$body\nend"
time_8(body) = "function my_time(f)\n\treturn $body\nend"
near_8(patterns...; last = "rules", action = "@posit near(_name, _shop)") = "my_near = let\n\trules = Ruleset()\n\t@rule (near, rules) begin\n" * join("\t\t$p\n" for p in patterns) * "\t=>\n\t\t$action\n\tend\n\t$last\nend;"
const CUSTOMER_8, SHOP_8, FAVORITE_8 = "customer(_name, _city)", "shop(_shop, _city)", "favorite(_name, _shop)"
const JOIN_8 = join_8("\tfor v in keys(right)\n\t\tif haskey(left, v) && left[v] != right[v]\n\t\t\treturn nothing\n\t\tend\n\tend\n\treturn merge(left, right)")

const ANSWERS_8 = [
    ("my_tries", "check_new_tries(", "my_tries = (small = 101, memory = 1)",
     ["my_tries = (small = 100, memory = 1)" => "one more", "my_tries = (small = 1, memory = 1)" => "remembers nothing", "my_tries = (small = 201, memory = 1)" => "after", "my_tries = (small = 7, memory = 1)" => "How many are there now",
      "my_tries = (small = 101, memory = 0)" => "Nobody has looked", "my_tries = (small = 101, memory = 101)" => "know yet", "my_tries = (small = 101, memory = missing)" => "still missing", "my_tries = 101" => "Keep the form"]),
    ("function my_join(", "check_join(", JOIN_8,
     [join_8("\treturn merge(left, right)") => "the result is nothing", join_8("\treturn nothing") => "So they fit", join_8("\tfor v in keys(right)\n\t\tif haskey(left, v) && left[v] == right[v]\n\t\t\treturn merge(left, right)\n\t\tend\n\tend\n\treturn nothing") => "An empty Dict fits",
      join_8("\tfor v in keys(right)\n\t\tif haskey(left, v)\n\t\t\treturn left[v] == right[v] ? merge(left, right) : nothing\n\t\tend\n\tend\n\treturn merge(left, right)") => "common variables have to agree",
      join_8("\tfor v in keys(right)\n\t\tif haskey(left, v) && left[v] != right[v]\n\t\t\treturn nothing\n\t\tend\n\tend\n\treturn merge!(left, right)") => "changes left", join_8("\treturn left[1]") => "stopped with an error"]),
    ("my_shared", "check_shared(", "my_shared = [:J1, :J2, :M1]",
     ["my_shared = [:J1, :J2]" => "From where", "my_shared = [:J1, :M1]" => "Who uses", "my_shared = [:J2, :M1]" => "The start", "my_shared = [:J1, :J2, :M1, :M2, :M3]" => "the patterns are different", "my_shared = [:J1, :J3]" => "Only one rule uses J3",
      "my_shared = [:J1, :R1]" => "end of its own", "my_shared = [:J9]" => "no node J9", "my_shared = [\"J1\"]" => "with a colon", "my_shared = :J1" => "Write a list"]),
    ("function my_time(", "check_time(", "function my_time(f)\n\treturn minimum(@elapsed(f()) for k in 1:5)\nend",
     [time_8("@elapsed(f())") => "once", time_8("minimum(@elapsed(f()) for k in 1:2)") => "twice", time_8("maximum(@elapsed(f()) for k in 1:5)") => "slowest run", time_8("sum(@elapsed(f()) for k in 1:5) / 5") => "In an average",
      time_8("minimum(@elapsed(f) for k in 1:5)") => "run f at all", time_8("[@elapsed(f()) for k in 1:3]") => "a number of seconds", time_8("g()") => "stopped with an error"]),
    ("my_near", "check_near(", near_8(CUSTOMER_8, FAVORITE_8, SHOP_8),
     [near_8(SHOP_8, CUSTOMER_8, FAVORITE_8) => "should not be the last", near_8(CUSTOMER_8, FAVORITE_8) => "Keep all three", near_8("customer(_name, _)", FAVORITE_8, "shop(_shop, _)") => "find the same facts",
      near_8(CUSTOMER_8, "shop(_shop, _town)", FAVORITE_8) => "find the same facts", near_8(CUSTOMER_8, FAVORITE_8, SHOP_8; last = "nothing") => "should be rules", near_8(CUSTOMER_8, FAVORITE_8, SHOP_8; action = "oops(_name)") => "stopped with an error"]),
]

shown_8(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "\u00a0" => " "), r"\s+" => " ")
run_8(code) = in_notebook(Meta.parse(code))
"A time from a table, in seconds."
seconds_8(text) = (m = match(r"^([\d.]+) (s|ms|µs)$", text); parse(Float64, m[1]) * Dict("s" => 1, "ms" => 1e-3, "µs" => 1e-6)[m[2]])
"The cells of a table, without its first row."
table_8(start) = [[strip(replace(c[1], r"<[^>]*>" => "", r"&#\d+;" => x -> string(Char(parse(Int, x[3:end-1]))))) for c in eachmatch(r"<td[^>]*>(.*?)</td>"s, r[1])]
                  for r in eachmatch(r"<tr>(.*?)</tr>"s, string(find_cell(start).output.body)) if occursin("<td", r[1])]

open_lesson("08-why-rete-is-fast.jl"; course = "rules")

@testset "Course 2, lesson 8, why Rete is fast" begin

test_untouched()

@testset "what the learner's answers change" begin
    @test occursin("doesn't work yet", shown_8("show_work("))
    cell = find_cell("function my_join(")
    untouched = cell.code
    type!(cell, JOIN_8)
    rows = table_8("show_work(")
    @test [r[2] for r in rows] == ["238", "11,774", "710,270"]
    # Each fact is matched once with each of the three patterns
    @test [r[3] for r in rows] == [string(3 * (n - 1 + n * (n - 1) ÷ 2)) for n in (4, 8, 16)]
    @test all(r -> parse(Int, replace(r[4], "," => "")) < parse(Int, replace(r[2], "," => "")) / 5, rows)
    # The text has the numbers for 16 people
    @test last(rows)[3:4] == ["405", "1,935"]
    type!(cell, join_8("\treturn merge(left, right)"))
    @test occursin("doesn't find the right ancestors yet", shown_8("show_work(")) || occursin("doesn't work yet", shown_8("show_work("))
    type!(cell, "my_join = 3")
    @test isempty(red_cells())
    type!(cell, untouched)
    cell = find_cell("my_near")
    untouched = cell.code
    for other in ((FAVORITE_8, CUSTOMER_8, SHOP_8), (FAVORITE_8, SHOP_8, CUSTOMER_8), (SHOP_8, FAVORITE_8, CUSTOMER_8))
        type!(cell, near_8(other...))
        @test first(feedback("check_near(")) == "Correct"
    end
    type!(cell, "my_near = nothing")
    @test isempty(red_cells())
    type!(cell, untouched)
end

# The lesson shows the solution of exercise 5 without the lines around the rule
@testset "the exercises" begin
    test_exercises(ANSWERS_8[1:4])
    cell = find_cell("my_near")
    untouched = cell.code
    @test first(feedback("check_near(")) == "Your turn"
    for (answer, hint) in ANSWERS_8[5][4]
        type!(cell, answer)
        title, text = feedback("check_near(")
        (title == "Not yet" && occursin(hint, text)) || println("expected ", hint, ": ", title, " ", text)
        @test title == "Not yet" && occursin(hint, text)
        @test isempty(red_cells())
    end
    type!(cell, ANSWERS_8[5][3])
    @test first(feedback("check_near(")) == "Correct"
    rows = table_8("show_orders(\"the first order\" => near_slow, \"yours\"")
    @test [r[2] for r in rows] == ["200, then 2,000, then 40", "200, then 200, then 40"]
    @test any(c -> startswith(c.code, "solution(") && occursin("\t$CUSTOMER_8\n\t$FAVORITE_8\n\t$SHOP_8\n=>", c.code), notebook.cells)
    type!(cell, untouched)
end

@testset "the text is right" begin
    @test [r[2:3] for r in table_8("show_repeats()")] == [["238", "72"], ["11,774", "1,050"], ["710,270", "16,470"]]
    # The engines and Retiform find the same
    for n in (4, 8, 12)
        pairs = run_8("Set(f[2:3] for f in small_engine(Checks.FAMILY_RULES, people_in_a_row($n)).known if f[1] == :ancestor)")
        @test pairs == run_8("Set(f[2:3] for f in memory_engine(Checks.FAMILY_RULES, people_in_a_row($n)).known if f[1] == :ancestor)")
        @test pairs == run_8("Set(a.fact.arguments for a in values(Checks.run_retiform(Checks.many_facts(people_in_a_row($n)), Checks.family).working_memory) if a.fact.predicate == :ancestor)")
        @test length(pairs) == n * (n - 1) ÷ 2
    end
    # The join of the example in part 2
    @test run_8("join_two(Dict(:_parent => :emma, :_ancestor => :clara), Dict(:_person => :zoe, :_parent => :emma))") == Dict(:_parent => :emma, :_ancestor => :clara, :_person => :zoe)
    @test run_8("join_two(Dict(:_parent => :emma, :_ancestor => :clara), Dict(:_person => :emma, :_parent => :clara))") === nothing
    # What the nodes keep, and which of them a new friend changes
    before = run_8("kept(network(shop_rules, orders))")
    after = run_8("kept(network(shop_rules, orders, facts_only((:friend, :carl))))")
    @test Set(id for id in keys(after) if after[id] != before[id]) == Set(["M4", "J5", "R3"])
    @test [before[id] for id in ("M1", "J2", "M2", "J3", "M3", "J4", "M4", "J5")] == [3, 3, 2, 2, 2, 1, 1, 1]
    nets = [string(c.output.body) for c in notebook.cells if startswith(c.code, "show_network(")]
    @test [count("stroke=\"#2f6fb5\"", n) for n in nets] == [0, 0, 3]
    @test all(n -> count("<rect", n) == 12, nets)
    # If hurry asks for the friend first, it shares only the start
    swapped = "let\nrules = Ruleset()\n" * match(r"rules = Ruleset\(\)\n(.*)\trules\nend"s, only(c.code for c in notebook.cells if occursin("\nshop_rules = let", c.code)))[1] * "rules\nend"
    swapped = replace(swapped, "order(_customer, _item)\n\t\tfriend(_customer)" => "friend(_customer)\n\t\torder(_customer, _item)")
    @test run_8("let nodes = network($swapped).rule_nodes\ncount(a -> any(b -> a === b, Checks.joins_of(nodes[1])), Checks.joins_of(nodes[3]))\nend") == 1
    @test run_8("let nodes = network(shop_rules).rule_nodes\ncount(a -> any(b -> a === b, Checks.joins_of(nodes[1])), Checks.joins_of(nodes[3]))\nend") == 2
    # Removing a fact takes its matches out again
    @test run_8("let i = network(shop_rules, orders)\n@inference i begin\nretract(only(a for a in values(i.working_memory) if a.fact.predicate == :friend))\nend\n[kept(i)[id] for id in (\"M4\", \"J5\", \"M1\")]\nend") == [0, 0, 3]
    # 40 customers and 10 shops in each city
    @test run_8("Checks.joined(network(places(200, 50), near_slow))") == [200, 2000, 40]
    @test run_8("Checks.joined(network(places(200, 50), near_cross))") == [200, 10_000, 200]
    @test run_8("Checks.joined(network(places(200, 50), near_chain))") == [200, 200, 200]
end

@testset "the times say what the text says" begin
    first_runs = seconds_8.(table_8("show_first_runs()")[1][2:end])
    @test first_runs[1] > 20 * minimum(first_runs)
    rows = table_8("show_times()")
    faster = [seconds_8(r[2]) / seconds_8(r[3]) for r in rows]
    println("Retiform is faster by ", round.(Int, faster))
    @test issorted(faster) && last(faster) > 200
    same, compared = (seconds_8(r[2]) for r in table_8("show_same_name("))
    @test compared > 5 * same
    slow, fast = (seconds_8(r[3]) for r in table_8("show_orders(\"favorite last\""))
    @test slow > 3 * fast
    slow, fast = (seconds_8(r[3]) for r in table_8("show_orders(\"the first order\" => near_slow, \"the better order\""))
    @test slow < 0.002
    # The two patterns with a comparison find the same
    @test run_8("let f = Checks.many_facts([[(:order, k, mod(k, 7)) for k in 1:20]; [(:stock, k, 1) for k in 1:5]])\nSet(a.fact for a in values(Checks.run_retiform(f, send_same).working_memory)) == Set(a.fact for a in values(Checks.run_retiform(f, send_compared).working_memory))\nend")
end

end

close_lesson()
