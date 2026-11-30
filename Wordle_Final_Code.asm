# CS 2640 - Wordle Final Project
# Spencer Davis, Felix Zheng, Aniket Subramanian, Jesston Li

# Spencer: UI, menu, game flow, attempts, win/loss, replay
# Felix: Dictionary and random word selection
# Aniket: Guess input and length validation
# Jesston: Guess comparison, letter feedback, win detection


# GUESS COMPARISON MACRO


# Guess Comparison and Feedback; Jesston
# $v0 = 1 means you won, 0 otherwise
.macro compareGuess(%secretWord, %guessWord) 
    move $a0, %secretWord # copies Felix's selected secret-word into the argument register $a0
    la $a1, %guessWord # loads the address of Aniket's guess buffer into $a1
    la $a2, feedbackStr # loads the output buffer used for the five feedback symbols
    la $a3, usedSlots # load the five-byte array marking secret letters already matched

    # First pass: exact matches = G, i = 0
    li $t0, 0 # resets the letter index to position 0
    # number of greens with 0
    li $t9, 0 # starts the count of correctly positioned letters at zero

# exact/correct matches marked with "G" for green
greenLoop: # first pass through the secret and guessed letters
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
# correct but misplaced letters are marked as "Y" representing yellow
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

yellowInner:    #find remaining matching letters in the secret word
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

    # Print the feedback result
    li $v0, 4 
    la $a0, feedbackText 
    syscall 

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

winText: .asciiz "\nYou guessed the word! You win!\n" 

loseText: .asciiz "\nNo attempts left. Game over!\n" 

# UI CHANGE: Answer reveal message
answerText: .asciiz "The secret word was: " # store text for answerText

# UI CHANGE: Clearer replay options
replayText: .asciiz "\n1. Play Again\n2. Main Menu\nChoose an option (1-2): " # store text for replayText

invalidReplay: .asciiz "\nPlease enter 1 or 2.\n" # store text for invalidReplay

byeText: .asciiz "\nThanks for playing!\n" # store text for byeText


# PART 2 - FELIX: WORD DICTIONARY

#FELIX: Original dictionary notes preserved from dictionary_word_selection.asm
# Part 2: Dictionary & Word Selection; Felix

# store text for word(1,2,3,4,5)
word1: .asciiz "spawn" 
word2: .asciiz "apple"
word3: .asciiz "table"
word4: .asciiz "house"
word5: .asciiz "chair"
word6: .asciiz "grape"
word7: .asciiz "plant"
word8: .asciiz "water"
word9: .asciiz "stone"
word10: .asciiz "bread"
word11: .asciiz "light"
word12: .asciiz "dream"
word13: .asciiz "cloud"
word14: .asciiz "smile"
word15: .asciiz "tiger"
word16: .asciiz "river"
word17: .asciiz "music"
word18: .asciiz "beach"
word19: .asciiz "green"
word20: .asciiz "flame"
word21: .asciiz "clock"
word22: .asciiz "earth"
word23: .asciiz "storm"
word24: .asciiz "brush"
word25: .asciiz "train"

# align word_list for word_addressed instructions
.align 2 # align the word pointer array to a four-byte boundary
# array with addresses of the words
word_list: .word word1, word2, word3, word4, word5, word6, word7, word8, word9, word10, word11, word12, word13, word14, word15, word16, word17, word18, word19, word20, word21, word22, word23, word24, word25

# ANIKET: GUESS INPUT
prompt: .asciiz "Enter a five-letter word (lowercase only): \n" # store text for prompt

error: .asciiz "Invalid. Must be exactly five letters. \n" # store text for error

guess: .space 32 # reserve 32 bytes for user-entered guess

# JESSTON: FEEDBACK DATA

feedbackText: .asciiz "Guess Result: "

feedbackStr: .space 6 # reserve six bytes for five symbols plus a null terminator
usedSlots: .space 5 # reserve five bytes to track already matched secret letters
feedbackNewline: .asciiz "\n" # store null-terminated text for feedbackNewline

# SPENCER: MAIN UI AND GAME FLOW

.text 

main: 
    # display welcome screen
    li $v0, 4 
    la $a0, welcome 
    syscall 

main_menu: # display options and read a selection
    # display main menu
    li $v0, 4 
    la $a0, menuText 
    syscall

    # read menu choice
    li $v0, 5 
    syscall 

    # branch depending on what choice the user picked
    beq $v0, 1, start_game 
    beq $v0, 2, show_instructions 
    beq $v0, 3, exit 

    # invalid menu choice
    li $v0, 4 
    la $a0, invalidMenu 
    syscall 
    j main_menu 

show_instructions: # print rules, return to menu
    li $v0, 4 
    la $a0, instructions 
    syscall 
    j main_menu 

