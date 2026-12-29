NB. Sends the error that stops the program as @error_raised, with one @error_frame_added for each verb of main.ijs it happened in.
NB. bin/run-program.sh names this script in INTEROP_SCRIPTS, so the world's run_interop_ loads it before main.ijs.
NB. The world's fail still prints J's message to stderr and stops the program.
cocurrent 'interop'

print_error =: fail f.

fail =: 3 : 0
  13!:15 ''
  raise_error ''
  fflush calls
  print_error y
)

NB. J finds these as it reads a definition, so they are mistakes in how the code is written
SYNTAX_TYPES =: 'open quote' ; 'spelling error' ; 'control error'

raise_error =: 3 : 0
  type =. (<: 13!:11 '') {:: 9!:8 ''
  text =. 13!:12 ''
  frames =. (error_frame"1 # ]) 13!:13 ''
  if. '|[-' -: 3 {. > {: <;._2 text do.
    raw =. load_error text
  else.
    line =. caller_line ''
    raw =. text , (0 < line) # '|[-' , (": line) , '] ' , PROGRAM , LF
  end.
  parts =. <;._2 raw
  last =. > {: parts
  line =. ('|[-' -: 3 {. last) # bracketed 3 }. last
  kind =. 'runtime'
  if. (SYNTAX_TYPES e.~ < type) +. (type -: 'syntax error') *. 0 = # frames do.
    kind =. 'syntax'
  end.
  event 'error_raised' ; kind ; line ; type ; (error_message type ; < parts) ; 'file' ; PROGRAM ; 'raw' ; }: raw
  for_frame. frames do.
    event 'error_frame_added' ; (frame_file_line frame) ; PROGRAM ; bare 0 {:: frame
  end.
)

NB. y is the type and the lines of J's message → the lines that explain the error, such as "y is character".
NB. A value error names the missing name on its first line, as in "|value error: undefined_thing", and an assertion gives its sentence.
error_message =: 3 : 0
  'type parts' =. y
  explaining =. (#~ explains&>) }. parts
  if. # explaining do.
    }: ; (}. , ' '"_)&.> explaining
  elseif. type -: 'value error' do.
    (3 + # type) }. > {. parts
  elseif. (type -: 'assertion failure') *. 1 < # parts do.
    NB. The sentence that was false, as in "|       1=2"
    trim }. > 1 { parts
  else.
    ''
  end.
)

NB. A line of J's message → whether it explains the error.
NB. J writes the sentence that failed as "|   x=.1 % y", and the verb and its line as "|main[1]" or "|[-4] main.ijs".
explains =: 3 : 0
  if. ('|' ~: {. y) +. (' ' = 1 { y , ' ') +. '|[-' -: 3 {. y do. 0 return. end.
  _1 = {. {. '^\|[A-Za-z0-9_]+\[[0-9]+\]$' rxmatch y
)

NB. A row of 13!:13 → whether it is a verb that main.ijs defines
error_frame =: 3 : 0
  (names e.~ < bare 0 {:: y) *. -. '_interop_' -: _9 {. 0 {:: y
)

NB. A row of 13!:13 → the line of main.ijs it is on
frame_file_line =: 3 : 0
  table =. > tables {~ names i: < bare 0 {:: y
  table {~ (2 {:: y) <. <: # table
)
