# Course 2, lesson 7, classes of facts

cell_7(name, body; last = "rules") = "$name = let\n\trules = Ruleset()\n$(join("\t$l\n" for l in split(body, '\n')))\t$last\nend;"
rule_7(name, patterns, action; priority = "") = "@rule ($name, rules$priority) begin\n" * join("\t$p\n" for p in patterns) * "=>\n\t$action\nend"

const CLASSES_7 = "@class rules parent (ancestor)\n@class rules mother (parent)\n@class rules father (parent)\n"
const STEP_7 = ["parent(_person, _parent)", "ancestor(_parent, _ancestor)"]
const ADD_7 = "@posit ancestor(_person, _ancestor)"
find_7(patterns = STEP_7, action = ADD_7; name = "find_ancestor") = rule_7(name, patterns, action)
family_7(classes, rules...; kw...) = cell_7("my_ancestors", classes * join(rules, "\n"); kw...)
insure_7(pattern, action = "@posit insure(_title)") = cell_7("my_insurance", rule_7("insure", [pattern], action))
const KINDS_7 = "@class rules book (item)\n@class rules game (item)\n@class rules ebook (book)\n"
const FREE_7 = rule_7("no_postage", ["ebook(title=_title)"], "@posit postage(_title, 0)")
post_7(patterns...; kw...) = rule_7("postage", patterns, "@posit postage(_title, 3)"; kw...)
postage_7(classes, rules...) = cell_7("my_postage", classes * join(rules, "\n"))

# The start of the cell, the check, the solution, what the lesson shows of it, and wrong answers with a part of their hints
const EXERCISES_7 = [
    ("my_matches", "check_matches(", "my_matches = [:mother, :parent, :ancestor]", "my_matches = [:mother, :parent, :ancestor]",
     ["my_matches = [:mother, :father, :parent, :ancestor]" => "beside mother", "my_matches = [:parent, :ancestor]" => "own kind, too", "my_matches = [:mother, :ancestor]" => "goes through parent",
      "my_matches = [:mother, :parent]" => "What is a parent", "my_matches = [\"mother\"]" => "with a colon", "my_matches = [:aunt]" => "one of the four", "my_matches = :mother" => "Write a list"]),
    ("my_ancestors", "check_ancestors(", family_7(CLASSES_7, find_7()), CLASSES_7 * find_7(),
     [family_7(CLASSES_7) => "on to the next generation", family_7("", find_7()) => "know yet what a parent is",
      family_7(CLASSES_7, find_7(), find_7(["parent(_person, _ancestor)"]; name = "first")) => "One rule is enough",
      family_7("@class rules ancestor (parent)\n@class rules mother (parent)\n@class rules father (parent)\n", find_7()) => "says that each ancestor is a parent",
      family_7(replace(CLASSES_7, "mother (parent)" => "mother (ancestor)"), find_7()) => "should both be a parent", family_7(replace(CLASSES_7, "parent (ancestor)" => "parent (person)"), find_7()) => "should be an ancestor",
      family_7(CLASSES_7, find_7(STEP_7, "@posit parent(_person, _ancestor)")) => "only an ancestor", family_7(CLASSES_7, find_7(["parent(_person, _parent)", "ancestor(_other, _ancestor)"])) => "has to be the same",
      family_7(CLASSES_7, find_7(["parent(_person, _parent)", "father(_parent, _ancestor)"])) => "doesn't find that", family_7(CLASSES_7, find_7(STEP_7, "oops(_person)")) => "stopped with an error",
      family_7(CLASSES_7, find_7(); last = "nothing") => "should be rules"]),
    ("my_adoption", "check_adoption(", cell_7("my_adoption", "@class rules adopter (parent)"), "@class rules adopter (parent)",
     [cell_7("my_adoption", "@class rules adopter (ancestor)") => "go on from there", cell_7("my_adoption", "@class rules adopter (mother)") => "each adopter is a mother", cell_7("my_adoption", "@class rules parent (adopter)") => "should be about adopter",
      cell_7("my_adoption", "@class rules adopter (person)") => "count as", cell_7("my_adoption", rule_7("adopters", ["adopter(_a, _b)"], "@posit parent(_a, _b)")) => "without a new rule", cell_7("my_adoption", ""; last = "7") => "should be rules"]),
    ("my_insurance", "check_insurance(", insure_7("item(title=_title, price=_price > 50)"), "item(title=_title, price=_price > 50)\n=>\n\t@posit insure(_title)",
     [insure_7("item(_title, _price > 50)") => "name the fields", insure_7("item(title=_title, prize=_price > 50)") => "are the names right", insure_7("item(title=_title, price=_price)") => "Where is the constraint",
      insure_7("item(title=_title, price=_price >= 50)") => "exactly 50", insure_7("item(title=_title, price=_price < 50)") => "insures a game for 5", insure_7("book(title=_title, price=_price > 50)") => "misses a game",
      insure_7("item(title=_title, price=_price > 50, pages=_)") => "misses a game", insure_7("item(title=_title, price=_price > 50)", "@posit insure(_price)") => "have the title", insure_7("item(title=_title, price=_price > 50)", "@posit insure(title=_title)") => "only the title",
      insure_7("item(title=_title, price=_price > 50)", "oops()") => "stopped with an error"]),
    ("my_postage", "check_postage(", postage_7("@class rules book (item, parcel)\n@class rules game (item, parcel)\n@class rules ebook (item)\n", post_7("parcel(title=_title)"), FREE_7), "@class rules game (item, parcel)",
     [postage_7(KINDS_7, post_7("item(title=_title)"), rule_7("no_postage", ["ebook(title=_title)"], "@posit postage(_title, 0)"; priority = ", priority = 10")) => "A priority says who goes first",
      postage_7(KINDS_7, post_7("item(title=_title)")) => "should be 0, and your rules say 3", postage_7(KINDS_7, post_7("book(title=_title)"), FREE_7) => "A game has no postage", postage_7(KINDS_7, FREE_7) => "A book has no postage",
      postage_7(replace(KINDS_7, "ebook (book)" => "ebook (item)"), post_7("item(title=_title)", "no(ebook(title=_))"), FREE_7) => "A book has no postage", postage_7(KINDS_7) => "The rules are gone"]),
]

