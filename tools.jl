"""
What all of the lessons share: the messages that answer an exercise, and the charts. A lesson
includes this file, so it isn't a package.
"""
module Tools

using Markdown

export unanswered, not_yet, correct, solution, timeline_chart, spread_chart,
       histogram_chart, line_chart, dots_chart, interval_chart, tree_chart

# Answers to exercises

message(category, title, text) =
    Markdown.MD(Markdown.Admonition(category, title, Markdown.parse(text).content))

"The learner hasn't answered yet."
unanswered(text = "Replace `missing` with your answer.") = message("note", "Your turn", text)

"The answer isn't right. `text` says what to look at, without giving the answer away."
not_yet(text) = message("warning", "Not yet", text)

"The answer is right."
correct(text) = message("hint", "Correct", text)

"A block that the reader opens. `body` is anything that Pluto can show."
struct Hidden
    summary::String
    body::Any
end

solution(body; summary = "Show the solution") = Hidden(summary, body)

function Base.show(io::IO, mime::MIME"text/html", hidden::Hidden)
    print(io, "<details><summary>", escape(hidden.summary), "</summary>")
    show(io, mime, hidden.body)
    print(io, "</details>")
end

escape(text) = replace(string(text), "&" => "&amp;", "<" => "&lt;", ">" => "&gt;",
                       "\"" => "&quot;")

# Charts

"Text without needless decimals: 5, not 5.0."
plain(x::Real) = isinteger(x) ? string(Int(x)) : string(round(x; digits = 2))

"""
    timeline_chart(arrivals, starts, minutes; title = "", letter = "C", who = "customer")

Draw a row for each customer: a dashed line while they wait, and a bar while they are served.
A customer whose start is `missing` has only a dot where they arrive. `letter` goes in front of the
numbers of the rows, and `who` says what they are.
"""
function timeline_chart(arrivals, starts, minutes; title = "", letter = "C", who = "customer")
    left, right, top, row = 40, 14, 14, 30
    width = 700
    ends = [coalesce(s + m, a) for (a, s, m) in zip(arrivals, starts, minutes)]
    last_minute = max(ceil(Int, maximum(ends)), 1)
    x(t) = round(left + (width - left - right) * t / last_minute; digits = 1)
    bottom = top + row * length(arrivals)
    step = last_minute <= 20 ? 1 : 5
    io = IOBuffer()
    # On a phone the chart scrolls sideways, as its text would be too small to read otherwise
    print(io, """<figure style="margin:0"><div style="overflow-x:auto"><svg viewBox="0 0 $width $(bottom + 42)" role="img" """,
          """aria-label="$(escape(describe(arrivals, starts, minutes, uppercasefirst(who))))" """,
          """style="width:100%;min-width:600px;height:auto;font:13px system-ui,sans-serif" fill="currentColor">""")
    for t in 0:step:last_minute
        print(io, """<line x1="$(x(t))" x2="$(x(t))" y1="$top" y2="$bottom" """,
              """stroke="currentColor" stroke-opacity=".15"/>""",
              """<text x="$(x(t))" y="$(bottom + 17)" text-anchor="middle">$t</text>""")
    end
    print(io, """<text x="$((left + width - right) / 2)" y="$(bottom + 36)" """,
          """text-anchor="middle">Minutes</text>""")
    for (i, (a, s, m)) in enumerate(zip(arrivals, starts, minutes))
        y = top + row * (i - 0.5)
        print(io, """<text x="$(left - 12)" y="$(y + 4)" text-anchor="end">$letter$i</text>""")
        if !ismissing(s)
            s > a && print(io, """<line x1="$(x(a))" x2="$(x(s))" y1="$y" y2="$y" """,
                           """stroke="#d9730d" stroke-width="3" stroke-dasharray="6 4"/>""")
            print(io, """<rect x="$(x(s))" y="$(y - 9)" width="$(round(x(s + m) - x(s); digits = 1))" """,
                  """height="18" rx="3" fill="#2f6fb5"/>""")
        end
        print(io, """<circle cx="$(x(a))" cy="$y" r="4.5" fill="#d9730d"/>""")
    end
    print(io, "</svg></div><figcaption>",
          isempty(title) ? "" : "<strong>$(escape(title))</strong> ",
          "The dot is when the $who arrives, the dashed line is waiting, and the bar is ",
          "being served.</figcaption></figure>")
    HTML(String(take!(io)))
