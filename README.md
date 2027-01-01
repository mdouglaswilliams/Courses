# Three self-paced courses

Lessons for programmers, in any language, who want to learn how to simulate things and how to write rules. You don't need to know Julia, simulation or rule-based systems.

| Course | You learn to | Lessons |
|:--|:--|--:|
| **Simulation with EventLoom** | model queues, machines and people, and trust the results | 12 |
| **Rules with Retiform** | write programs as rules, and control and test them | 10 |
| **Why are software projects late?** | combine both in one model, and try out policies | 6 |

The first two don't depend on each other. The third says which of their lessons to do first. [outlines.md](outlines.md) lists every lesson.

All three courses are complete.

### Simulation with EventLoom

| Lesson | File | Web page |
|:--|:--|:--|
| 1. Just enough Julia: heads in a row | `simulation/01-heads-in-a-row.jl` | [read](https://mdouglaswilliams.github.io/Courses/01-heads-in-a-row.html) |
| 2. Time in steps: a falling and bouncing ball | `simulation/02-falling-ball.jl` | [read](https://mdouglaswilliams.github.io/Courses/02-falling-ball.html) |
| 3. A bank by hand, then in code | `simulation/03-bank-by-hand.jl` | [read](https://mdouglaswilliams.github.io/Courses/03-bank-by-hand.html) |
| 4. Inside an engine | `simulation/04-inside-an-engine.jl` | [read](https://mdouglaswilliams.github.io/Courses/04-inside-an-engine.html) |
| 5. Events, and the bug when two happen at once | `simulation/05-events-at-once.jl` | [read](https://mdouglaswilliams.github.io/Courses/05-events-at-once.html) |
| 6. Processes and resources | `simulation/06-processes-and-resources.jl` | [read](https://mdouglaswilliams.github.io/Courses/06-processes-and-resources.html) |
| 7. Random arrivals, and customers who give up | `simulation/07-random-arrivals.jl` | [read](https://mdouglaswilliams.github.io/Courses/07-random-arrivals.html) |
| 8. One run is not an answer | `simulation/08-one-run.jl` | [read](https://mdouglaswilliams.github.io/Courses/08-one-run.html) |
| 9. One queue or several? | `simulation/09-one-queue-or-several.jl` | [read](https://mdouglaswilliams.github.io/Courses/09-one-queue-or-several.html) |
| 10. Processes that talk to each other: a harbor | `simulation/10-harbor.jl` | [read](https://mdouglaswilliams.github.io/Courses/10-harbor.html) |
| 11. Continuous models: coffee, then a furnace | `simulation/11-coffee-and-furnace.jl` | [read](https://mdouglaswilliams.github.io/Courses/11-coffee-and-furnace.html) |
| 12. Project: airport security | `simulation/12-airport-security.jl` | [read](https://mdouglaswilliams.github.io/Courses/12-airport-security.html) |

### Rules with Retiform

| Lesson | File | Web page |
|:--|:--|:--|
| 1. Rules aren't `if` statements | `rules/01-rules-arent-ifs.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/01-rules-arent-ifs.html) |
| 2. Facts, patterns and first rules | `rules/02-facts-and-patterns.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/02-facts-and-patterns.html) |
| 3. Inside a small engine | `rules/03-small-engine.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/03-small-engine.html) |
| 4. "No", "any" and "all" | `rules/04-no-any-all.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/04-no-any-all.html) |
| 5. Taking control: the Towers of Hanoi | `rules/05-towers-of-hanoi.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/05-towers-of-hanoi.html) |
| 6. Which rule runs next? | `rules/06-which-rule-next.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/06-which-rule-next.html) |
| 7. Classes of facts | `rules/07-classes-of-facts.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/07-classes-of-facts.html) |
| 8. Why Rete is fast | `rules/08-why-rete-is-fast.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/08-why-rete-is-fast.html) |
| 9. Working backward from a question | `rules/09-working-backward.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/09-working-backward.html) |
| 10. Project: diagnose a reactor | `rules/10-reactor.jl` | [read](https://mdouglaswilliams.github.io/Courses/rules/10-reactor.html) |

### Why are software projects late?

| Lesson | File | Web page |
|:--|:--|:--|
| 1. Why are software projects late? | `notebook/teaching.jl` in SoftwareDevelopmentModel | [use](https://mdouglaswilliams.github.io/SoftwareDevelopmentModel.jl/): its sliders work in the browser |
| 2. Where the estimates come from | `projects/02-estimates.jl` | [read](https://mdouglaswilliams.github.io/Courses/projects/02-estimates.html) |
| 3. A project as a process | `projects/03-project-as-a-process.jl` | [read](https://mdouglaswilliams.github.io/Courses/projects/03-project-as-a-process.html) |
| 4. A staffing policy as rules | `projects/04-policy-as-rules.jl` | [read](https://mdouglaswilliams.github.io/Courses/projects/04-policy-as-rules.html) |
| 5. Joining the two engines | `projects/05-joining-the-engines.jl` | [read](https://mdouglaswilliams.github.io/Courses/projects/05-joining-the-engines.html) |
| 6. Project: change the policy, and find out whether it helps | `projects/06-change-the-policy.jl` | [read](https://mdouglaswilliams.github.io/Courses/projects/06-change-the-policy.html) |

## Start a lesson

A lesson takes about an hour. It is a notebook that opens in your browser. You change its code, and it tells you how you are doing.

1. Install Julia 1.11 or later from [julialang.org](https://julialang.org/downloads/).
2. Open a terminal in this folder, and install the packages. You do this once, and it takes a few minutes:

   ```
   julia --project=. -e "using Pkg; Pkg.instantiate()"
   ```

3. Open lesson 1 of the first course, or give the file of another one:

   ```
   julia --project=. start.jl
   julia --project=. start.jl simulation/03-bank-by-hand.jl
   julia --project=. start.jl rules/01-rules-arent-ifs.jl
   ```

Your browser opens by itself. The first time, the lesson takes a minute or so to be ready. Pluto, the program that shows it, saves your answers in the lesson's file as you go. To keep the original, copy the file first, in the same folder, and give its name: `julia --project=. start.jl simulation/my-copy.jl`.

To end, press Ctrl+C in the terminal.

`Manifest.toml` holds the exact versions of the packages, for Julia 1.13. With an earlier Julia, delete it before step 2.

## Only read

The [web pages](https://mdouglaswilliams.github.io/Courses/) in the tables need an internet connection, but no Julia. Their exercises and the controls marked “only in Pluto” don't work there, even if you have Julia, but you can open the solutions. The playbacks in lessons 2, 9, 11 and 12 of the first course and in lesson 5 of the second do work.

## For authors

| File | What it is |
|:--|:--|
| `simulation/03-bank-by-hand.jl` | a lesson |
| `simulation/03-checks.jl` | what checks its exercises, kept apart so that the lesson doesn't give the answers away |
| `simulation/09-playback.jl`, `09-playback.js` | what the playbacks in lesson 9 record and draw. Lessons 2, 11 and 12 have their own, and so has `rules/05` |
| `rules/` | the lessons of the second course and their checks, in the same way |
| `projects/` | the lessons of the third course and their checks. Its first lesson is the teaching notebook of SoftwareDevelopmentModel |
| `rules/watch.jl` | runs rules and lists the engine's steps, for the tables in those lessons |
| `playback.jl`, `playback.js` | the player that they share. The model runs first, so a playback works on the web page too |
| `tools.jl` | the boxes, hidden solutions and charts that all lessons share |
| `test/` | does each lesson untouched, with wrong answers, and with the solutions, and compares the numbers in the text with the model's |
| `export.jl` | writes the web page |
| `web/` | the web pages. GitHub publishes them when a push to `main` changes them. `index.html` is the front page, and is written by hand |

Lesson 7 of the second course needs `@class`, which came after Retiform 0.5.0. Until there is a newer release, `Manifest.toml` takes Retiform from a commit on GitHub (`1f705ec`). The third course needs SoftwareDevelopmentModel, which isn't a registered package, so it comes from GitHub as well (`40990a0`). `Project.toml` names both commits.

After a change, test the lesson, and then write its web page again. Without a number, all of the lessons are tested:

```
julia --project=. test/runtests.jl 03
julia --project=. test/runtests.jl rules/01
julia --project=. export.jl simulation/03-bank-by-hand.jl
```

## License

Released under the MIT License. See [LICENSE.md](LICENSE.md).

Some lessons adapt examples from [EventLoom](https://github.com/mdouglaswilliams/EventLoom.jl), [Retiform](https://github.com/mdouglaswilliams/Retiform.jl) and [SoftwareDevelopmentModel](https://github.com/mdouglaswilliams/SoftwareDevelopmentModel.jl), which have the same license. Their own license files name their authors.
