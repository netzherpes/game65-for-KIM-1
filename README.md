# game65 for KIM-1
## GAME (General Algorithmic Micro Expression) a lost programming language from 1978. 
### a VTL like programming language for the KIM-1 computer.
![titlepic](https://netzherpes.de:443/content/images/20261206112447-gm65.png)


![ASCII1978](https://netzherpes.de:443/content/images/20261206113741-gmp68.png)

GAME was developed by Hiroshi Onishi and published in the Japanese magazine ASCII on page 66 of the July 1978 issue.

There's not a lot of information on the net about a 50 year old forgotten programming language, but here you also find some infos: <br>[https://github.com/zu2/BASICMASTER/blob/main/GAME-CC1/about-GAME.md](https://github.com/zu2/BASICMASTER/blob/main/GAME-CC1/about-GAME.md)
<br>[https://web.archive.org/web/20240811011448/https://telmic.exblog.jp/30174191/](https://web.archive.org/web/20240811011448/https://telmic.exblog.jp/30174191/)

And as so often Dave Hassler found a 6800 version, found the original article and used google translate to get a climps of whats it all about: The language is quiet similar to VTL (very tiny language) but a lot faster.
Then Dave found the PET version, the AppleII version, did a decompile and got it running on his homebrew 6502 computer.

## Usage
Load the provided files to adress $2000

Start entering the program with line numbers,
run the program with `#=1`

```
COMMANDS:

BASIC		GAME		EXAMPLE		MEANING
-----		----		-------		-------
LIST		0				List program
LIST FROM	ln/		200/		List from line 200
RUN		#=1				Run from beginning
NEW		&=0				Set prog. cntr. to start
SEARCH END	==				Set prog cntr to EOF mark
SET TOP RAM	*=n		*=$A0FF		Set top of user RAM
CHANGE PROG.	=n		=$1000		Set PG cntr to addr, and
						  set PG end to first addr
						  from there.
STATEMENTS:

BASIC		GAME		EXAMPLE		MEANING
-----		----		-------		-------
PRINT		?=n				Output an expression
PRINT RIGHT	?(m)=n				Output right justified
PRINT 4 HEX	??=n				Print decimal as hhhh
PRINT 2 HEX	?$=n				Print decimal as hh
PRINT CHR$	$=n				Print char, ASCII=n
TAB		,=n		,=5		Output 5 spaces
CRLF		/				Output a line feed/carr ret
PRINT "xxx"	"string"			Output enclosed string

INPUT		v=?				Numeric input to a variable
		v=$				Char/ASCII in to a variable
LET		v=expr		A=27*B+C	Numeric assignment
IF		;=expr		;=K=0		Condition tests expression
						  true - next statement
						  false - next line
GOTO		#=ln		#=300		Jumps to the line number
GOSUB		!=ln		!=700		Jumps to subroutine, pushes
						  return line # onto stack
RETURN		]				Ends a subroutine
END/STOP	#=-1				Halts execution and/or ends
						  program, interpreter crashes
						  if not present
CALL		>=addr		>=$E1D1		JSR to address given
FOR-TO		v=m,n		I=1,10		Starts loop, set loop params
NEXT (STEP)	@=expr		@=I+1		Close of loop, increment
DO		@		@		Marks start of loop
UNTIL		@=(expr)	@=(K=0)		Closes loop, sets condition
SET RND		'=n		'=A, '=2345	Seed PNRG
REM				10*REMARK	Any character immediately
						  followint the line #

FUNCTIONS:

BASIC		GAME		EXAMPLE		MEANING
-----		----		-------		-------
RND		v='n		A='6		E.g., generate number 1-6, assign
MOD		v=%(expr), X=%	A=%(C/B)	Returns remainer of division
	
================================================

NUMBERS

Line numbers: 1 - 32767
Decimal numbers: -32768 - 0 - 32767
Hexadecimal numbers: $0000 - $FFFF : $2E, $3F1
65535 = -1 = $FFFF

ARITHMETIC

ARITHMETIC OPERATORS:  +  -  *  /

Order of Operation: left-to-right, but expressions in parentheses have priority.

BASIC		GAME		EXAMPLE		MEANING
-----		----		-------		-------
NEGATE		-expr		B=-A		Negate a number or expr.
ABS		+expr		X=+(Y-Z)	Absolute value of expr.
AND		&		A=$DE&$7F	Logical AND
OR		.		X=128.65	Logical OR
XOR		!		Z=170!44	Logical Exclusive OR

ARRAYS

Indirect 2-byte variables: variable-name(n)  e.g.  A(3), B(J+2)
  n is an arithmetic expression. The 2 bytes at the address given by
  (the variable's value + 2*n).

Indirect 1-byte variables: variable-name:n)  e.g.   C:3), Z:-2)
  The 1 byte at the address given by (the variable's value + n).

```
-----

update: in the PET version of GAME the $ command works like GET in the MSBASIC4 (if no key is pressed the input value is 0) and in a the 6800 version $ works like GET on the KIM (waiting for user input).
You find a switch in the sourcecode where you can decide yourself which version you want. The "get like PET" version does not work in an emulator, so the provided compiled files are the working ones.

Have fun !

webdoc