end

"The chart in words, for people who can't see it."
describe(arrivals, starts, minutes, who) =
    join((ismissing(s) ? "$who $i arrives at $(plain(a))." :
          "$who $i arrives at $(plain(a)), starts at $(plain(s)) and leaves at $(plain(s + m))."
          for (i, (a, s, m)) in enumerate(zip(arrivals, starts, minutes))), " ")

"A whole number with commas: 10,000."
commas(n::Integer) = replace(string(n), r"(?<=\d)(?=(\d{3})+$)" => ",")

"The start of a chart. On a phone it scrolls sideways, as its text would be too small otherwise."
open_chart(width, height, words) =
    """<figure style="margin:0"><div style="overflow-x:auto"><svg viewBox="0 0 $width $height" role="img" """ *
    """aria-label="$(escape(words))" style="width:100%;min-width:600px;height:auto;""" *
    """font:13px system-ui,sans-serif" fill="currentColor">"""

"A round step that divides 0 to `top` into at most `parts` parts."
function tick_step(top, parts)
    size = 10.0^floor(log10(top / parts))
    first(size * k for k in (1, 2, 5, 10) if size * k * parts >= top * (1 - 1e-9))
end

"""
    spread_chart(estimates, target)

Draw a row of dots for each pair `tries => list of estimates`, and a line at the `target`.
"""
function spread_chart(estimates, target)
    left, right, top, row, width = 100, 120, 30, 38, 700
    low = min(0.0, minimum(minimum(list) for (_, list) in estimates))
    high = max(2.0 * target, maximum(maximum(list) for (_, list) in estimates))
    x(v) = round(left + (width - left - right) * (v - low) / (high - low); digits = 1)
    bottom = top + row * length(estimates)
    words = join(("With $(commas(tries)) tries, the estimates go from $(plain(minimum(list))) to $(plain(maximum(list)))."
                  for (tries, list) in estimates), " ")
    io = IOBuffer()
    print(io, open_chart(width, bottom + 42, words))
    for v in 0:tick_step(high, 10):high
        print(io, """<line x1="$(x(v))" x2="$(x(v))" y1="$top" y2="$bottom" stroke="currentColor" stroke-opacity=".15"/>""",
              """<text x="$(x(v))" y="$(bottom + 17)" text-anchor="middle">$(plain(v))</text>""")
    end
    print(io, """<text x="$((left + width - right) / 2)" y="$(bottom + 36)" text-anchor="middle">Average number of tosses</text>""")
    for (i, (tries, list)) in enumerate(estimates)
        y = top + row * (i - 0.5)
        print(io, """<text x="$(left - 14)" y="$(y + 4)" text-anchor="end">$(commas(tries)) tries</text>""",
              """<text x="$(width - right + 14)" y="$(y + 4)">$(plain(minimum(list))) to $(plain(maximum(list)))</text>""")
        for v in list
            print(io, """<circle cx="$(x(v))" cy="$y" r="5" fill="#2f6fb5" fill-opacity=".45">""",
                  "<title>$(commas(tries)) tries: $(plain(v))</title></circle>")
        end
    end
    print(io, """<line x1="$(x(target))" x2="$(x(target))" y1="$(top - 6)" y2="$bottom" stroke="currentColor" stroke-width="1.5" stroke-dasharray="6 4"/>""",
          """<text x="$(x(target))" y="$(top - 12)" text-anchor="middle">right answer $(plain(target))</text>""",
          "</svg></div><figcaption>Each dot is one estimate. There are $(length(last(first(estimates)))) in each row, and the numbers on the right are the lowest and the highest.</figcaption></figure>")
    HTML(String(take!(io)))
end

