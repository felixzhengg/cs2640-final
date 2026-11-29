
# CS 2640 - Wordle Final Project
# Spencer Davis, Felix Zheng, Aniket Subramanian, Jesston Li
# All code combined version
#
# Spencer: UI, menu, game flow, attempts, win/loss, replay
# Felix: Dictionary and random word selection
# Aniket: Guess input and length validation
# Jesston: Guess comparison, letter feedback, win detection
#
# INTEGRATION:
# select_word: puts selected word address in $s3
# get_guess: reads valid guess into 'guess' buffer
# check_guess: returns $v0 = 1 if won, 0 otherwise
# $s0: Spencer's attempt counter


# ==================================================
# PART 4 - JESSTON: GUESS COMPARISON MACRO
# Original green/yellow algorithm preserved
#
# INTEGRATION CHANGE:
# Use move for secret word because $s3 already contains the address selected by Felix.
# ==================================================

# Part 4 - Guess Comparison and Feedback; Jesston
# Macro (guess comparison & feedback)
# $v0 = 1 means you won, 0 otherwise
# INTEGRATION: %secretWord is a register holding an address, not a named label
.macro compareGuess(%secretWord, %guessWord) #define reusable comparison code; MARS expands at each call
    move $a0, %secretWord #copies Felix's selected secret-word into the argument register $a0
    la $a1, %guessWord # loads the address of Aniket's guess buffer into $a1
    la $a2, feedbackStr # loads the output buffer used for the five feedback symbols
    la $a3, usedSlots # load the five-byte array marking secret letters already matched

    # First pass: exact matches = G, i = 0
    li $t0, 0 # resets the letter index to position 0
    # number of greens with 0
    li $t9, 0 # starts the count of correctly positioned letters at zero

#exact/correct matches marked with "G" for green
greenLoop:# first pass through the secret and guessed letters
    beq $t0, 5, yellowStart # after five letters, start misplaced-letter pass

    add $t1, $a0, $t0 # calculate address of secret-word character at index i
    # secret word character, #t1 is the start of the word + i
    lb $t2, 0($t1)       # secret character, load the secret word character at index i

    add $t1, $a1, $t0 # calculate the address of guessed character at index i
    #guess word character
    lb $t3, 0($t1)       # guessed character, load guess character at index i

    # default/incorrect letter representation, since "G" represents green, "-" will represent gray
    li $t4, '-'          # default: absent # default: absent; default feedback to unmatched
    #slots
    li $t5, 0           # slot unused; marks the corresponding secret-letter slot as unused

    bne $t2, $t3, saveSlot # skip green-marking when the two letters differ

    # correct letters are marked G
    li $t4, 'G' # mark a letter in the correct poisition
    # used a slot
    li $t5, 1 # reserve the matched secret-letter slot
    addi $t9, $t9, 1 # increase the number of correctly positioned letters

saveSlot: # saves the feedback symbol and matching-slot status
    add $t1, $a2, $t0 # point to the current feedback character
    # stores the result for the feedback
    sb $t4, 0($t1) # saves "G" or "-" in the feedback array

    add $t1, $a3, $t0 # points to the used-slot byte for the position
    # stores the used slot
    sb $t5, 0($t1) # save whether the matching secret slot is occupied

    addi $t0, $t0, 1 # move to the next guessed-letter position
    j greenLoop # repeat first-pass checking for next letter

    # second pass: misplaced letters = Y
#correct but misplaced letters are marked as "Y" representing yellow
# i = 0 again
yellowStart: # sets up the second pass for the misplaced letters
    # i = 0
    li $t0, 0 # reset the letter index to position 0

yellowOuter:#visit each guessed letter that is not marked green
    beq $t0, 5, finalizeComparison # end comparison after checking all five guess positions

    add $t1, $a2, $t0 # point to the current feedback character
    # secret word character, $t1 is the start of the word + i
    lb $t2, 0($t1)    # read the feedback symbol for the current position
    # skips letters that are already marked as green "G"
    beq $t2, 'G', finalOuter    # green matches are finalized, skip them

    add $t1, $a1, $t0 # calculate the address of guessed character at index i
    # guess word character
    lb $t3, 0($t1) # load the guessed character

    # x = 0, represents the index for the secret word
    li $t4, 0 # start searching the secret word at index zero

