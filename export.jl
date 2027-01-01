# Runs a lesson, and writes it as a web page to read without Julia. Its controls and exercises
# don't work there, and the page says so: at the top, and beside each control. Playbacks do work.
# From this folder:
#
#     julia --project=. export.jl [lesson [page]]
#
# lesson is the notebook (simulation/01-heads-in-a-row.jl), and page the file to write (the same
# name, in the folder web, or in web/rules for the second course and web/projects for the third).

using Pluto

"What the page says at its top, and how it marks the controls. `playbacks` is how many the lesson has."
notice(playbacks) = """
<style>
#read-only { max-width: 700px; margin: 1.5rem auto 0; padding: .8rem 1rem; border-radius: 8px;
    box-sizing: border-box; width: calc(100% - 2rem); font: 16px/1.45 system-ui, sans-serif;
    background: #e7eef7; color: #16324f; }
bond, .edit_or_run { pointer-events: none; }
bond { opacity: .5; }
/* One note for each line with controls, or for a control that stands alone */
p:has(> bond)::after, :not(p) > bond::after { content: "only in Pluto"; display: inline-block; margin-left: .6em;
    padding: .05em .5em; border: 1px solid currentColor; border-radius: 6px; opacity: .8;
    font: 13px/1.5 system-ui, sans-serif; white-space: nowrap; }
:not(p) > bond::after { opacity: 1; }
.edit_or_run { display: none !important; }
</style>
<p id="read-only"><strong>This is a copy for reading.</strong> Even with Julia
installed, the controls marked “only in Pluto” and the exercises don't work on this page. To use them,
open the lesson in Pluto, as the README of the courses explains. Here, you can do the exercises on paper
and open the solutions.$(playbacks == 0 ? "" : playbacks == 1 ?
" The playback works here too: press Play." : " The playbacks work here too: press Play.")</p>
"""

lesson = get(ARGS, 1, joinpath(@__DIR__, "simulation", "01-heads-in-a-row.jl"))
name = first(splitext(basename(lesson)))
course = basename(dirname(abspath(lesson)))
folder = course == "simulation" ? "web" : joinpath("web", course)
page = get(ARGS, 2, joinpath(@__DIR__, folder, "$name.html"))

session = Pluto.ServerSession()
session.options.server.disable_writing_notebook_files = true
notebook = Pluto.SessionActions.open(session, lesson; run_async = false)
try
    for cell in notebook.cells
        cell.errored && error("a cell of the lesson failed: $(first(cell.code, 80))")
    end
    playbacks = count(cell -> startswith(cell.code, "playback("), notebook.cells)
    # The page doesn't need to say which folder the lesson was in
    notebook.path = basename(lesson)
    # Nor where Pluto is on this computer, which it notes with everything that a cell prints
    for cell in notebook.cells, log in cell.logs
        log["file"] = basename(log["file"])
    end
    # The data in the page is encoded, so look at it here
    data = String(Pluto.pack(Pluto.notebook_to_js(notebook)))
    any(path -> occursin(path, data), (homedir(), replace(homedir(), '\\' => '/'))) &&
        error("the page would show a path in $(homedir())")
    html = Pluto.generate_html(notebook; binder_url_js = "undefined")
    start = match(r"<body[^>]*>", html)
    isnothing(start) && error("Pluto's page has no <body>")
    split_at = start.offset + ncodeunits(start.match)
    mkpath(dirname(page))
    write(page, SubString(html, 1, prevind(html, split_at)), notice(playbacks), SubString(html, split_at))
finally
    Pluto.SessionActions.shutdown(session, notebook)
end
println("Wrote $page")