start_game: # begin/restart new Wordle game
    li $v0, 4 
    la $a0, startText 
    syscall 

    # Display feedback guide
    li $v0, 4
    la $a0, feedbackGuide
    syscall 

    # Select random secret word
    jal select_word 

    # Reset attempt counter
    li $s0, 0 

game_loop: # run one guess attempt while attempts remain
    # check six-attempt limit
    li $t0, 6 # set max allowed guesses
    bge $s0, $t0, game_lost 

    # print attempt number
    li $v0, 4 
    la $a0, attemptText 
    syscall 

    li $v0, 1 
    addiu $a0, $s0, 1 # display one-based attempt # instead of zero-based counter
    syscall 

    li $v0, 4 
    la $a0, ofSix 
    syscall 

    # Get valid five-letter guess
    jal get_guess 

    # Compare and display feedback
    jal check_guess

    # Save result
    move $s1, $v0 # save whether the guess won before changing $v0

    # Count valid attempt
    addiu $s0, $s0, 1 # increase attempts after valid guess was checked

    # Check win condition
    bne $s1, $zero, game_won 

    # Continue game
    j game_loop 

game_won: # handle success and offer replay
    li $v0, 4 
    la $a0, winText 
    syscall 
    j replay_prompt 

game_lost: # handle loss, display answer, offer replay
    li $v0, 4 
    la $a0, loseText 
    syscall 

    # Reveal secret word after losing
    li $v0, 4 
    la $a0, answerText 
    syscall 

    li $v0, 4 # print-string syscall
    move $a0, $s3 
    syscall 

    # Add newline after secret word
    li $v0, 4 
    la $a0, feedbackNewline 
    syscall 

replay_prompt: # ask player to restart or return to menu
    li $v0, 4 
    la $a0, replayText 
    syscall 

    li $v0, 5 
    syscall 

    beq $v0, 1, start_game  
    beq $v0, 2, main_menu   

    li $v0, 4 # print-string syscall
    la $a0, invalidReplay 
    syscall 
    j replay_prompt 

exit: # terminate program
    li $v0, 4 
    la $a0, byeText 
    syscall 

    # exit syscall
    li $v0, 10 
    syscall 

# FELIX: DICTIONARY AND WORD SELECTION

#Select a random word to use as the answer
select_word: 
    # Random number from 0 to 24
    li $v0, 42 
    li $a0, 0 
    li $a1, 25 
    syscall 

    # Convert index to byte offset; convert word number into byte offset
    sll $t0, $a0, 2 # multiply word index by four to obtain byte offset

    # Load selected word address; find selected word's address in word_list
    la $t1, word_list 
    add $t1, $t1, $t0 
    # store  selected word's address in $s3
    lw $s3, 0($t1) 

    # return to start_game
    jr $ra 

# ANIKET: GUESS INPUT AND VALIDATION

# Part 3 - Guess validation; Aniket
get_guess: # Aniket receives valid five-character guess
read_guess: # re-prompt if previous input was invalid
    # Prompt player
    li $v0, 4 
    la $a0, prompt 
    syscall 

    # Read input string
    li $v0, 8 
    la $a0, guess 
    li $a1, 32 
    syscall 

    # Count input characters; count letters in a guess
    la $t0, guess # load start address of input buffer
    li $t1, 0 

count_guess: # count input bytes until newline or null terminator
    lb $t2, 0($t0) # read one byte from memory into a register

    # Stop counting at newline or null
    beq $t2, 10, check_length 
    beq $t2, $zero, check_length 

    # Reject sixth character
    bge $t1, 5, invalid_guess # branch when first value >= second value

    addi $t0, $t0, 1 # advance to next input or feedback character
    addi $t1, $t1, 1 # increase counted input length by one
    j count_guess 

check_length:
    # must contain exactly five characters
    li  $t3, 5
    bne $t1, $t3, invalid_guess

    # check that every character is a lowercase letter
    la  $t0, guess
    li  $t1, 0

validate_letters:
    beq $t1, 5, valid_guess

    lb  $t2, 0($t0)

    li  $t3, 'a'
    blt $t2, $t3, invalid_guess

    li  $t3, 'z'
    bgt $t2, $t3, invalid_guess

    addi $t0, $t0, 1
    addi $t1, $t1, 1
    j validate_letters

valid_guess:
    jr $ra

invalid_guess: # show error and retry without using an attempt
    li $v0, 4 
    la $a0, error 
    syscall 

    # Try again without consuming attempt
    j read_guess 


# Jesston original check_guess invokes compareGuess macro
check_guess: # Jesston computes feedback and win result
    compareGuess($s3, guess) # expand Jesston's comparison macro with selected word and input buffer
    jr $ra # return to caller using address in $ra