yellowInner:    #find remianing matching letter in the secret word
    beq $t4, 5, finalOuter # no remaining matching secret letter is found

    add $t5, $a3, $t4 # address a used-slot marked in the secret word
    lb $t6, 0($t5) # reads whether this secret-letter slot has been used
    # skips used slots for secret word, means characters that are already mraked are skipped
    bnez $t6, finalInner # skip a secret slot that is already matched

    add $t6, $a0, $t4 # calculates secret-word character address at index x
    # secret word character with its "x" index
    lb $t7, 0($t6)    # reads the canidate secret letter
    bne $t3, $t7, finalInner # continue search when characters do not match

    # Correct letter, wrong position, marks the letter yellow and used
    li $t2, 'Y' # mark a matching letter which appears in another position
    add $t1, $a2, $t0 # points to the current feedback character
    sb $t2, 0($t1) # write the yellow feedback symbol

    li $t6, 1 # sets a used-slot marker to one; used slot with index
    sb $t6, 0($t5) # prevent matching the secret position again
    j finalOuter # yellow match found, advance to next guessed letter

finalInner: # tries the next secret-word character
    addi $t4, $t4, 1 # examines the next secret-letter position
    j yellowInner # continues the search for misplaced match

finalOuter: # advances to the next guessed character
    addi $t0, $t0, 1 # move to the next guessed- letter position
    j yellowOuter # repeat the misplaced-letter check

# prints feedback and checks if the user won when the guess is marked all green
finalizeComparison: # print five feedback symbols, compute win condition
    # null terminate feedback; stops the print right after printing the feedback string by adding null
    sb $zero, 5($a2) # terminate the five character feedback string

    # INTEGRATION CHANGE: Print feedback label and result separately
    li $v0, 4 # select print-string syscall
    # prints feedback text and string
    la $a0, feedbackText # use the label describing the feedback
    syscall # run print-string syscall using $a0

    li $v0, 4 # select print-string syscall
    la $a0, feedbackStr # print newline after feedback
    syscall # run the print-string syscall using $a0

    li $v0, 4 # select print-string syscall
    la $a0, feedbackNewline # printn newline after feedback
    syscall # run print-string syscall using $a0

    # Return 1 if all 5 letters correct, otherwise return 0
    # $v0 = 1 (win) if all 5 slots marked gren "G", else 0 (nothing, continues with ui interface)
    seq $v0, $t9, 5 # return 1 when all five slots are green, otherwise 0
.end_macro # finish the reusable comparison macro

# ==================================================
# SHARED DATA SECTION
# Data from all four contributors
# ==================================================

.data # begin data segment with strings and arrays

# PART 1 - SPENCER: UI STRINGS

welcome: .asciiz "\n==============================\n       WORDLE\n==============================\n" # store null-terminated text for welcome

menuText: .asciiz "\n1. Play Wordle\n2. Instructions\n3. Exit\nChoose an option (1-3): " # store null-terimanted text for menuText

# UI CHANGE: Explain feedback symbols and lowercase requirement
instructions: .asciiz "\nGuess the secret five-letter word in six tries.\nUse lowercase letters only.\nG = Correct letter, correct position\nY = Correct letter, wrong position\n- = No match (absent or extra repeated letter)\nOnly five-character guesses use an attempt.\n"
# store text for instructions
invalidMenu: .asciiz "\nInvalid menu option. Please choose 1, 2, or 3.\n"
# store text for invalidMenu
startText: .asciiz "\n--- NEW GAME ---\n"
# store text for startText

# UI CHANGE: Remind players to use lowercase
feedbackGuide: .asciiz "Use lowercase letters only.\nG = correct spot, Y = wrong spot, - = no match\n"
#store text for feedbackGuide

attemptText: .asciiz "\nAttempt " # store text for attemptText

ofSix: .asciiz " of 6\n" # store text for ofSix

winText: .asciiz "\nYou guessed the word! You win!\n" # store text for winText

