NB. Passes each call of one of the world's verbs to the engine, and returns the reply.
NB. INTEROP_CALLS and INTEROP_REPLIES hold the paths of the two named pipes.
cocurrent 'interop'

PROGRAM =: 'main.ijs'
LIBC =: unxlib 'c'
fopen =: (LIBC , ' fopen > x *c *c')&(15!:0)
fputs =: (LIBC , ' fputs > i *c x')&(15!:0)
fflush =: (LIBC , ' fflush > i x')&(15!:0)
fgets =: (LIBC , ' fgets x *c i x')&(15!:0)

NB. The lines of main.ijs, and for each verb it defines, the line of the file that each of its own lines is on
lines =: 0 $ a:
names =: 0 $ a:
tables =: 0 $ a:

sent =: 0

NB. x is the name of the world's verb, y is a list of boxed strings → the value of the reply.
NB. Sends the call with the line of main.ijs that made it.
NB. It stops the program if the engine replies with an error, or says the scenario is complete.
exec =: 4 : 0
  fputs (x , TAB , (": caller_line_interop_ '') , (; (TAB , ])&.> y) , LF) ; calls
  sent =: sent + 1
  fflush calls
  reply =. receive ''
  tab =. reply i. TAB
  status =. tab {. reply
  if. status -: 'done' do.
    2!:55 ]0
  elseif. -. status -: 'ok' do.
    2!:55 ]1
  end.
  (tab + 1) }. reply
)

NB. y is a list of boxed fields → sends them as one event, such as @line_started with its line.
NB. Each field is escaped, so a tab, a new line or a backslash in it can't end it.
event =: 3 : 0
  fputs ('@' , (}. ; (TAB , escape@":)&.> y) , LF) ; calls
)

escape =: 3 : 0
  text =. , y
  index =. ('\' , TAB , LF , CR) i. text
  found =. I. index < 4
  ; ((found { index) { '\\' ; '\t' ; '\n' ; '\r') found} <"0 text
)

number =: 3 : 0
  text =. ": {. , y
  '-' (I. text = '_')} text
)
boolean =: 3 : '> (0 ~: {. , y) { ''false'' ; ''true'''
to_number =: 3 : '0 ". ''_'' (I. y = ''-'')} y'

receive =: 3 : 0
  'found line' =. 2 {. fgets (65536 # ' ') ; 65536 ; replies
  if. 0 = found do. '' return. end.
  line {.~ <./ line i. LF , {. a.
)

NB. Loads the world's verbs and main.ijs, then calls main
run =: 3 : 0
  calls =: fopen (2!:5 'INTEROP_CALLS') ; , 'w'
  replies =: fopen (2!:5 'INTEROP_REPLIES') ; , 'r'
  'program_started' exec ''

  read_program ''
  for_file. (1 dir '*.ijs') -. PROGRAM ; 'interop.ijs' ; 'run.ijs' do.
    0!:0 file
  end.

  NB. The call stack exists only while debugging is on.
  NB. An error that the program doesn't catch then stops where it happened, and J runs fail there.
  13!:0 ]1
  13!:15 'fail_interop_ 0'

  NB. A runner adds its own scripts by naming them in INTEROP_SCRIPTS, separated by spaces.
  NB. They load here, after the world's verbs and before main.ijs.
  scripts =. 2!:5 'INTEROP_SCRIPTS'
  if. 2 = 3!:0 scripts do.
    for_script. ' ' cut scripts do.
      0!:0 script
    end.
  end.

  cocurrent 'base'
  0!:0 < PROGRAM_interop_
  if. 3 = 4!:0 < 'main' do.
    main ''
  elseif. 1 = sent_interop_ do.
    stderr PROGRAM_interop_ , ' has no verb named main' , LF
    2!:55 ]1
  end.
  2!:55 ]0
)