"""
    histogram_chart(values)

Draw how often each whole number comes up, as a share of all of the `values`, with a line at
their average. The longest 1% are left out, and the caption says so.
"""
function histogram_chart(values)
    left, right, top, bottom, width = 48, 20, 30, 240, 700
    total = length(values)
    average = sum(values) / total
    low = minimum(values)
    cut = sort(values)[ceil(Int, 0.99 * total)]
    # At most 60 bars
    size = cld(cut - low + 1, 60)
    bars = cld(cut - low + 1, size)
    counts = zeros(Int, bars)
    for v in values
        bar = fld(v - low, size) + 1
        bar <= bars && (counts[bar] += 1)
    end
    high = 100 * maximum(counts) / total
    slot = (width - left - right) / bars
    x(v) = round(left + slot * (v - low) / size; digits = 1)
    y(percent) = round(bottom - (bottom - top) * percent / high; digits = 1)
    name(i) = size == 1 ? "$(low + i - 1)" : "$(low + (i - 1) * size) to $(low + i * size - 1)"
    percent(count) = plain(round(100 * count / total; digits = 1))
    most = argmax(counts)
    words = "The most common number of tosses is $(name(most)), in $(percent(counts[most]))% of the tries. The average is $(plain(average))."
    io = IOBuffer()
    print(io, open_chart(width, bottom + 42, words))
    for p in 0:tick_step(high, 5):high
        print(io, """<line x1="$left" x2="$(width - right)" y1="$(y(p))" y2="$(y(p))" stroke="currentColor" stroke-opacity=".15"/>""",
              """<text x="$(left - 8)" y="$(y(p) + 4)" text-anchor="end">$(plain(p))%</text>""")
    end
    thick = min(24, max(slot - 2, 1))
    for (i, count) in enumerate(counts)
        middle = left + slot * (i - 0.5)
        print(io, """<rect x="$(round(middle - thick / 2; digits = 1))" y="$(y(100 * count / total))" width="$(round(thick; digits = 1))" """,
              """height="$(round(bottom - y(100 * count / total); digits = 1))" fill="#2f6fb5">""",
              "<title>$(name(i)) tosses: $(percent(count))% of the tries</title></rect>")
    end
    step = max(1, round(Int, tick_step(cut - low + 1, 10)))
    for v in low:cut
        # The middle of the bar that has it
        v % step == 0 && (v - low) % size == 0 &&
            print(io, """<text x="$(round(x(v) + slot / 2; digits = 1))" y="$(bottom + 17)" text-anchor="middle">$v</text>""")
    end
    line = round(x(average) + slot / 2; digits = 1)
    print(io, """<text x="$((left + width - right) / 2)" y="$(bottom + 36)" text-anchor="middle">Tosses needed</text>""",
          """<line x1="$line" x2="$line" y1="$(top - 6)" y2="$bottom" stroke="currentColor" stroke-width="1.5" stroke-dasharray="6 4"/>""",
          """<text x="$line" y="$(top - 12)" text-anchor="middle">average $(plain(average))</text>""",
          "</svg></div><figcaption>How often each number of tosses came up in $(commas(total)) tries. The longest 1% of the tries, up to $(commas(maximum(values))) tosses, are off the right of the chart.</figcaption></figure>")
    HTML(String(take!(io)))
end

"""
    dots_chart(rows, high; x = "", caption = "")

Draw a row of dots for each pair `name => times`, on an axis from 0 to `high` with the title `x`.
"""
function dots_chart(rows, high; x = "", caption = "")
    left, right, top, row, width = 90, 20, 10, 30, 700
    at(v) = round(left + (width - left - right) * v / high; digits = 1)
    bottom = top + row * length(rows)
    words = join(("$name: $(length(times)) dots, at $(join(plain.(round.(times; digits = 1)), ", "))." for (name, times) in rows), " ")
    io = IOBuffer()
    print(io, open_chart(width, bottom + 42, words))
    for v in 0:tick_step(high, 10):high
        print(io, """<line x1="$(at(v))" x2="$(at(v))" y1="$top" y2="$bottom" stroke="currentColor" stroke-opacity=".15"/>""",
              """<text x="$(at(v))" y="$(bottom + 17)" text-anchor="middle">$(plain(v))</text>""")
    end
    print(io, """<text x="$((left + width - right) / 2)" y="$(bottom + 36)" text-anchor="middle">$(escape(x))</text>""")
    for (i, (name, times)) in enumerate(rows)
        y = top + row * (i - 0.5)
        print(io, """<text x="$(left - 14)" y="$(y + 4)" text-anchor="end">$(escape(name))</text>""")
        for v in times
            print(io, """<circle cx="$(at(v))" cy="$y" r="5" fill="#2f6fb5" fill-opacity=".7"><title>$(plain(round(v; digits = 1)))</title></circle>""")
        end
    end
    print(io, "</svg></div><figcaption>$(escape(caption))</figcaption></figure>")
    HTML(String(take!(io)))
