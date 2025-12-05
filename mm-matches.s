@ This ARM Assembler code should implement a matching function, for use in the MasterMind program, as
@ described in the CW2 specification. It should produce as output 2 numbers, the first for the
@ exact matches (peg of right colour and in right position) and approximate matches (peg of right
@ color but not in right position). Make sure to count each peg just once!
	
@ Example (first sequence is secret, second sequence is guess):
@ 1 2 1
@ 3 1 3 ==> 0 1
@ You can return the result as a pointer to two numbers, or two values
@ encoded within one number
@
@ -----------------------------------------------------------------------------

.text
@ this is the matching fct that should be called from the C part of the CW	
.global         matches
@ use the name `main` here, for standalone testing of the assembler code
@ when integrating this code into `master-mind.c`, choose a different name
@ otw there will be a clash with the main function in the C code
.global         matches_main
matches_main: 
	LDR  R2, =secret	@ pointer to secret sequence
	LDR  R3, =guess		@ pointer to guess sequence

	@ you probably need to initialise more values here

	@ ... COMPLETE THE CODE BY ADDING YOUR CODE HERE, you should use sub-routines to structure your code

exit:	@MOV	 R0, R4		@ load result to output register
	MOV 	 R7, #1		@ load system call code
	SWI 	 0		@ return this value

@ -----------------------------------------------------------------------------
@ sub-routines

@ this is the matching fct that should be callable from C	
matches:			@ Input: R0, R1 ... ptr to int arrays to match ; Output: R0 ... exact matches (10s) and approx matches (1s) of base COLORS
	@ COMPLETE THE CODE HERE
    PUSH {R4-R12, LR}       @ Save registers we'll modify

    @ Check input pointers
    CMP R0, #0             @ Check if secret pointer is null
    BEQ matches_exit
    CMP R1, #0             @ Check if guess pointer is null
    BEQ matches_exit
    
    @ Initialize counters
    MOV R4, #0             @ R4 = exact matches counter
    MOV R5, #0             @ R5 = approximate matches counter
    MOV R6, #0             @ R6 = loop counter (i)
    MOV R8, #3             @ R8 = sequence length (hard-coded as 3)

    @ Allocate stack space for marked arrays (4 bytes per element for simplicity)
    SUB SP, SP, #12        @ 3 * 4 bytes for secret_marked
    MOV R2, SP             @ R2 = secret_marked pointer
    SUB SP, SP, #12        @ 3 * 4 bytes for guess_marked
    MOV R3, SP             @ R3 = guess_marked pointer
    

    @ Initialize marked arrays to 0
    MOV R7, #0             @ Initializing loop counter 
    
init_marked_loop:
    CMP R7, R8
    BGE init_marked_done
    STR R6, [R2, R7, LSL #2]  @ secret_marked[i] = 0
    STR R6, [R3, R7, LSL #2]  @ guess_marked[i] = 0
    ADD R7, R7, #1
    B init_marked_loop        @ reset exact match loop counter
    
init_marked_done:
    @ First pass: exact matches
    MOV R6, #0                @ reset count loop counter
    
exact_match_loop:
    CMP R6, R8
    BGE exact_match_done
    LDR R7, [R0, R6, LSL #2]  @ R7 = secret[i]
    LDR R12, [R1, R6, LSL #2] @ R12 = guess[i]
    CMP R7, R12
    BNE exact_no_match
    MOV R12, #1
    STR R12, [R2, R6, LSL #2] @ secret_marked[i] = 1
    STR R12, [R3, R6, LSL #2] @ guess_marked[i] = 1
    ADD R4, R4, #1            @ exact_matches++
    
exact_no_match:
    ADD R6, R6, #1
    B exact_match_loop
    
exact_match_done:

    @ Second pass: approximate matches
    MOV R6, #0                @reset counter of the outer loop
    
approx_outer_loop:
    CMP R6, R8
    BGE approx_match_done
    LDR R12, [R2, R6, LSL #2]
    CMP R12, #1
    BEQ approx_outer_next     @ skip if already marked
    LDR R7, [R0, R6, LSL #2]  @ R7 = secret[i]
    MOV R9, #0                @ R9 = inner loop counter (j)
    
approx_inner_loop:
    CMP R9, R8
    BGE approx_outer_next
    LDR R12, [R3, R9, LSL #2] @ check if guess[i] is already used
    CMP R12, #1
    BEQ approx_inner_next
    LDR R12, [R1, R9, LSL #2] @ R12 = guess[j]
    CMP R7, R12               @ compare with secret[i]
    BNE approx_inner_next
    MOV R12, #1
    STR R12, [R2, R6, LSL #2] @ secret_marked[i] = 1
    STR R12, [R3, R9, LSL #2] @ guess_marked[j] = 1
    ADD R5, R5, #1            @ approx_matches++
    B approx_outer_next
    
approx_inner_next:
    ADD R9, R9, #1
    B approx_inner_loop

approx_outer_next:
    ADD R6, R6, #1
    B approx_outer_loop

approx_match_done:
    @ Combine results
    LSL R4, R4, #16        @ Shift exact matches to upper 16 bits
    ORR R0, R4, R5         @ Combine with approx matches

    @ Clean up stack
    ADD SP, SP, #24        @ Free 24 bytes (2 * 3 * 4)

matches_exit:
    POP {R4-R12, PC}        @ Restore registers and return


@ show the sequence in R0, use a call to printf in libc to do the printing, a useful function when debugging 
showseq: 			@ Input: R0 = pointer to a sequence of 3 int values to show
	@ COMPLETE THE CODE HERE (OPTIONAL)
	
	PUSH {LR}           @ save return address
	PUSH {R0-R3}        @ save working registers
	LDR R1, [R0]        @ load first 3 elements
	LDR R2, [R0, #4]
	LDR R3, [R0, #8]
	BL  printf          @ printing sequence
	POP {R0-R3}
	POP {PC}
	
	
@ =============================================================================

.data

@ constants about the basic setup of the game: length of sequence and number of colors	
.equ LEN, 3
.equ COL, 3
.equ NAN1, 8
.equ NAN2, 9

@ a format string for printf that can be used in showseq
f4str: .asciz "Seq:    %d %d %d\n"

@ a memory location, initialised as 0, you may need this in the matching fct
n: .word 0x00
	
@ INPUT DATA for the matching function
.align 4
secret: .word 1 
	.word 2 
	.word 1 

.align 4
guess:	.word 3 
	.word 1 
	.word 3 

@ Not strictly necessary, but can be used to test the result	
@ Expect Answer: 0 1
.align 4
expect: .byte 0
	.byte 1

.align 4
secret1: .word 1 
	 .word 2 
	 .word 3 

.align 4
guess1:	.word 1 
	.word 1 
	.word 2 

@ Not strictly necessary, but can be used to test the result	
@ Expect Answer: 1 1
.align 4
expect1: .byte 1
	 .byte 1

.align 4
secret2: .word 2 
	 .word 3
	 .word 2 

.align 4
guess2:	.word 3 
	.word 3 
	.word 1 

@ Not strictly necessary, but can be used to test the result	
@ Expect Answer: 1 0
.align 4
expect2: .byte 1
	 .byte 0