loseText: .asciiz "\nNo attempts left. Game over!\n" # Store text for loseText

# UI CHANGE: Answer reveal message
answerText: .asciiz "The secret word was: " # store text for answerText

# UI CHANGE: Clearer replay options
replayText: .asciiz "\n1. Play Again\n2. Main Menu\nChoose an option (1-2): " # store text for replayText

invalidReplay: .asciiz "\nPlease enter 1 or 2.\n" # store text for invalidReplay

byeText: .asciiz "\nThanks for playing!\n" # store text for byeText


# PART 2 - FELIX: WORD DICTIONARY

#FELIX: Original dictionary notes preserved from dictionary_word_selection.asm
# Part 2: Dictionary & Word Selection; Felix

word1: .asciiz "spawn" # store text for word(1,2,3,4,5)
word2: .asciiz "apple"
word3: .asciiz "table"
word4: .asciiz "house"
word5: .asciiz "chair"

# align word_list for word_addressed instructions
.align 2 # align the word pointer array to a four-byte boundary
# array which contains the addresses of the words
word_list: .word word1, word2, word3, word4, word5 
# store the addresses of the available secret words as 32-bit values


# PART 3 - ANIKET: GUESS INPUT
# ANIKET - ORIGINAL STANDALONE NOTES
# original validator included hardcoded-word comparison, removed during integration as
# Jesston supplied the complete feedback algorithm, essentially giving a space of 8 bytes
# this is the reason why MIPS gives inputs like 112, 97, 15 etc, the 10 is th eenter key
# and 0 is just at the end, i had 8 to test for 6 letters, but this allows for checking
# how many bytes the user inputs
# INTEGRATION NOTE: this current guess buffer is 32 bytes, not 8
#Longer than 5 letters
#moves to next byte
#Increases length by 1
#If the length (t1) is not equal to t3, jump to invalid
#guess in s0
#answer in s1
# branch after looping 5 letters
#address of guess[i]
#loads byte of guess[i] to $t2
# address of answer[i]
#loads byte of guess[i] to $t3
#Different number, input a .
#moves to next byte
#jesston so i kind off forgor that u havd to do the direct comparisons for the letters, i kind of made it as a bseline. Read up on lb (load bytes) and yea go from there.
#Heres a summary tho:
# So far, . is incorrect and | is exact. We need some indicator of it being a correct byte in the wrong place
# lb $t2, 0($t1)  = load byte: copy the one byte whose address is in $t1 into $t2
# address of letter i = start of word + i  (add $t1, $s0, $t0)
# sb = store byte, the reverse: write a register's byte into memory
# NOTE: The current version uses G/Y/- and returns to Spencer's game loop.

# UI CHANGE: Clarify lowercase requirement in prompt
prompt: .asciiz "Enter a five-letter word (lowercase only): \n" # store text for prompt

error: .asciiz "Invalid. Must be exactly five letters. \n" # store text for error

# INTEGRATION CHANGE:
# Increased input buffer from 8 to 32 bytes
guess: .space 32 # reserve 32 bytes for user-entered guess


# PART 4 - JESSTON: FEEDBACK DATA

# INTEGRATION CHANGE:
# Changed .ascii to .asciiz
feedbackText: .asciiz "Guess Result: " # store text for feedbackText

feedbackStr: .space 6 # reserve six bytes for five syymbols plus a null terminator
usedSlots: .space 5 # reserve five bytes to track already matched secret letters
feedbackNewline: .asciiz "\n" # store null-terminated text for feedbackNewline


# ==================================================
# PART 1 - SPENCER: MAIN UI AND GAME FLOW
#
# Original menu, game loop, win/loss, replay kept.
# Removed temporary stub procedures.
# ==================================================

.text # begin executeable instructions segment
.globl main # expose main as program entry point

main: # program starts here
    # display welcome screen
    li $v0, 4 # select print-string syscall
    la $a0, welcome # put the address of welcome in print-string argument
    syscall # run print-string syscall using $a0

