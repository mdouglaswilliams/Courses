# Opens a lesson in the browser. From this folder:
#
#     julia --project=. start.jl [lesson]
#
# lesson is the notebook to open (simulation/01-heads-in-a-row.jl without one). Press Ctrl+C here to end it.

using Pluto

lesson = get(ARGS, 1, joinpath("simulation", "01-heads-in-a-row.jl"))
isfile(lesson) || error("There is no lesson $lesson. Start this from the Courses folder.")

Pluto.run(notebook = lesson)
