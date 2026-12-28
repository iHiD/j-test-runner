NB. Sends what echo, smoutput, stdout and tmoutput print as @stdout_written, with the line of main.ijs that printed it.
NB. bin/run-program.sh names this script in INTEROP_SCRIPTS, so the world's run_interop_ loads it before main.ijs.
NB. The line comes from J's stack, so a print in a verb that main.ijs calls has that verb's line.
NB. A print outside any verb of main.ijs, as main.ijs loads, is sent with no line.
NB. Text written straight to the screen with 1!:2 (2) reaches stdout as before, with no line.
cocurrent 'interop'

echo_z_ =: 3 : 0
  printed_interop_ displayed_interop_ y
)
smoutput_z_ =: echo_z_

stdout_z_ =: 3 : 0
  if. 2 ~: 3!:0 y do. 1!:2&4 y return. end.
  printed_interop_ , y
)
tmoutput_z_ =: stdout_z_

NB. y is the text → sends it with the line of main.ijs that printed it
printed_interop_ =: 3 : 0
  line =. caller_line_interop_ ''
  event_interop_ 'stdout_written' ; ((0 < line) # ": line) ; y
  i. 0 0
)

NB. A value → the text that J shows for it, as in "1 2 3", with a new line after each row.
NB. J draws boxes with the characters 16 to 26 of a., which jconsole shows as these.
BOX_LINES =: <;._1 ' ┌ ┬ ┐ ├ ┼ ┤ └ ┴ ┘ │ ─'

displayed_interop_ =: 3 : 0
  text =. ": y
  if. 1 >: # $ text do.
    text =. text , LF
  elseif. 2 = # $ text do.
    text =. , text ,. LF
  else.
    NB. J leaves a blank line between the tables of an array of rank 3 or more
    text =. }: ; (LF ,~ ,@(,.&LF))&.> <"2 text
  end.
  index =. (a. i. text) - 16
  boxed =. I. (index >: 0) *. index < 11
  if. 0 = # boxed do. text return. end.
  ; ((boxed { index) { BOX_LINES) boxed} <"0 text
)