shown_7(start) = replace(replace(string(find_cell(start).output.body), r"<[^>]*>" => " ", r"&#\d+;" => c -> string(Char(parse(Int, c[3:end-1]))), "&gt;" => ">", "&lt;" => "<", "\u00a0" => " "), r"\s+" => " ")
run_7(code) = in_notebook(Meta.parse(code))
codes_7() = join((c.code for c in notebook.cells), "\n")

open_lesson("07-classes-of-facts.jl"; course = "rules")

@testset "Course 2, lesson 7, classes of facts" begin

test_untouched()

@testset "$check" for (start, check, solution, in_text, wrong) in EXERCISES_7
    cell = find_cell(start)
    untouched = cell.code
    @test first(feedback(check)) == "Your turn"
    for (answer, hint) in wrong
        type!(cell, answer)
        title, text = feedback(check)
        (title == "Not yet" && occursin(hint, text)) || println("expected ", hint, ": ", title, " ", text)
        @test title == "Not yet"
        @test occursin(hint, text)
        @test isempty(red_cells())
    end
    type!(cell, "$start = nothing")          # what shows the learner's rules doesn't turn red
    @test isempty(red_cells())
    type!(cell, solution)
    title, text = feedback(check)
    title == "Correct" || println(text)
    @test title == "Correct"
    @test isempty(red_cells())
    @test any(c -> startswith(c.code, "solution(") && occursin(in_text, c.code), notebook.cells)
    start == "my_adoption" && @test occursin("Ann, Ben, Carl, Clara, David, Emma, Fay and Gus.", shown_7("show_zoe("))
    start == "my_insurance" && @test occursin("insure(atlas) and insure(chess)", shown_7("show_found(:insure, shop, kinds, my_insurance)"))
    start == "my_postage" && @test occursin("postage(atlas, 3) , postage(chess, 3) , postage(manual, 0) and postage(poems, 3)", shown_7("show_found(:postage, shop, my_postage)"))
    type!(cell, untouched)
end

