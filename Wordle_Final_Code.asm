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
    li $t0, 0
    li $t9, 0 # count of green letters

greenLoop:
    beq $t0, 5, yellowStart # after five letters, start misplaced-letter pass

    add $t1, $a0, $t0
    lb $t2, 0($t1)       # $t2 = secret[i]

    add $t1, $a1, $t0
    lb $t3, 0($t1)       # $t3 = guess[i]

    # default/incorrect letter representation, since "G" represents green, "-" will represent gray
    li $t4, '-'          # default: absent
    li $t5, 0           # slot unused

    bne $t2, $t3, saveSlot # skip green-marking when the two letters differ

    # correct letters are marked G
    li $t4, 'G'
    li $t5, 1 # reserve the matched secret-letter slot
    addi $t9, $t9, 1 # increase the number of correctly positioned letters

saveSlot: # saves the feedback symbol and matching-slot status
    add $t1, $a2, $t0
    sb $t4, 0($t1) # saves "G" or "-" in the feedback array

    add $t1, $a3, $t0
    sb $t5, 0($t1) # save whether the matching secret slot is occupied

    addi $t0, $t0, 1
    j greenLoop

    # second pass: misplaced letters = Y
    # only secret letters not already used by a G or Y can match, so repeated letters aren't double counted
yellowStart:
    li $t0, 0 # reset the letter index to position 0

yellowOuter:#visit each guessed letter that is not marked green
    beq $t0, 5, finalizeComparison # end comparison after checking all five guess positions

    add $t1, $a2, $t0
    lb $t2, 0($t1)    # read the feedback symbol for the current position
    beq $t2, 'G', finalOuter    # green matches are finalized, skip them

    add $t1, $a1, $t0
    lb $t3, 0($t1) # load the guessed character

    # x = 0, represents the index for the secret word
    li $t4, 0

yellowInner:    #find remaining matching letters in the secret word
    beq $t4, 5, finalOuter # no remaining matching secret letter is found

    add $t5, $a3, $t4 # address a used-slot marked in the secret word
    lb $t6, 0($t5)
    bnez $t6, finalInner # skip a secret slot that is already matched

    add $t6, $a0, $t4 # calculates secret-word character address at index x
    lb $t7, 0($t6)    # reads the candidate secret letter
    bne $t3, $t7, finalInner # continue search when characters do not match

    # Correct letter, wrong position, marks the letter yellow and used
    li $t2, 'Y' # mark a matching letter which appears in another position
    add $t1, $a2, $t0
    sb $t2, 0($t1) # write the yellow feedback symbol

    li $t6, 1
    sb $t6, 0($t5) # prevent matching the secret position again
    j finalOuter # yellow match found, advance to next guessed letter

finalInner: # tries the next secret-word character
    addi $t4, $t4, 1
    j yellowInner

finalOuter: # advances to the next guessed character
    addi $t0, $t0, 1
    j yellowOuter

# prints feedback and checks if the user won when the guess is marked all green
finalizeComparison:
    # null terminate feedback string
    sb $zero, 5($a2) # terminate the five character feedback string

    # Print the feedback result
    li $v0, 4 
    la $a0, feedbackText 
    syscall 

    li $v0, 4
    la $a0, feedbackStr
    syscall

    li $v0, 4
    la $a0, feedbackNewline
    syscall

    # Return 1 if all 5 letters correct, otherwise return 0
    seq $v0, $t9, 5 # return 1 when all five slots are green, otherwise 0
.end_macro

# ==================================================
# SHARED DATA SECTION
# Data from all four contributors
# ==================================================

.data

# SPENCER: UI STRINGS

welcome: .asciiz "\n==============================\n       WORDLE\n==============================\n"

menuText: .asciiz "\n1. Play Wordle\n2. Instructions\n3. Exit\nChoose an option (1-3): "

instructions: .asciiz "\nGuess the secret five-letter word in six tries.\nUse lowercase letters only.\nG = Correct letter, correct position\nY = Correct letter, wrong position\n- = No match (absent or extra repeated letter)\nOnly valid five-character guesses use an attempt.\n"
invalidMenu: .asciiz "\nInvalid menu option. Please choose 1, 2, or 3.\n"
startText: .asciiz "\n--- NEW GAME ---\n"

feedbackGuide: .asciiz "Use lowercase letters only.\nG = correct spot, Y = wrong spot, - = no match\n"

attemptText: .asciiz "\nAttempt "

ofSix: .asciiz " of 6\n"

winText: .asciiz "\nYou guessed the word! You win!\n" 

loseText: .asciiz "\nNo attempts left. Game over!\n" 

answerText: .asciiz "The secret word was: "

replayText: .asciiz "\n1. Play Again\n2. Main Menu\nChoose an option (1-2): "

invalidReplay: .asciiz "\nPlease enter 1 or 2.\n"

byeText: .asciiz "\nThanks for playing!\n"

# Buffer used to safely read menu selections
menuInput: .space 32

# FELIX: WORD DICTIONARY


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
prompt: .asciiz "Enter a five-letter word (lowercase only): \n"

error: .asciiz "Invalid. Enter exactly five lowercase letters. \n"

guess: .space 32 # reserve 32 bytes for user-entered guess

# JESSTON: FEEDBACK DATA

feedbackText: .asciiz "Guess Result: "

feedbackStr: .space 6 # reserve six bytes for five symbols plus a null terminator
usedSlots: .space 5 # reserve five bytes to track already matched secret letters
feedbackNewline: .asciiz "\n"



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

    # Safely read menu choice
    jal read_menu_choice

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

    # Select random secret word (address stored in $s3)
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
    addiu $a0, $s0, 1 # display attempt as 1-6 instead of 0-5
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

    li $v0, 4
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

    jal read_menu_choice

    beq $v0, 1, start_game  
    beq $v0, 2, main_menu   

    li $v0, 4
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

    # Convert index to byte offset
    sll $t0, $a0, 2 # multiply word index by four to obtain byte offset

    # Load selected word address
    la $t1, word_list 
    add $t1, $t1, $t0 
    # store selected word's address in $s3
    lw $s3, 0($t1) 

    # return to start_game
    jr $ra 

# ANIKET: GUESS INPUT AND VALIDATION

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

    # Count input characters
    la $t0, guess # load start address of input buffer
    li $t1, 0 

count_guess: # count input bytes until newline or null terminator
    lb $t2, 0($t0)

    # Stop counting at newline or null
    beq $t2, 10, check_length 
    beq $t2, $zero, check_length 

    # Reject sixth character
    bge $t1, 5, invalid_guess

    addi $t0, $t0, 1
    addi $t1, $t1, 1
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


# wrapper so the macro can be called with jal
check_guess: # Jesston computes feedback and win result
    compareGuess($s3, guess)
    jr $ra

# reads a one-digit menu choice without crashing on letters
read_menu_choice:
    # read input as a string
    li $v0, 8
    la $a0, menuInput
    li $a1, 32
    syscall

    # load the first two characters
    la $t0, menuInput
    lb $t1, 0($t0)
    lb $t2, 1($t0)

    # valid choice must contain exactly one character
    li $t3, 10
    beq $t2, $t3, validate_menu_digit
    beq $t2, $zero, validate_menu_digit
    j invalid_menu_input

validate_menu_digit:
    # first character must be between '0' and '9'
    li $t3, '0'
    blt $t1, $t3, invalid_menu_input

    li $t3, '9'
    bgt $t1, $t3, invalid_menu_input

    # convert ASCII digit into an integer
    addiu $v0, $t1, -48
    jr $ra

invalid_menu_input:
    li $v0, -1
    jr $ra