NB. Runs where an error happened that the program didn't catch.
NB. Prints J's message with the line of main.ijs, in the form J uses for an error in a script.
fail =: 3 : 0
  13!:15 ''
  message =. 13!:12 ''
  if. '|[-' -: 3 {. > {: <;._2 message do.
    NB. J found the error as it read main.ijs, and has given a line
    stderr load_error message
  else.
    line =. caller_line_interop_ ''
    stderr message , (0 < line) # '|[-' , (": line) , '] ' , PROGRAM , LF
  end.
  2!:55 ]1
)

NB. The line of main.ijs that the nearest verb defined in main.ijs is on, or 0
caller_line =: 3 : 0
  for_frame. 13!:13 '' do.
    'name line' =. 0 2 { frame
    index =. names i: < bare name
    if. (index < # names) *. -. '_interop_' -: _9 {. name do.
      table =. > index { tables
      table {~ line <. <: # table return.
    end.
  end.
  0
)

NB. walk_base_ → walk
bare =: 3 : 0
  if. '_' = {: y do.
    y {.~ (}: y) i: '_'
  else.
    y
  end.
)

NB. Finds each verb that main.ijs defines, and the lines of the file that J counts as its lines.
NB. The lines of "name =: {{", "name =: 3 : 0" and "name =: verb define" are counted from the next line.
NB. J counts a {{ }} inside a definition as part of the line it starts on, however many lines it covers.
read_program =: 3 : 0
  lines =: <;._2 LF ,~ (1!:1 < PROGRAM) -. CR
  code =. ({.~ 1 i.~ 'NB.'&E.)&.> lines
  nesting =. ; (('{{'&E.) -&(+/) ('}}'&E.))&.> code
  for_line. code do.
    text =. > line
    match =. '^\s*([A-Za-z][A-Za-z0-9_]*)\s*=[:.]' rxmatch text
    if. _1 = {. {. match do. continue. end.
    colon =. _1 ~: {. {. '(:\s*0|define)\s*$' rxmatch text
    depth =. colon + line_index { nesting
    table =. 0 $ 0
    if. (depth < 1) +. (-. colon) *. _1 = {. {. '\{\{(\)[a-z])?\s*$' rxmatch text do.
      NB. The definition is on one line, or its first line follows {{ on this one
      table =. , line_index + 1
    end.
    index =. line_index + 1
    while. (depth > 0) *. index < # lines do.
      if. depth = 1 do. table =. table , index + 1 end.
      if. colon *. (, ')') -: trim > index { code do. break. end.
      depth =. depth + index { nesting
      index =. index + 1
    end.
    names =: names , , (1 { match) rxfrom text
    tables =: tables , < table
  end.
  0
)

NB. J reports an error in a definition on the definition's last line.
NB. y is J's message → the message with the number of the line that has the mistake, where it can be found.
load_error =: 3 : 0
  message =. <;._2 y
  last =. > {: message
  ends =. bracketed 3 }. last
  if. -. '|[-' -: 3 {. last do. y return. end.
  NB. The definition that ends on that line
  index =. (ends = ; {:&.> tables) i: 1
  if. index = # tables do. y return. end.
  table =. > index { tables
  first =. {. table
  body =. (first - 1) }. ends {. lines
  found =. 0
  for_part. message do.
    text =. > part
    if. '|   [' -: 5 {. text do.
      NB. "|   [3]  if. 1 do." has the line's number in its definition
      found =. table {~ (<: # table) <. bracketed 5 }. text
      break.
    end.
    same =. I. (< trim }. text) = trim&.> body
    if. (1 = # same) *. 0 < # trim }. text do.
      found =. first + {. same
      break.
    end.
  end.
  if. found = 0 do. y return. end.
  (; (}: message) ,&.> LF) , '|[-' , (": found) , '] ' , PROGRAM , LF
)

NB. '12] main.ijs' → 12
bracketed =: 3 : '{. 0 ". y {.~ y i. '']'''

trim =: #~ ([: (+./\ *. +./\.) ' '&~:)
