NB. Sends @line_started for each line of main.ijs that runs, and @variable_changed for each value a line sets.
NB. bin/run-program.sh names this script in INTEROP_SCRIPTS, so the world's run_interop_ loads it before main.ijs.
NB. J stops before each line of every verb that main.ijs defines, and runs step at each stop.
NB. step sends the events, then sets J's immex phrase to 13!:4 '', which J runs as it enters the suspension, so the verb carries on.
cocurrent 'interop'

LINE_LIMIT =: 10000
lines_sent =: 0

NB. For each verb of main.ijs on the stack, outermost first: the locals at its last stop, and the line of main.ijs it was on
frame_locals =: 0 $ a:
frame_lines =: 0 $ 0
NB. The base locale's nouns at the last stop, as a table of names and values
globals =: 0 2 $ a:
NB. The number of world calls at the last stop, so a line that makes a call and then runs again is sent again
calls_at_stop =: 0

NB. For each line of main.ijs, whether it has a control word such as if. or do.
NB. J can stop several times on such a line, as in if. x > 1 do. echo x end., and the line is sent once for all of them.
NB. A line with no control word stops once each time it runs, so a loop body on one line is sent on each pass.
control =: 0 , (_1 ~: {.@{.@('(^|[^A-Za-z0-9_])(if|do|else|elseif|end|while|whilst|for(_[A-Za-z0-9]+)?|select|case|fcase|try|catch[dt]?|throw|return|break|continue)\.'&rxmatch))@({.~ 1 i.~ 'NB.'&E.)@> lines

stops =: }: ; (, ' *:*;'"_)&.> ~. names
13!:3 stops
13!:15 'worlds_line_interop_ 0'

NB. Runs each time J stops before a line, and when an error stops the program.
NB. J gives a stop error number 18, and any other number is a real error.
NB. J stops in every verb that has the name of a verb of main.ijs, whatever its locale.
NB. So the stops are cleared while this verb runs, and a stop in another locale's verb, such as the world's, sends nothing.
worlds_line =: 3 : 0
  13!:3 ''
  stack =. }. 13!:13 ''
  if. -. (1 {:: {. stack) e. 0 18 do.
    fail '' return.
  end.
  if. -. student_frame {. stack do. resume '' return. end.
  frames =. |. (student_frame"1 # ]) stack
  file_lines =. frame_line"1 frames
  depth =. # frames
  NB. A frame that has returned is gone, and its last line ran just before this stop
  returned =. depth < # frame_lines
  kept =. depth <. # frame_lines
  previous =. (# frame_lines) {. frame_lines
  frame_locals =: kept {. frame_locals
  frame_lines =: kept {. frame_lines
  NB. The changes each frame made since the last stop, sent against the line it was on
  for_index. i. kept do.
    send_changes (index { frame_lines) ; (index { frames) ; index
  end.
  NB. A noun set as a verb returns, as in total =: total + walk 2, is sent against the caller's line.
  NB. At the first stop, the nouns that main.ijs set as it loaded are kept and not sent.
  if. 0 = # previous do.
    send_globals ''
  elseif. returned do.
    send_globals {: frame_lines
  else.
    send_globals {: previous
  end.
  line =. {: file_lines
  new =. depth > kept
  if. new +. (line ~: {: frame_lines) +. (calls_at_stop ~: sent) +. -. line { control do.
    started line
  end.
  if. new do.
    NB. A verb's arguments are sent on its first line
    frame_lines =: frame_lines , line
    frame_locals =: frame_locals , < 0 2 $ a:
    send_changes line ; ({: frames) ; depth - 1
  end.
  frame_lines =: line (depth - 1)} frame_lines
  calls_at_stop =: sent
  resume ''
)

started =: 3 : 0
  if. lines_sent = LINE_LIMIT do.
    event 'lines_stopped' ; y
    stops =: ''
    13!:15 'fail_interop_ 0'
  else.
    event 'line_started' ; y
    lines_sent =: lines_sent + 1
  end.
)

NB. y is the line, a row of 13!:13 and its depth.
NB. Sends each local that is new or has a new value, and keeps the locals for the next stop.
send_changes =: 3 : 0
  'line frame depth' =. y
  locals =. 7 {:: frame
  before =. depth {:: frame_locals
  NB. J sets name_index for each for_name. loop, and passes '' to a verb called with no argument, so neither is sent
  locals =. locals #~ -. '_index'&-:@(_6&{.)@> {."1 locals
  for_local. locals do.
    if. (local e. before) +. (0 = # before) *. '' -: 1 {:: local do. continue. end.
    event 'variable_changed' ; line ; ({. local) , < show 1 {:: local
  end.
  frame_locals =: (< locals) depth} frame_locals
)

NB. y is the line that ran, or empty → sends each noun of the base locale that is new or has a new value
send_globals =: 3 : 0
  nouns =. nl_base_ 0
  now =. nouns ,. ". :: (a:"_)&.> nouns ,&.> < '_base_'
  if. # y do.
    for_global. now -. globals do.
      event 'variable_changed' ; y ; ({. global) , < show 1 {:: global
    end.
  end.
  globals =: now
)

NB. A row of 13!:13 → whether it is a verb that main.ijs defines
student_frame =: 3 : 0
  (names e.~ < bare 0 {:: y) *. -. '_interop_' -: _9 {. 0 {:: y
)

NB. A row of 13!:13 → the line of main.ijs it is on
frame_line =: 3 : 0
  table =. > tables {~ names i: < bare 0 {:: y
  table {~ (2 {:: y) <. <: # table
)

NB. A value → how J writes it, as in 'it''s', 1 2 3 or 2 2$'abcd', cut at 200 characters.
NB. 5!:5 writes an integer 0 or 1 as 00 or 01, to tell it from a boolean, so a list of numbers is formatted with ":.
show =: 3 : 0
  value =. y
  if. (1 >: # $ value) *. (0 < # value) *. 1 4 8 16 64 128 e.~ 3!:0 value do.
    text =. ": value
  elseif. (1 >: # $ value) *. 2 = 3!:0 value do.
    text =. '''' , ((1 + value = '''') # value) , ''''
  else.
    text =. 5!:5 < 'value'
  end.
  if. 200 < # text do. text =. (197 {. text) , '...' end.
  text
)

resume =: 3 : 0
  13!:3 stops
  9!:27 '13!:4 '''''
  9!:29 ]1
)