@testset "the other ways are right, too" begin
    for (start, check, answer) in [
            ("my_postage", "check_postage(", postage_7(KINDS_7, post_7("item(title=_title)", "no(ebook(title=_title))"), FREE_7)),
            ("my_ancestors", "check_ancestors(", family_7(CLASSES_7, find_7(reverse(STEP_7)))),
            ("my_ancestors", "check_ancestors(", family_7(CLASSES_7, find_7(["ancestor(_person, _parent)", "ancestor(_parent, _ancestor)"])))]
        cell = find_cell(start)
        untouched = cell.code
        type!(cell, answer)
        @test first(feedback(check)) == "Correct"
        type!(cell, untouched)
    end
    @test occursin("no(ebook(title=_title))", codes_7())
end

@testset "the text is right" begin
    # Without classes, two rules for each kind give the same ancestors as one rule with them
    body = match(r"two rules for mothers:\n\n```julia\n(.*?)```"s, codes_7())[1]
    fathers = replace(body, "mother" => "father")
    pairs(rules) = run_7("Set(f.arguments for f in run_rules(people, $rules).facts)")
    four = pairs("let\nrules = Ruleset()\n$body\n$fathers\nrules\nend")
    @test four == pairs("family") && length(four) == 14
    @test run_7("length(run_rules(people, family).steps)") == 7
    @test run_7("count(f -> f.predicate === :parent, run_rules(people, family).facts)") == 0
    @test occursin("oldest(carl) , oldest(fay) and oldest(gus)", shown_7("show_found(:oldest"))
    # A parent isn't a mother
    @test run_7("isempty(run_rules(facts_only((:parent, :emma, :clara)), family, let\nrules = Ruleset()\n@rule (r, rules) begin\nmother(_x, _y)\n=>\n@posit hit(_x)\nend\nrules\nend).steps)")
    sale = shown_7("show_change(shop, kinds, chess_sale, sale)")
    @test occursin("It removes sale(chess) and game(players=2, price=80, title=chess)", sale) && occursin("It adds game(players=2, price=75, title=chess)", sale)
    postage = shown_7("show_steps(shop, kinds, postage)")
    @test occursin("postage(manual, 0)", postage) && occursin("postage(manual, 3)", postage)
    # The mistakes
    @test occursin("No fact found(…)", shown_7("show_found(:found"))
    @test run_7("count(f -> f.predicate === :found, run_rules(people, family, find_parents).facts)") == 7
    @test occursin("No fact invite(…)", shown_7("show_found(:invite"))
    @test occursin("No fact insure(…)", shown_7("show_found(:insure, shop, kinds, misspelled)"))
    @test occursin("has the field prize, which the template item(title, price) does not have", shown_7("show_error("))
    # What the text shows is what the lesson runs
    text = replace(codes_7(), "\t" => "")
    for name in ("people", "shop", "kinds", "sale", "postage", "women", "misspelled", "templates", "find_parents", "oldest", "wrong_way")
        cell = only(c.code for c in notebook.cells if occursin(Regex("(?m)^$name = let"), c.code))
        for part in split(replace(match(r"rules = Ruleset\(\)\n(.*)\trules\nend"s, cell)[1], "\t" => ""), r"(?<=\nend)\n|\n(?=@)"; keepempty = false)
            @test count(strip(part), text) >= 2
        end
    end
end

@testset "if you want more" begin
    @test run_7("Set(f.arguments for f in run_rules(shop, kinds, let\nrules = Ruleset()\n@rule (r, rules) begin\n_item = item(title=_title)\n=>\n@posit kind(_title, \$(_item.fact.predicate))\nend\nrules\nend).facts if f.predicate === :kind)") ==
          Set([(:atlas, :book), (:poems, :book), (:chess, :game), (:manual, :ebook)])
    men = "let\nrules = Ruleset()\n@class rules father (parent, man)\n@rule (r, rules) begin\nman(_, _name)\n=>\n@posit hit(_name)\nend\nrules\nend"
    @test run_7("Set(only(f.arguments) for f in run_rules(people, $men).facts if f.predicate === :hit)") == Set([:david, :carl, :ben, :gus])
    books = "let\nrules = Ruleset()\n@template rules book(title, price, pages=nothing)\nrules.facts |> f -> append!(f, [Fact(:book, (title = :a, FIELD = 3))])\nrules\nend"
    @test run_7("only(run_rules($(replace(books, "FIELD" => "price"))).facts).arguments.pages") === nothing
    @test_throws Exception run_7("run_rules($(replace(books, "FIELD" => "prize")))")
end

end

close_lesson()
