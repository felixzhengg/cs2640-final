# CS 2640 Final Project: Wordle

Group 6: Felix Zheng, Aniket Subramanian, Jesston Li, Spencer Davis

## PURPOSE

Wordle is a text-based game written in MIPS Assembly for CS 2640 intended to model after the original "Wordle" game by The New York Times. The program randomly selects a five-letter word and gives the player 6 attempts to guess it. After each guess, the program gives feedback to the user regarding which letters are correct, in the wrong spot, or are absent. 

## HOW TO USE

### Running the Program
This project is intended to run in the MARS MIPS simulator.

Open the integrated .asm file in MARS and assemble it by clicking:
Run -> Assemble

Then start the program by clicking:
Run -> Go

The program will display a numbered menu upon running. Enter 1 to begin a game, 2 to read the instructions, or 3 to exit the program.

When playing, the user must enter a guess containing exactly five lowercase letters. Any other input will be flagged as invalid and will be rejected. These attempts will not use an attempt.

The program displays feedback using the following characters:
- 'G': representing the color Green, indicating a correct letter in the correct position.
- 'Y': representing the color Yellow, indicating a correct letter in the incorrect position.
- '-': representing the color Grey, indicating an incorrect letter that does not appear in the word.

The player wins by correctly identifying the word within six attempts. After winning or losing, the player may choose to start another game or return to the main menu.