main_menu: # display options and read a selection
    # display main menu
    li $v0, 4 # select print-string syscall
    la $a0, menuText # put the address of menuText in print-string argument
    syscall # run the print string syscall using $a0

    # read menu choice
    li $v0, 5 # select read-integer syscall
    syscall # read integer from input, result in $v0

    beq $v0, 1, start_game # branch when compared values are equal
    beq $v0, 2, show_instructions # branch when compared values are equal
    beq $v0, 3, exit # branch when compared values are equal

    # invalid menu choice
    li $v0, 4 # select print-string syscall
    la $a0, invalidMenu # put the address of invalidMenu in the print-string argument
    syscall # run the print-string syscall using $a0
    j main_menu # jump directly to main_menu

show_instructions: # print rules, return to menu
    li $v0, 4 # select print-string syscall
    la $a0, instructions # put address of instructions into print-string argument
    syscall # run print-string syscall via $a0
    j main_menu # jump directly to main_menu

start_game: # begin/restart new Wordle game
    li $v0, 4 # print-string syscall
    la $a0, startText # put address of startText in print-string argument
    syscall # run print-string syscall via $a0

    # UI CHANGE: Display feedback guide
    li $v0, 4
    la $a0, feedbackGuide
    syscall # run print-string syscall via $a0

    # FELIX: Select random secret word
    jal select_word # call procedure select_word, saves return address in $ra

    # SPENCER: Reset attempt counter
    li $s0, 0 # reset valid-attempt counter to zero

game_loop: # run one guess attempty while attempts remain
    # check six-attempt limit
    li $t0, 6 #set max allowed guesses
    bge $s0, $t0, game_lost # branch when first value is >= to second value

    # print attempt number
    li $v0, 4 # select print-string syscall
    la $a0, attemptText # put address of attemptText in print-string argument
    syscall # run print-string syscall via $a0

    li $v0, 1 # print-integer syscall
    addiu $a0, $s0, 1 # display one-based attempt # instead of zero-based counter
    syscall # run print-string syscall via $a0

    li $v0, 4 # print-string syscall
    la $a0, ofSix # put address of ofSix in print-string argument
    syscall # run print-string syscall via $a0

    # ANIKET: Get valid five-letter guess
    jal get_guess # call procedure get_guess, save return address in $ra

    # JESSTON: Compare and display feedback
    jal check_guess # call procedure check_guess, save return address in $ra

    # SPENCER: Save result
    move $s1, $v0 # save whether the guess won before changing $v0

    # Count valid attempt
    addiu $s0, $s0, 1 # increase attempts after valid guess was checked

    # Check win condition
    bne $s1, $zero, game_won # branch if compared values differ

    # Continue game
    j game_loop # jump to game_loop

game_won: # handle success and offer replay
    li $v0, 4 # print-string syscall
    la $a0, winText # adress of winText in print0-string arg
    syscall # print-string syscall via $a0
    j replay_prompt # jump to replay_prompt

game_lost: # handle loss, display answer, offer replay
    li $v0, 4 # print-string syscall
    la $a0, loseText # address of loseText in print-string arg
    syscall # print-string syscall via $a0

    # UI CHANGE: Reveal secret word after losing
    li $v0, 4 # print-string syscall
    la $a0, answerText # address of answerText in print-string arg
    syscall # print-string syscall via $a0

    li $v0, 4 # print-string syscall
    move $a0, $s3 # give print-string selected secret word address
    syscall # print-string syscall via $a0

    # UI CHANGE: Add newline after secret word
    li $v0, 4 # print-string syscall
    la $a0, feedbackNewline # put address of feedbackNewline in print-string arg
    syscall # print-string syscall via $a0

replay_prompt: # ask player to restart or return to menu
    li $v0, 4 # print-string syscall
    la $a0, replayText # put address of replayText in print-string arg
    syscall # print-string syscall via $a0

    li $v0, 5 # read-integer syscall
    syscall # read int from input, result to $v0

    beq $v0, 1, start_game  # branch when compared values are equal
    beq $v0, 2, main_menu   # ^

    li $v0, 4 # print-string syscall
    la $a0, invalidReplay # put address of invalidReplay in print-string argument
    syscall # print-string syscall via $a0
    j replay_prompt # jump to replay_prompt

