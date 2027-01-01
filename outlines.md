# Outlines of the three courses

Each lesson takes about an hour, and a project an hour or two. All three courses are written.

- [Course 1: Simulation with EventLoom](#course-1-simulation-with-eventloom) (12 lessons)
- [Course 2: Rules with Retiform](#course-2-rules-with-retiform) (10 lessons)
- [Course 3: Why are software projects late?](#course-3-why-are-software-projects-late) (6 lessons)

Courses 1 and 2 don't depend on each other. Course 3 uses both:

| Before course 3, lesson | Do these first |
|:--|:--|
| 1 and 2 | Nothing |
| 3, a project as a process | Course 1, lessons 1, 3, 6 and 10 |
| 4, a staffing policy as rules | Course 2, lessons 1, 2, 4 and 6 |
| 6, the project | Course 1, lesson 8 |

## What every lesson has

1. **A question** that the lesson answers, and what to do first.
2. **Short explanations**, each with something to run or change. New Julia is explained where it first appears.
3. **A prediction** before each important result.
4. **Three to five exercises** that check themselves. They answer "Your turn", "Not yet" with a hint, or "Correct". The solution stays hidden until it is asked for.
5. **Common mistakes**, shown and explained.
6. **A summary**, harder questions for those who want more, and what comes next.

The sources name the files that a lesson starts from. "2020" is the material of the Fall 2020 simulation course. Its programs are partly in Racket, and those need a Julia version first.

## Course 1: Simulation with EventLoom

**For** programmers who have never built a simulation. **Afterwards** they can build a model of a queueing system, check it, run it often enough to trust it, and use it to compare choices.

### 1. Just enough Julia: how many tosses to get *N* heads in a row? *(written)*
- **Goals:** write functions, loops and lists in Julia; estimate an average by repeating an experiment; see that estimates vary.
- **Exercises:** count the tosses of a known coin by hand; write the function that does it; average many tries; find how many tries bring the estimate ten times closer; find the exact answer, 2^(N+1) − 2.
- **Sources:** 2020 Lecture 1 and Exercise 1.

### 2. Time in steps: a falling and bouncing ball *(written)*
- **Goals:** simulate by moving the clock in small equal steps; see how the step size changes the answer; see why this wastes effort when little happens.
- **Exercises:** follow a falling ball by hand; write one step; find a step that is small enough; make the ball bounce; find a step that is too large.
- **Sources:** 2020 Lecture 2.

### 3. A bank by hand, then in code *(written)*
- **Goals:** work out a small queue by hand; measure its mean wait, average queue and utilization; model it with a process and a resource.
- **Exercises:** finish a timeline; measure the bank; do a second bank by hand; write its process; choose the number of tellers.
- **Sources:** 2020 Lecture 3; EventLoom `docs/src/background.md`.

### 4. Inside an engine *(written)*
- **Goals:** understand the clock, the list of future events and the main loop; see how a process stops and goes on; know what `work` and `@schedule` do.
- **Exercises:** put events in the order in which they run; write the main loop of a small engine; follow two tasks that switch to each other; write `work`; hand a teller to the next customer, so that the bank of lesson 3 gives the same numbers.
- **Sources:** EventLoom `docs/src/how-it-works.md`.

### 5. Events, and the bug when two happen at once *(written)*
- **Goals:** model a bank with events instead of processes; see why the order of events at the same time matters; compare both ways of writing a model.
- **Exercises:** write the arrival; write the leaving; find the bug, by putting the events of one minute in order; correct it; extend the bank written with processes, and compare that with events.
- **Sources:** 2020 Lecture 4; EventLoom `docs/src/manual/events.md`, `examples/Event-Based-Bank-Model.jl`.

### 6. Processes and resources *(written)*
- **Goals:** use several units, priorities and several resources; interrupt a process and let it go on; recognize processes that are stuck.
- **Exercises:** serve urgent patients first; give a job several units at once; interrupt a check-up for an emergency; make two processes wait for each other for ever, then repair them.
- **Sources:** EventLoom `docs/src/manual/processes.md`, `docs/src/manual/resources.md`.

### 7. Random arrivals, and customers who give up *(written)*
- **Goals:** draw arrival and service times from distributions; make arrivals follow the hour of the day; let customers leave when they have waited too long.
- **Exercises:** draw a random gap with the right mean; find the next arrival when each hour has its own mean; count the customers who are lost; find the cheapest number of tellers; let a teller work only at lunchtime.
- **Sources:** 2020 `arrivals.rkt`; EventLoom `docs/src/manual/resources.md`, "Giving up".

### 8. One run is not an answer *(written)*
- **Goals:** repeat a run with other random numbers; give a result with its uncertainty; leave out the time that a model needs to settle down.
- **Exercises:** work out a confidence interval; find the number of runs for a given margin; read the intervals of four comparisons; compare two banks with the same customers; leave out the warm-up.
- **Sources:** EventLoom `docs/src/manual/running.md`, `examples/Open-Loop-Bank-Model.jl`, `examples/Closed-Loop-Bank-Model.jl`.

### 9. One queue or several? *(written)*
- **Goals:** build two designs of the same bank; compare them fairly, with the same customers; separate the mean from the worst case.
- **Exercises:** let customers pick a teller at random, but the same one each time; let them join the shortest queue; let them change queues; count who was overtaken; say which design is best, and for whom.
- **Sources:** 2020 `exercise7a.rkt`, `exercise7b.rkt` and `exercise7c.rkt`.

### 10. Processes that talk to each other: a harbor *(written)*
- **Goals:** let one process change another's work; do it by interrupting, and then by sending messages; compare the two.
- **Exercises:** work out by hand when a ship finishes if a second one docks beside it; change a ship's cranes by interrupting it; write the harbor master's messages; check that both models agree; share any number of cranes, and find out what helps the harbor.
- **Sources:** EventLoom `examples/Harbor-Model.jl`, `examples/Harbor-Model-Messages.jl`, `docs/src/manual/messages.md`. The harbor is based on example 4 of Russell, *Building Simulation Models with SIMSCRIPT II.5*, 1999.

### 11. Continuous models: coffee, then a furnace *(written)*
- **Goals:** describe a quantity that changes all the time; stop when it reaches a value; combine it with queues and arrivals.
- **Exercises:** predict when coffee is cool enough to drink; write how fast it cools; compare with the formula; add milk early or late; heat an ingot, and find out whether the furnace needs another pit or a stronger burner.
- **Sources:** EventLoom `docs/src/manual/continuous.md`, `examples/Ingot-Furnace-Model.jl`, `examples/Ingot-Furnace-Model-3.jl`.

### 12. Project: airport security *(written)*
- **Goals:** build a model from a description; check it with a small case; answer a question with it, and say how sure the answer is.
- **Exercises:** the project in five steps, each with its own check: a small case by hand, the passenger in code, what to measure, the cheapest plan that is good enough, and how sure the answer is.
- **Sources:** 2020 final review questions.

## Course 2: Rules with Retiform

**For** programmers who have never used a rule-based system. **Afterwards** they can write a set of rules, control the order in which they run, explain a conclusion, and find rules that can never run.

### 1. Rules aren't `if` statements *(written)*
- **Goals:** see what changes when the program doesn't decide what happens next; tell facts, rules and the engine apart; read just enough Julia.
- **Exercises:** find a family's ancestors by hand, one rule at a time; repair a version with `if` statements that depends on the order of the facts; write the second rule; predict what follows from a new fact; add a rule for adoptions without touching the others.
- **Sources:** Retiform `docs/src/background.md`.

### 2. Facts, patterns and first rules *(written)*
- **Goals:** state facts; match them with patterns and variables; add, change and remove facts; read a trace.
- **Exercises:** find the facts that a pattern matches; order what is running low; join an order and its supplier through a shared variable; predict which rules run, and in which order; stop a rule that runs for ever.
- **Sources:** Retiform `docs/src/tutorial.md`.

### 3. Inside a small engine *(written)*
- **Goals:** understand matching, choosing and running; see why the same rule doesn't run twice for the same facts.
- **Exercises:** match a pattern by hand; write the matching of one pattern; fill in the fact that a rule adds; make the engine remember what has run, and compare it with Retiform on the ancestors; count how often it matches a pattern with a fact.
- **Sources:** Retiform `docs/src/simple_inference.md`, `docs/src/simple_inference.jl`.

### 4. "No", "any" and "all" *(written)*
- **Goals:** write rules about what is missing, and about every fact of a kind; know what they mean when there are no facts at all.
- **Exercises:** order only what isn't on its way yet; find the item with the highest count; find finished projects; predict `no`, `any` and `all` when there are no facts; repair a rule that runs too early.
- **Sources:** Retiform `docs/src/language.md`.

### 5. Taking control: the Towers of Hanoi *(written)*
- **Goals:** use facts as goals; let rules make smaller goals; stop when the problem is solved.
- **Exercises:** solve three rings by hand; follow the goals of the first move; write the rule that reaches a goal; make the target a fact, so that the tower can go to any peg; find the pattern in the number of moves.
- **Sources:** Retiform `examples/Towers.jl`.

### 6. Which rule runs next? *(written)*
- **Goals:** see that several rules can be ready at once; choose with priorities and strategies; know when to write a more exact rule instead.
- **Exercises:** say which rules of Fizz Buzz are ready; predict the order in which `:breadth` visits a tree of folders; count what `:complexity` counts, and see it fail; repair the game with priorities, and then without them.
- **Sources:** Retiform `examples/Fizzbuzz.jl`; `docs/src/language.md`, "The agenda".

### 7. Classes of facts *(written)*
- **Goals:** say that one kind of fact is also another; write one rule instead of several; give values names, so that a rule fits kinds with different values.
- **Exercises:** say which patterns a fact matches; shorten the ancestor rules with classes; add a kind of parent without a new rule; write one rule for all items of a shop; repair a general rule that also runs for a special kind.
- **Sources:** Retiform `examples/AncestorsClasses.jl`; `docs/src/language.md`, "Classes", "Fields" and "Templates". It needs a Retiform newer than 0.5.0.

### 8. Why Rete is fast *(written)*
- **Goals:** see what an engine repeats needlessly; read a rule network; measure instead of guessing.
- **Exercises:** say how much work a new fact makes, with a memory and without; write the join of two bindings; find the part of a network that three rules share; write a fair clock; repair a slow order of patterns.
- **Sources:** Retiform `docs/src/network.md`, `benchmark/`.

### 9. Working backward from a question *(written)*
- **Goals:** tell reasoning forward from reasoning backward; write backward rules; choose between the two.
- **Exercises:** follow a question back to the facts by hand; write a backward rule; write one that asks itself, with its patterns in a good order; compare the work forward and backward; choose between the two for four programs.
- **Sources:** Retiform `examples/Simple_Goal_Test.jl`; `docs/src/language.md`, "Backward rules".

### 10. Project: diagnose a reactor, and find the rules that can never run *(written)*
- **Goals:** read a larger set of rules; explain a diagnosis; test rules, and not only their results.
- **Exercises:** diagnose an accident by hand; explain another diagnosis to an inspector; write cases that make as many rules run as possible; find out why two never run, and which one is waiting for the other; repair the broken one. Then the lesson compares all 4,374 cases before and after the repair.
- **Sources:** Retiform `examples/ReactorFields.jl`, where `rule_4` and `rule_7` never run.

The reactor rules come from a teaching example of the 1980s, and the lesson says that they aren't for real use.

## Course 3: Why are software projects late?

**For** programmers and managers who know that projects are late, and want to see why. **Afterwards** they can explain several causes of delay, read and change a model that combines both engines, and test a change of policy fairly.

### 1. Why are software projects late? *(written)*
- **Goals:** see how a project can be late although nobody is missing; see two projects compete for the same people; see what chance and a few enormous projects do to a whole organization.
- **Exercises:** the six short lessons of the teaching notebook of SoftwareDevelopmentModel. They have controls to move, and questions with hidden answers. They don't need any programming, and don't check themselves.
- **Where:** [in the browser](https://mdouglaswilliams.github.io/SoftwareDevelopmentModel.jl/), or SoftwareDevelopmentModel `notebook/teaching.jl`. The course uses it as it is.

### 2. Where the estimates come from, and how far to trust them *(written)*
- **Goals:** know the COCOMO formulas behind the model; say how wrong an estimate can be, and improve it with one's own data; tell what a model assumes from what it shows.
- **Exercises:** write the two formulas; double the size of a project; give a range instead of a number; correct the formula with five finished projects; tell what was assumed from what was shown.
- **Sources:** SoftwareDevelopmentModel `src/project.jl`; Boehm's book of 1981, and his article of 1984; Fairley's book of 1985, from which the model took the formulas.

### 3. A project as a process *(written)*
- **Goals:** describe a project as a process that asks for staff and waits for an answer; work out what is left when the staff changes; compare it with the model; say when more people make a project later.
- **Exercises:** find the staff that the planning asks for; work out by hand when an activity ends if staff leaves halfway; write one activity; write what a project asks an area for; let newcomers learn.
- **Sources:** SoftwareDevelopmentModel `src/development.jl`; Brooks, *The Mythical Man-Month*, 1975.

### 4. A staffing policy as rules *(written)*
- **Goals:** read a policy as rules; follow one request through them; find the cases that it doesn't decide; test rules without a simulation.
- **Exercises:** predict who gets staff, and who loses it; write the rule that gives staff back; find what happens to two projects that are equally critical; write down what the policy promises.
- **Sources:** SoftwareDevelopmentModel `src/management.jl`.

### 5. Joining the two engines *(written)*
- **Goals:** see when the simulation asks the rules, and what goes back; see why time mustn't pass while the rules run.
- **Exercises:** put the steps of one request in order; find whose staff has changed; ask the rules of an area; tell the projects; find where time may pass, and where it may not.
- **Sources:** SoftwareDevelopmentModel `src/management.jl`.

### 6. Project: change the policy, and find out whether it helps *(written)*
- **Goals:** turn an idea into a change of the rules; compare it fairly with the old policy; report what it doesn't show.
- **Exercises:** the project in five steps, each with its own check: try the idea by hand, change one rule, compare it over 200 companies, tell *no difference* from *I can't tell*, and choose three sentences for the head of a company.
- **Sources:** SoftwareDevelopmentModel `src/management.jl`; lesson 5 for the company, and course 1, lesson 8, for the intervals.
