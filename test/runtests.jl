# Tests of the lessons. They do each one as a learner would: untouched, with wrong answers, and
# with the solutions. From the courses' folder:
#
#     julia --project=. test/runtests.jl [lesson ...]
#
# lesson is the start of a lesson's file name, such as 03 for lesson 3 of the first course, or rules/01 for
# lesson 1 of the second, or projects/02 for lesson 2 of the third. Without one, all of them are tested.

include("lesson.jl")

lessons(folder) = filter(contains(r"^\d\d-.*\.jl$"), readdir(joinpath(@__DIR__, folder)))

for file in [lessons("."); "rules/" .* lessons("rules"); "projects/" .* lessons("projects")]
    (isempty(ARGS) || any(start -> startswith(file, start), ARGS)) && include(file)
end
