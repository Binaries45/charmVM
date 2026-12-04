# Charm Architecture

## instructions
instructions will be packed into 32 bit integers

NOTE : a halt instruction will be needed to terminate the program, 
as constantly checking if were on the last instruction is wasteful

TODO : format for instruciton, how will we best represent them? 

## stack
~1mb heap allocatoed buffer of stack frames, the actual stack will just 
be a multi pointer to the buffer, to add a new frame we increment the 
pointer by the size of the stack frame, and we will decrement to remove 
the frame

## heap