end

"""
    interval_chart(intervals, target; x = "")

Draw each interval `(low, high)` as a line with a dot in its middle, and a line at the `target`.
Those that miss the target are dashed, in another color, and say so.
"""
function interval_chart(intervals, target; x = "")
    left, right, top, row, width = 20, 70, 30, 12, 700
    low, high = min(target, minimum(first, intervals)), max(target, maximum(last, intervals))
    low, high = low - 0.05 * (high - low), high + 0.05 * (high - low)
    at(v) = round(left + (width - left - right) * (v - low) / (high - low); digits = 1)
    bottom = top + row * length(intervals)
    missed = count(((a, b),) -> !(a <= target <= b), intervals)
    words = "$(length(intervals)) intervals, of which $(length(intervals) - missed) contain $(plain(target)) and $missed don't."
    io = IOBuffer()
    print(io, open_chart(width, bottom + 42, words))
    size = tick_step(high - low, 10)
    for v in ceil(low / size) * size:size:high
        print(io, """<line x1="$(at(v))" x2="$(at(v))" y1="$top" y2="$bottom" stroke="currentColor" stroke-opacity=".15"/>""",
              """<text x="$(at(v))" y="$(bottom + 17)" text-anchor="middle">$(plain(v))</text>""")
    end
    print(io, """<text x="$((left + width - right) / 2)" y="$(bottom + 36)" text-anchor="middle">$(escape(x))</text>""")
    for (i, (a, b)) in enumerate(intervals)
        y = top + row * (i - 0.5)
        hit = a <= target <= b
        color = hit ? "#2f6fb5" : "#d9730d"
        print(io, """<g><title>$(plain(a)) to $(plain(b))</title><line x1="$(at(a))" x2="$(at(b))" y1="$y" y2="$y" stroke="$color" stroke-width="$(hit ? 2 : 3)"$(hit ? "" : " stroke-dasharray=\"6 3\"")/>""",
              """<circle cx="$(at((a + b) / 2))" cy="$y" r="4" fill="$color"/></g>""")
        hit || print(io, """<text x="$(width - right + 10)" y="$(y + 4)">misses</text>""")
    end
    print(io, """<line x1="$(at(target))" x2="$(at(target))" y1="$(top - 6)" y2="$bottom" stroke="currentColor" stroke-width="1.5" stroke-dasharray="6 4"/>""",
          """<text x="$(at(target))" y="$(top - 12)" text-anchor="middle">true mean $(plain(target))</text>""",
          "</svg></div><figcaption>$(escape(words))</figcaption></figure>")
    HTML(String(take!(io)))
end

