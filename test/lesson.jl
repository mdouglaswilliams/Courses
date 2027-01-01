# What the tests of all lessons share. A test opens its lesson, and does it as a learner would.

using Pluto
using Test

const session = Pluto.ServerSession()
session.options.server.disable_writing_notebook_files = true

function open_lesson(name; course = "simulation")
    global lesson = joinpath(@__DIR__, "..", course, name)
    global notebook = Pluto.SessionActions.open(session, lesson; run_async = false)
end

close_lesson() = Pluto.SessionActions.shutdown(session, notebook)

red_cells() = [first(cell.code, 80) for cell in notebook.cells if cell.errored]
find_cell(start) = only(cell for cell in notebook.cells if startswith(cell.code, start))
in_notebook(code) = Pluto.WorkspaceManager.eval_fetch_in_workspace((session, notebook), code)

"Change the code of a cell, and run what depends on it."
function type!(cell, code)
    cell.code = code
    Pluto.update_save_run!(session, notebook, [cell]; run_async = false)
end

"""
Move a control, and run what depends on it. `value` is what the browser sends, which for a slider
is the position, counted from 1.
"""
function set_control!(name, value)
    notebook.bonds[name] = Pluto.BondValue(value)
    Pluto.set_bond_values_reactive(; session, notebook, run_async = false,
                                   bound_sym_names = [name])
end

"The title of the box below an exercise, and all of its text."
function feedback(check)
    html = find_cell(check).output.body
    title = match(r"admonition-title\">([^<]*)<", html)[1]
    title, replace(html, r"<[^>]*>" => "", r"&#\d+;" => code -> string(Char(parse(Int, code[3:end-1]))))
end

test_untouched() = @testset "it opens with no red cells, and its file doesn't change" begin
    @test isempty(red_cells())
    text = replace(read(lesson, String), "\r\n" => "\n")
    @test sprint(Pluto.save_notebook, notebook) == text
end

"""
    test_exercises(exercises; not_yet = [])

Do each exercise with wrong answers and with its solution. An exercise has the start of its
cell, its check, the solution, and pairs of a wrong answer and a part of the hint that it should
get. `not_yet` has the checks that already say "Not yet" before the learner does anything.
"""
function test_exercises(exercises; not_yet = [])
    @testset "$check" for (start, check, solution, wrong) in exercises
        cell = find_cell(start)
        untouched = cell.code
        @test first(feedback(check)) == (check in not_yet ? "Not yet" : "Your turn")
        for (answer, hint) in wrong
            type!(cell, answer)
            title, text = feedback(check)
            @test title == "Not yet"
            @test occursin(hint, text)
            @test isempty(red_cells())
        end
        type!(cell, solution)
        @test first(feedback(check)) == "Correct"
        @test isempty(red_cells())
        # The lesson shows the solution that was tested
        @test any(c -> startswith(c.code, "solution(") && occursin(solution, c.code),
                  notebook.cells)
        type!(cell, untouched)
    end
end