exit: # terminate program
    li $v0, 4 # print-string syscall
    la $a0, byeText # put address of byeText in print-string arg
    syscall # print-string syscall via $a0

    li $v0, 10 # exit syscall
    syscall # exit program


# ==================================================
# PART 2 - FELIX: DICTIONARY AND WORD SELECTION
#
# Original selection algorithm unchanged.
# Selected word address stored in $s3.
# ==================================================

#FELIX: Original procedure comments retained
#Generate random number from 0 through 4
select_word: # Felix selects one of five dictionary entries
    # Random number from 0 to 4
    li $v0, 42 # bounded random-integer syscall
    li $a0, 0 # set first syscall or procedure argument
    li $a1, 5 # set second argument (string Length/random upper bound)
    syscall # generate random index into dictionary

    # Convert index to byte offset; convert word number into byte offset
    sll $t0, $a0, 2 # multiple word index by four to obtain byte offset

    # Load selected word address; find selected word's address in word_list
    la $t1, word_list # point to array of secret-word addresses
    add $t1, $t1, $t0 # add the two source registers to calculate the address or value
    # store  selected word's address in $s3
    lw $s3, 0($t1) # read 32-bit word from calculated memory address

    # return to start_game
    jr $ra # return to caller using address in $ra


# ==================================================
# PART 3 - ANIKET: GUESS INPUT AND VALIDATION
#
# INTEGRATION CHANGES:
# Renamed original main to get_guess.
# Renamed length check to check_length.
# Removed hardcoded "spawn" comparison.
# Return with jr $ra instead of exiting.
# Added null-byte check and length-limit fix.
# ==================================================

# ANIKET: Original input-validation notes retained below
# Part 3 - Guess validation; Aniket
get_guess: # Aniket receives valid five-character guess
read_guess: # re-prompt if previous input was invalid
    # Prompt player
    li $v0, 4 # print-string syscall
    la $a0, prompt # put address of prompt in print-string arg
    syscall # print-string syscall via $a0

    # Read input string
    li $v0, 8 # read-string syscall
    la $a0, guess # put address of guess in print-string arg
    li $a1, 32 # set second arg (string legnth/random upper bound)
    syscall # read user's input string into guess buffer

    # Count input characters; count letters in a guess
    la $t0, guess # load start address of input buffer
    li $t1, 0 # initialize number of characters read

count_guess: # count input bytes until newline or null terminator
    lb $t2, 0($t0) # read one byte from memory into a register

    # Stop counting at newline or null
    beq $t2, 10, check_length # branch when compared values are equal
    beq $t2, $zero, check_length # ^

    # Reject sixth character
    bge $t1, 5, invalid_guess # branch when first value >= second value

    addi $t0, $t0, 1 # advance to next input or feedback character
    addi $t1, $t1, 1 # increase counted input length by one
    j count_guess # jump to count_guess

#Original check_guess label renamed to check_length for integration
# when enter is typed, finish counting
#t3 is five, the supposed length of input
check_length: # confirm guess has exaclty five characters
    # Must contain exactly 5 characters
    li $t3, 5 # set required guess length
    bne $t1, $t3, invalid_guess # branch when compared values differ

    # Valid guess: return to main game
    jr $ra # return to caller using address in $ra

# original invalid label renamed to invalid_guess to avoid conflict
invalid_guess: # show error and retry without using an attempt
    li $v0, 4 # print-string syscall
    la $a0, error # put address of error in print-strign arg
    syscall # print-string syscall via $a0

    # Try again without consuming attempt
    j read_guess # jump to read_guess


# ==================================================
# PART 4 - JESSTON: COMPARISON PROCEDURE
#
# INTEGRATION CHANGES:
# Uses $s3 from Felix instead of secretWord label.
# Uses guess buffer from Aniket.
# Calls Jesston's original comparison macro.
# Returns win result to Spencer in $v0.
# ==================================================

# Jesston original check_guess invokes compareGuess macro
#Integration: pass $s3 (Felix) and guess (Aniket)
check_guess: # Jesston computes feedback and win result
    compareGuess($s3, guess) # expand Jesston's comparison macro with selected word and input buffer
    jr $ra # return to caller using address in $ra
