NB. The verbs of the world. A program reaches them by name once it has run: coinsert 'maze'
cocurrent 'maze'

NB. Moves the character one cell forward.
move =: 3 : 0
  'move' exec_interop_ ''
  i. 0 0
)

NB. Turns the character 90 degrees to its left.
turn_left =: 3 : 0
  'turn_left' exec_interop_ ''
  i. 0 0
)

NB. Turns the character 90 degrees to its right.
turn_right =: 3 : 0
  'turn_right' exec_interop_ ''
  i. 0 0
)

NB. Says whether the cell ahead of the character is free.
can_move =: 3 : 0
  'true' -: 'can_move' exec_interop_ ''
)

NB. Says whether the cell to the character's left is free.
can_turn_left =: 3 : 0
  'true' -: 'can_turn_left' exec_interop_ ''
)

NB. Says whether the cell to the character's right is free.
can_turn_right =: 3 : 0
  'true' -: 'can_turn_right' exec_interop_ ''
)

cocurrent 'base'
