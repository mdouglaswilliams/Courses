# What the playbacks of all lessons share. The model runs first. The page gets only the times at which
# something happened, so it can show them without Julia too. A lesson has its own module, which includes this,
# writes down its recording, and has a file that draws its picture. playback.js explains how.

escaped(text) = replace(text, "&" => "&amp;", "<" => "&lt;", ">" => "&gt;", "\"" => "&quot;")
quoted(text) = "\"" * escape_string(text) * "\""
short(x) = (r = round(x; digits = 2); isinteger(r) ? string(Int(r)) : string(r))
list(items) = "[" * join(items, ",") * "]"
numbers(items) = list(short.(items))
row(cells, kind = "td") = "<tr>" * join("<$kind>$(escaped(string(cell)))</$kind>" for cell in cells) * "</tr>"

const MINUTES = [(0.5, "half a minute per second"), (1, "1 minute per second"), (4, "4 minutes per second"), (15, "15 minutes per second")]

"""
    player(picture; people, plans, start, finish, ...)

The controls, the picture, its key and a table with the results. `picture` is the file that draws,
`people` and each of the `plans` are written in JavaScript, and `names` are the plans' names. The first
plan is always at the top, and the reader chooses which of the others is below it. With `alone`, the
reader chooses among all of them, and only that one is shown. `speed` is one of the `speeds`, in units of
the model's time per second, and `tick` is the smallest step of the time slider.
"""
function player(picture; names, people, plans, start, finish, table, blue, orange, description, alone = false, choose = "Compare with",
                speed = 1, speeds = MINUTES, tick = 0.1)
    data = "{start:$(short(start)),end:$finish,alone:$alone,people:$people,plans:$(list(plans))}"
    speed_options = join("<option value=\"$value\"$(value == speed ? " selected" : "")>$text</option>" for (value, text) in speeds)
    choices = join("<option value=\"$k\">$(escaped(name))</option>" for (k, name) in zip(0:length(names)-1, names) if alone || k > 0)
    hidden = !alone && length(names) == 2 ? " hidden" : ""            # with one other plan, there is nothing to choose
    return HTML("""
    <div class="playback">
    <style>
    .playback .controls { display: flex; flex-wrap: wrap; gap: .5rem .8rem; align-items: center; margin: .5rem 0; font: 14px system-ui, sans-serif; }
    .playback .controls :is(button, select) { font: inherit; padding: .3rem .5rem; }
    .playback .play { min-width: 6.2rem; }
    .playback .time { flex: 1 1 12rem; min-width: 8rem; accent-color: #2f6fb5; }
    .playback .clock { min-width: 2.6rem; font-weight: 700; font-variant-numeric: tabular-nums; }
    .playback .key { font: 13px system-ui, sans-serif; margin: .3rem 0 .6rem; }
    .playback .key i { display: inline-block; width: 9px; height: 9px; border-radius: 50%; margin: 0 .25rem 0 .6rem; }
    .playback .key i:first-child { margin-left: 0; }
    .playback :is(.wide, .results) { overflow-x: auto; }
    .playback .picture { display: block; width: 100%; font-family: system-ui, sans-serif; fill: currentColor; }
    .playback td:not(:first-child), .playback th:not(:first-child) { text-align: right; }
    .playback th:first-child { text-align: left; }
    </style>
    <div class="controls">
    <button class="play" type="button">▶ Play</button>
    <input class="time" type="range" min="0" max="$finish" step="$tick" value="$(short(start))" aria-label="Time">
    <span class="clock"></span>
    </div>
    <div class="controls">
    <label>Speed <select class="speed">$speed_options</select></label>
    <label$hidden>$choose <select class="choice">$choices</select></label>
    </div>
    <div class="wide"><svg class="picture" role="img" aria-label="$(escaped(description)) The table below has the result."></svg></div>
    <p class="key"><i style="background:#2f6fb5"></i>$(escaped(blue))<i style="background:#d9730d"></i>$(escaped(orange))</p>
    <div class="results"><table><thead>$(row(first(table), "th"))</thead><tbody>$(join(row.(table[2:end])))</tbody></table></div>
    <script>
    const data = $data
    $(read(picture, String))
    $(read(joinpath(@__DIR__, "playback.js"), String))
    </script>
    </div>
    """)
end