"""
    line_chart(lines; x, y)

Draw one or two lines, each a pair `name => (xs, ys)`, on axes with the titles `x` and `y`. The
first is solid, with a dot for each point if there are few. The second is dashed.
"""
function line_chart(lines; x = "", y = "")
    1 <= length(lines) <= 2 || throw(ArgumentError("a line chart has one or two lines"))
    left, right, top, bottom, width = 56, 20, 40, 270, 700
    low_x, high_x = extrema(Iterators.flatten(xs for (_, (xs, _)) in lines))
    low_y, high_y = extrema(Iterators.flatten(ys for (_, (_, ys)) in lines))
    low_y, high_y = min(low_y, 0), max(high_y, 0)
    at_x(v) = round(left + (width - left - right) * (v - low_x) / (high_x - low_x); digits = 1)
    at_y(v) = round(bottom - (bottom - top) * (v - low_y) / (high_y - low_y); digits = 1)
    words = join(("$name: from $(plain(first(ys))) at $(plain(first(xs))) to $(plain(last(ys))) at $(plain(last(xs))), with $(plain(maximum(ys))) as the highest."
                  for (name, (xs, ys)) in lines), " ")
    io = IOBuffer()
    print(io, open_chart(width, bottom + 42, words))
    ticks(low, high, parts) = (size = tick_step(high - low, parts); ceil(low / size) * size:size:high)
    for v in ticks(low_y, high_y, 6)
        print(io, """<line x1="$left" x2="$(width - right)" y1="$(at_y(v))" y2="$(at_y(v))" stroke="currentColor" stroke-opacity="$(v == 0 ? ".6" : ".15")"/>""",
              """<text x="$(left - 8)" y="$(at_y(v) + 4)" text-anchor="end">$(plain(v))</text>""")
    end
    for v in ticks(low_x, high_x, 10)
        print(io, """<text x="$(at_x(v))" y="$(bottom + 17)" text-anchor="middle">$(plain(v))</text>""")
    end
    print(io, """<text x="$((left + width - right) / 2)" y="$(bottom + 36)" text-anchor="middle">$(escape(x))</text>""",
          """<text transform="translate(14 $((top + bottom) / 2)) rotate(-90)" text-anchor="middle">$(escape(y))</text>""")
    looks = (("#2f6fb5", ""), ("#d9730d", """ stroke-dasharray="7 5" """))
    # The second line first, so that the dots of the first are on top
    for ((_, (xs, ys)), (color, dashes)) in reverse(collect(zip(lines, looks)))
        points = join(("$(at_x(a)),$(at_y(b))" for (a, b) in zip(xs, ys)), " ")
        print(io, """<polyline points="$points" fill="none" stroke="$color" stroke-width="2" stroke-linejoin="round"$dashes/>""")
    end
    xs, ys = last(first(lines))
    if length(xs) <= 45
        for (a, b) in zip(xs, ys)
            print(io, """<circle cx="$(at_x(a))" cy="$(at_y(b))" r="4" fill="#2f6fb5"><title>$(plain(a)): $(plain(b))</title></circle>""")
        end
    end
    for (i, ((name, _), (color, dashes))) in enumerate(zip(lines, looks))
        start = left + 180 * (i - 1)
        print(io, """<line x1="$start" x2="$(start + 28)" y1="14" y2="14" stroke="$color" stroke-width="2"$dashes/>""",
              """<text x="$(start + 36)" y="18">$(escape(name))</text>""")
    end
    print(io, "</svg></div></figure>")
    HTML(String(take!(io)))
end

"""
    tree_chart(people, arrows; marked = [], words = "")

Draw a family tree, or anything like it. `people` has a tuple `(name, x, row)` for each box, with `x`
from 0 to 1 and the rows counted from the top, and `arrows` has pairs of names. The boxes of `marked` are
filled. `words` describe the tree to those who can't see it.
"""
function tree_chart(people, arrows; marked = [], words = "")
    width, row, box, tall = 700, 74, 84, 30
    place = Dict(name => (round(60 + (width - 120) * x; digits = 1), 24 + row * (r - 1)) for (name, x, r) in people)
    io = IOBuffer()
    print(io, open_chart(width, 48 + row * (maximum(last, people) - 1), words))
    for (from, to) in arrows
        (x1, y1), (x2, y2) = place[from], place[to]
        # From the edge of a box to that of the other, with a small head
        y1, y2 = y1 + tall / 2, y2 - tall / 2
        size = hypot(x2 - x1, y2 - y1)
        a, b = (x2 - x1) / size, (y2 - y1) / size
        head = join((string(round(x2 - 9a + k * 4b; digits = 1), ",", round(y2 - 9b - k * 4a; digits = 1)) for k in (-1, 1)), " ")
        print(io, """<line x1="$x1" y1="$y1" x2="$(round(x2 - 8a; digits = 1))" y2="$(round(y2 - 8b; digits = 1))" stroke="currentColor" stroke-opacity=".6" stroke-width="1.5"/>""",
              """<polygon points="$x2,$y2 $head" fill-opacity=".7"/>""")
    end
    for (name, _, _) in people
        x, y = place[name]
        fill = name in marked ? """fill="#2f6fb5" fill-opacity=".25" stroke="#2f6fb5" stroke-width="2" """ : """fill="none" stroke="currentColor" stroke-opacity=".6" """
        print(io, """<rect x="$(x - box / 2)" y="$(y - tall / 2)" width="$box" height="$tall" rx="6" $fill/>""",
              """<text x="$x" y="$(y + 5)" text-anchor="middle">$(escape(name))</text>""")
    end
    print(io, "</svg></div></figure>")
    HTML(String(take!(io)))
end

end
