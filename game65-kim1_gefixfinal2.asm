;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;                                                                 ;
; GAME65 for the MOS/Commodore KIM-1                              ;
;                                                                 ;
; Original GAME65 for PET by Hitoshi Suzuki                       ;
;   ASCII Magazine, Oct. 1979, Vol 3 #10 (c) 1979 ASCII Publishing ;
; Original GAME for 6800 by Hiroshi Ohnishi                       ;
;                                                                 ;
; KIM-1 port derived from the PET listing and the GS-6 (6850      ;
; ACIA) adaptation by Dave Hassler, 2026.                         ;
;                                                                 ;
; Assemble with 64tass:                                           ;
;     64tass -L game65kim.lst -o game65kim.prg game65-kim1.asm    ;
; (the .prg has a 2 byte load address header; add -b to omit it)  ;
;                                                                 ;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;
; MEMORY USED
;   $0000-$0009   unused
;   $000A-$0089   GAME variables and system pointers
;   $008A-$008C   KIM port work bytes (key buffer etc.)
;   $0100-$017F   GAME stack 2 (GOSUB/FOR/DO)
;   $0180-$01FF   6502 hardware stack
;   $03A0-$03EF   input buffer
;   $03F0-$03F5   number output work area
;   $2000-...     the interpreter
;   $3000-TXTLIM  user program text and data
;
; START:  GO $2000   cold start (clears program area)
;         GO $2003   warm start (keeps program, prints *READY.)
; Ctrl-C while a program runs returns to *READY.
;
; Labels Lxxxx keep the address they had in the PET listing so that
; this source can be compared with the original ROM listing.
;

;--------------------------------------------------------------
; KIM-1 monitor entry points and hardware
;--------------------------------------------------------------
GETCH	= $1E5A		; KIM monitor: get character in A (blocking)
OUTCH	= $1EA0		; KIM monitor: print character in A
SAD	= $1740		; 6530 port A data; PA7 = serial input (idle = 1, start bit = 0)
			; (PA0 is only the TTY/keyboard mode jumper!)
SERBIT	= $80		; PA7 mask
CNTL30	= $17F2		; bit time measured by the monitor (low byte)
CNTH30	= $17F3		; bit time measured by the monitor (high byte)

;--------------------------------------------------------------
; Configuration
;--------------------------------------------------------------
CODE	= $2000		; start of interpreter
TXTBASE	= $3000		; start of user text/RAM area
TXTLIM	= $8000		; first address NOT usable by user text
			; (adjust to your installed RAM)
ECHO	= 1		; 0 = terminal/TTY loop echoes typing itself
			; 1 = echo typed characters in software

INBUF	= $03A0		; input buffer (same as PET version)

KEYBUF	= $8A		; character grabbed during break check (0=none)
TMPCH	= $8B		; temp for GETCHAR
OUTTMP	= $8C		; temp for OUTPUT
IDLB	= $8D		; number of 256-sample blocks that make up ~1 frame
TMOB	= $8E		; retry counter used by SYNC
KEYMODE	= 1		; how v=$ reads a key:
			;  0 = poll serial line PA7 ($1740): real KIM-1 hardware,
			;      returns 0 when no key is waiting
			;  1 = call GETCH and WAIT for a key (like the old GAME);
			;      for emulators (e.g. KIM-1 Simulator) that have no PA0
BRKEN	= 0		; 1 = ANY key stops a running program (checked after each
			;     statement, only with KEYMODE=0). Off by default because
			;     it would also stop programs that read keys with v=$.

	* = CODE

;--------------------------------------------------------------
; Entry points
;--------------------------------------------------------------
	JMP COLD	; $2000 cold start
	JMP WARM	; $2003 warm start

WARM	JSR CALIB
	JMP MAIN

COLD	JSR CALIB
	JSR WELCOME

START	LDA #<TXTBASE	; start of user RAM (was $0C5A on the PET)
	STA $84
	STA $56
	LDA #>TXTBASE
	STA $85
	STA $57
	LDA #$FF	; store 'END OF PROGRAM' marker
	LDY #$00	; at start of user RAM
	STA ($56),Y
	CLD
	LDA #$DF	; mask used by BIT $0A (tests for 0 or space)
	STA $0A
	LDA #<TXTLIM	; top of RAM
	STA $5E
	LDA #>TXTLIM
	STA $5F
	LDA #$00
	STA KEYBUF
MAIN	LDX #$FF
	TXS		; reset stack pointer
	LDX #$7F
	STX $0B		; stack-2 pointer
	LDX #$07	; print CR, '*READY.'
L0435	LDA READY,X
	JSR OUTPUT
	DEX
	BPL L0435
L043E	JSR L05BE
	BCS L048D
	JSR CR_LF
	JSR EXCSTD
	BEQ MAIN
L044B	JSR L04D7
L044E	BMI MAIN
L0450	LDA ($40),Y
	CMP #$20
	BNE L046E
	JSR INCY
	BNE L0474
	INY
	LDA ($40),Y
	BMI MAIN
	TYA
	CLC
	ADC $40
	STA $40
	BCC L046A
	INC $41
L046A	LDY #$02
	BNE L0450
L046E	JSR L04EE
	JMP L044E
L0474	LDA $40
	STA $48
	LDA $41
	STA $49
	JSR L04DF
	BMI MAIN
	LDA $48
	CMP $40
	LDA $49
	SBC $41
	BCC L0450
	BCS L044B
L048D	STY $4A
	STA $50
	STX $51
	CPX #$00
L0495	BMI MAIN
	ORA $51
	BEQ L04A2
	LDA INBUF,Y
	CMP #$2F
	BNE L04FF
L04A2	JSR L04D7
L04A5	JSR CR_LF
	JSR L04AE
	JMP L04A5
L04AE	LDY #$00
	LDA ($40),Y
	BMI L0495
	TAX
	INY
	TYA
	PHA
	LDA ($40),Y
	JSR L0AD0
	PLA
	TAY
	INY
	JSR L0B79
	TYA
	CLC
	ADC $40
	STA $40
	BCC L04CD
	INC $41
L04CD	RTS
L04CE	LDY #$01
L04D0	INY
	LDA ($40),Y
	BNE L04D0
	INY
	RTS
L04D7	LDA $84
	LDY $85
L04DB	STA $40
	STY $41
L04DF	LDY #$01
	LDA ($40),Y
	CMP $50
	DEY
	LDA ($40),Y
	BMI L04FE
	SBC $51
	BCS L04FC
L04EE	JSR L04CE
	TYA
	CLC
	ADC $40
	LDY $41
	BCC L04DB
	INY
	BCS L04DB
L04FC	INY
	INY
L04FE	RTS
L04FF	LDY #$00
	LDA ($56),Y
	CMP #$FF
	BNE L0495
	JSR L04D7
	BMI L054E
	LDY #$00
	LDA ($40),Y
	CMP $51
	BNE L054E
	INY
	LDA ($40),Y
	CMP $50
	BNE L054E
	JSR L04CE
	LDA $40
	STA $44
	LDA $41
	STA $45
L0526	LDX #$00
	LDA ($44),Y
	STA ($44,X)
	TYA
	CLC
	ADC $44
	LDX $45
	BCC L0535
	INX
L0535	CMP $56
	BNE L053D
	CPX $57
	BEQ L0546
L053D	INC $44
	BNE L0526
	INC $45
	JMP L0526
L0546	LDA $44
	STA $56
	LDA $45
	STA $57
L054E	LDX $4A
	LDY #$03
	LDA INBUF,X
	BEQ L05AB
L0557	INY
	INX
	LDA INBUF,X
	BNE L0557
	CLC
	TYA
	ADC $56
	LDX $57
	BCC L0567
	INX
L0567	PHA
	CMP $5E
	TXA
	SBC $5F
	BCS L05AE
	LDA $56
	STA $44
	LDA $57
	STA $45
	PLA
	STA $56
	STX $57
	LDX #$00
L057E	LDA ($44,X)
	STA ($44),Y
	DEC $44
	LDA $44
	CMP #$FF
	BNE L058C
	DEC $45
L058C	CMP $40
	LDA $45
	SBC $41
	BCS L057E
	LDY #$00
	LDA $51
	STA ($40),Y
	INY
	LDA $50
	STA ($40),Y
	LDX $4A
	DEX
L05A2	INX
	INY
	LDA INBUF,X
	STA ($40),Y
	BNE L05A2
L05AB	JMP L043E
L05AE	JMP MAIN
L05B1	LDA ($40),Y
	CMP #$3A
	BCS L05BA
	CMP #$30
	RTS
L05BA	CLC
	RTS
L05BC	SEC
L05BD	RTS
L05BE	JSR L0BA5
L05C1	JSR L05B1
	BCC L05BD
	LDA #$00
	STA $48
L05CA	CLC
	STA $49
	LDA ($40),Y
	AND #$0F
	ADC $49
	LDX $48
	BCC L05D8
	INX
L05D8	STA $49
	STX $4A
	STX $48
	INY
	PHA
	JSR L05B1
	PLA
	BCC L05BC
	ASL A
	ROL $48
	ASL A
	ROL $48
	CLC
	ADC $49
	PHA
	LDA $48
	ADC $4A
	STA $48
	PLA
	ASL A
	ROL $48
	JMP L05CA
L05FD	LDY #$00
L05FF	PHA
	LDA PWRLO,Y
	STA $4C
	LDA PWRHI,Y
	STA $4D
	PLA
	JSR L09B4
	PHA
	LDA $49
	ORA #$30
	STA $03F1,Y
	PLA
	INY
	CPY #$05
	BNE L05FF
	LDX #$00
L061E	INX
	CPX #$05
	BEQ L062A
	LDA $03F0,X
	CMP #$30
	BEQ L061E
L062A	RTS

;--------------------------------------------------------------
; Statement dispatcher
;--------------------------------------------------------------
L062B	CMP #$20
	BEQ INCY
	LDX #$00
	STX $50
	STX $51
	PHA
	INY
	LDA ($40),Y
	DEY
	BIT $0A
	BNE L066C
	PLA
	CMP #$5D
	BNE L065C
	LDY $0B
	INY
	LDA $0100,Y
	STA $46
	INY
	LDA $0100,Y
	STA $40
	INY
	LDA $0100,Y
	STA $41
	STY $0B
	JMP L0693
L065C	CMP #$40
	BNE L066D
	INY
	STY $46
	LDA #$00
	TAX
	JSR L069C
	JMP L0693
L066C	PLA
L066D	CMP #$22
	BNE L0678
	INY
	JSR L0B7B
	JMP EXCSTD
L0678	CMP #$2F
	BNE L0682
	JSR CR_LF
	JMP INCY
L0682	STY $47
	JSR L06C3
	JSR L09E4
	JSR BRKCHK	; was 3 NOPs on the PET: break check hook
	LDA $50
	ORA $51
	BNE L069B
L0693	LDY $46
	.byte $24	; BIT zp: swallows the INY below when falling through
INCY	INY		; entry for "advance Y and fetch"
EXCSTD	LDA ($40),Y
	BNE L062B
L069B	RTS
L069C	PHA
	JSR L0A58
	TXA
	STA $0100,Y
	DEY
	PLA
	STA $0100,Y
	DEY
	STY $0B
	RTS
L06AD	TXA
	PHA
	INY
	JSR L06CE
	STY $4B
	JSR L069C
	PLA
	TAX
	PLA
	LDY $4B
	RTS
L06BE	LDA #$3D
	JMP L098E
L06C3	LDA ($40),Y
	INY
	BIT $0A
	BEQ L06BE
	CMP #$3D
	BNE L06C3
L06CE	JSR L06ED
L06D1	PHA
	LDA ($40),Y
	BIT $0A
	BEQ L06E7
	CMP #$29
	BEQ L06EA
	CMP #$2C
	BEQ L06AD
	PLA
	JSR L0843
	JMP L06D1
L06E7	STY $46
	.byte $24	; BIT zp: swallows the INY below when falling through
L06EA	INY		; entry used when ')' is found
	PLA
	RTS
L06ED	JSR L05C1
	BCS L0709
	CMP #$2D
	BNE L06FD
	INY
	JSR L06ED
L06FA	JMP L095B
L06FD	CMP #$2B
	BNE L070A
	INY
	JSR L06ED
	CPX #$00
	BMI L06FA
L0709	RTS
L070A	CMP #$23
	BNE L0717
	INY
	JSR L06ED
	CMP #$00
	JMP L086A
L0717	CMP #$25
	BNE L0724
	INY
	JSR L06ED
	LDA $42
	LDX $43
	RTS
L0724	CMP #$27
	BNE L075B
	INY
	JSR L06ED
	PHA
	TXA
	PHA
	LDA $58
	STA $4C
	LDA $59
	STA $4D
	LDA #$09
	LDX #$3D
	JSR L08F9
	JSR L0754
	STA $58
	STX $59
	PLA
	STA $4D
	PLA
	STA $4C
	TXA
	LDX #$00
	JSR L08F9
	TXA
	LDX #$00
L0754	CLC
	ADC #$01
	BCC L075A
	INX
L075A	RTS
L075B	CMP #$22
	BNE L0767
	LDX #$00
	INY
	LDA ($40),Y
	INY
	INY
	RTS
L0767	CMP #$24
	BNE L0794
	LDX #$00
	STX $49
	JSR L0829
	BCS L0777
	JMP L0BAB
L0777	PHA
	JSR L0829
	STA $48
	PLA
	BCC L0791
	ASL A
	ROL $49
	ASL A
	ROL $49
	ASL A
	ROL $49
	ASL A
	ROL $49
	ORA $48
	JMP L0777
L0791	LDX $49
	RTS
L0794	CMP #$3F
	BNE L07B4
	LDA $40
	PHA
	LDA $41
	PHA
	TYA
	PHA
	JSR L0BA8
	JSR CR_LF	; echo CR+LF after the typed line (v=? input)
	JSR L06CE
	STA $4B
	PLA
	TAY
	INY
	PLA
	STA $41
	PLA
	STA $40
	LDA $4B
	RTS
L07B4	CMP #$28
	BNE L07BC
	INY
	JMP L06CE
L07BC	JSR L080E
	CPX #$3A
	BEQ L07D1
	JSR L07EA
	LDY #$01
	LDA ($44),Y
	TAX
	DEY
	LDA ($44),Y
	JMP L07D8
L07D1	JSR L07DB
	LDX #$00
	LDA ($44,X)
L07D8	LDY $4B
	RTS
L07DB	JSR L07FA
L07DE	CLC
	ADC $4E
	PHA
	TXA
	ADC $4F
	TAX
	PLA
	JMP L0822
L07EA	CPX #$28
	BNE L081B
	JSR L07FA
	ASL A
	PHA
	TXA
	ROL A
	TAX
	PLA
	JMP L07DE
L07FA	JSR L081B
	LDY #$00
	LDA ($44),Y
	STA $4E
	INY
	LDA ($44),Y
	STA $4F
	LDY $4B
	INY
	JMP L06CE
L080E	LDA ($40),Y
	PHA
L0811	INY
	LDA ($40),Y
	CMP #$41
	BPL L0811
	TAX
	PLA
	RTS
L081B	LDX #$00
	AND #$3F
	ASL A
	ADC #$0A
L0822	STY $4B
	STA $44
	STX $45
	RTS
L0829	INY
	LDA ($40),Y
	SEC
	SBC #$30
	BCC L0842
	CMP #$0A
	BCC L083F
	SBC #$07
	CMP #$0A
	BCC L0841
	CMP #$10
	BCS L0841
L083F	SEC
	RTS
L0841	CLC
L0842	RTS

;--------------------------------------------------------------
; Comparison operators and arithmetic
;--------------------------------------------------------------
L0843	PHA
	TXA
	PHA
	LDA ($40),Y
	PHA
	INY
	LDA ($40),Y
	PHA
	CMP #$3D
	BEQ L0855
	CMP #$3E
	BNE L0856
L0855	INY
L0856	JSR L06ED
	STA $4C
	STX $4D
	PLA
	TAX
	PLA
	CMP #$3D
	BNE L0875
	PLA
	TAX
	PLA
L0867	JSR L08E8
L086A	BNE L08A3
	CPX #$00
	BNE L08A3
L0870	LDX #$00
	LDA #$01
	RTS
L0875	CMP #$3C
	BNE L08A7
	CPX #$3D
	BEQ L088A
	CPX #$3E
	BNE L0893
	PLA
	TAX
	PLA
	JSR L0867
	JMP L08CD
L088A	PLA
	TAX
	PLA
	JSR L08BB
	JMP L08CD
L0893	PLA
	TAX
	PLA
L0896	JSR L08E8
	CPX #$00
	BMI L08A1
	BVS L0870
	BVC L08A3
L08A1	BVC L0870
L08A3	LDA #$00
	TAX
	RTS
L08A7	CMP #$3E
	BNE L08D0
	CPX #$3D
	BNE L08B8
	PLA
	TAX
	PLA
	JSR L0896
	JMP L08CD
L08B8	PLA
	TAX
	PLA
L08BB	JSR L08E8
	CPX #$00
	BMI L08C6
	BVS L08A3
	BVC L08C8
L08C6	BVC L08A3
L08C8	CMP #$00
	JSR L086A
L08CD	EOR #$01
	RTS
L08D0	CMP #$2B
	BNE L08E1
	PLA
	TAX
	PLA
L08D7	CLC
	ADC $4C
	PHA
	TXA
	ADC $4D
	TAX
	PLA
	RTS
L08E1	CMP #$2D
	BNE L08F2
	PLA
	TAX
	PLA
L08E8	SEC
	SBC $4C
	PHA
	TXA
	SBC $4D
	TAX
	PLA
	RTS
L08F2	CMP #$2A
	BNE L0916
	PLA
	TAX
	PLA
L08F9	STA $49
	STX $4A
	LDA #$10
	STA $48
	LDA #$00
	TAX
L0904	LSR $4A
	ROR $49
	BCC L090D
	JSR L08D7
L090D	ASL $4C
	ROL $4D
	DEC $48
	BNE L0904
	RTS
L0916	CMP #$2F
	BNE L096A
	LDA #$00
	STA $4B
	LDA $4D
	BNE L0928
	LDA $4C
	BNE L093E
	BEQ L098E
L0928	BPL L093E
	INC $4B
	LDA $4C
	EOR #$FF
	STA $4C
	INC $4C
	BNE L0938
	DEC $4D
L0938	LDA $4D
	EOR #$FF
	STA $4D
L093E	PLA
	TAX
	PLA
	CPX #$00
	BPL L094A
	DEC $4B
	JSR L095B
L094A	JSR L09B4
	STA $42
	STX $43
	LDA $49
	LDX $4A
	DEC $4B
	INC $4B
	BEQ L0969
L095B	EOR #$FF
	CLC
	ADC #$01
	BNE L0963
	DEX
L0963	PHA
	TXA
	EOR #$FF
	TAX
	PLA
L0969	RTS
L096A	CMP #$26
	BNE L0976
	PLA
	AND $4D
	TAX
	PLA
	AND $4C
	RTS
L0976	CMP #$2E
	BNE L0982
	PLA
	ORA $4D
	TAX
	PLA
	ORA $4C
	RTS
L0982	CMP #$21
	BNE L098E
	PLA
	EOR $4D
	TAX
	PLA
	EOR $4C
	RTS

;--------------------------------------------------------------
; Error handler: prints "?x " and the offending line
;--------------------------------------------------------------
L098E	PHA
	JSR CR_LF
	LDA #$3F
	JSR OUTPUT
	PLA
	JSR OUTPUT
	LDA #$20
	JSR OUTPUT
	LDY #$00
	LDA $41
	CMP #$03	; direct mode line lives in the $03xx input buffer
	BNE L09AE
	JSR L0B79
	JMP MAIN
L09AE	JSR L04AE
	JMP MAIN

;--------------------------------------------------------------
; 16 bit division
;--------------------------------------------------------------
L09B4	PHA
	LDA #$00
	STA $48
L09B9	INC $48
	ASL $4C
	ROL $4D
	BCC L09B9
	ROR $4D
	ROR $4C
	STA $49
	STA $4A
	PLA
L09CA	JSR L08E8
	BCS L09D4
	JSR L08D7
	CLC
	.byte $24	; BIT zp: swallows the SEC below when falling through
L09D4	SEC
	ROL $49
	ROL $4A
	DEC $48
	BEQ L0A0A
	LSR $4D
	ROR $4C
	JMP L09CA

;--------------------------------------------------------------
; Statements that take an '=' expression
;--------------------------------------------------------------
L09E4	PHA
	LDY $47
	LDA ($40),Y
	CMP #$3B
	BNE L09FA
	PLA
	BNE L09F3
	TXA
	BEQ L09F4
L09F3	RTS
L09F4	LDX #$FF
	TXS
	JMP L046E
L09FA	CMP #$2E
	BNE L0A0B
	PLA
L09FF	TAY
	BEQ L0A0A
	LDA #$20
L0A04	JSR OUTPUT
	DEY
	BNE L0A04
L0A0A	RTS
L0A0B	CMP #$40
	BNE L0A4B
	TXA
	PHA
	INY
	INY
	LDA ($40),Y
	JSR L081B
	PLA
	TAX
	PLA
	LDY $44
	STA $0000,Y
	STX $01,Y
	STA $4C
	STX $4D
	LDY $0B
	LDA $0101,Y
	LDX $0102,Y
	JSR L0896
	BNE L0A43
	LDA $0103,Y
	STA $46
	LDA $0104,Y
	STA $40
	LDA $0105,Y
	STA $41
	RTS
L0A43	LDA $0B
	CLC
	ADC #$05
	STA $0B
	RTS
L0A4B	CMP #$21
	BNE L0A6F
	PLA
	STA $50
	STX $51
	ORA $51
	BEQ L0A6E
L0A58	LDY $0B
	LDA $41
	STA $0100,Y
	DEY
	LDA $40
	STA $0100,Y
	DEY
	LDA $46
	STA $0100,Y
	DEY
	STY $0B
L0A6E	RTS
L0A6F	CMP #$26
	BNE L0A8D
	INY
	LDA ($40),Y
	CMP #$3D
	BNE L0A8D
	PLA
	BNE L0A6E
	TXA
	BNE L0A6E
	LDA $84
	STA $56
	LDA $85
	STA $57
	LDA #$FF
	STA ($56,X)
	RTS
L0A8D	CMP #$24
	BNE L0A95
	PLA
	JMP OUTPUT
L0A95	CMP #$3F
	BNE L0ADA
	INY
	LDA ($40),Y
	CMP #$28
	BNE L0AD7
	TXA
	PHA
	JSR L06ED
L0AA5	STA $52
	PLA
	TAX
	PLA
	JSR L0ABC
	TXA
	CLC
	ADC $52
	SEC
	SBC #$06
	BMI L0AB9
	JSR L09FF
L0AB9	JMP L0B6D
L0ABC	CPX #$00
	BMI L0AC3
	JMP L05FD
L0AC3	JSR L095B
	JSR L05FD
	LDA #$2D
	DEX
	STA $03F0,X
	RTS
L0AD0	PHA
	TXA
	PHA
	LDA #$05
	BNE L0AA5
L0AD7	JMP L0B3F
L0ADA	CMP #$3D
	BNE L0B05
	PLA
	STA $84
	STX $85
	STA $56
	STX $57
L0AE7	LDY #$00
	LDA ($56),Y
	BMI L0B02
	INY
L0AEE	INY
	BMI L0B02
	LDA ($56),Y
	BNE L0AEE
	TYA
	SEC
	ADC $56
	STA $56
	BCC L0AE7
	INC $57
	JMP L0AE7
L0B02	JMP MAIN
L0B05	CMP #$3E
	BNE L0B1D
	PLA
	STA $4E
	STX $4F
	ORA $4F
	BEQ L0B31
	JSR L0B19
	CLD
	JMP L0B1C
L0B19	JMP ($004E)
L0B1C	PHA
L0B1D	TXA
	PHA
	LDY $47
	JSR L080E
	CPX #$3A
	BNE L0B32
	JSR L07DB
	PLA
	PLA
	LDY #$00
	STA ($44),Y
L0B31	RTS
L0B32	JSR L07EA
	LDY #$01
	PLA
	STA ($44),Y
	DEY
	PLA
	STA ($44),Y
	RTS
L0B3F	CMP #$3F
	BEQ L0B4E
	CMP #$24
	BEQ L0B52
	PLA
	JSR L0ABC
	JMP L0B6D
L0B4E	TXA
	JSR L0B53
L0B52	PLA
L0B53	PHA
	JSR L0B5D
	PLA
	AND #$0F
	JMP L0B61
L0B5D	LSR A
	LSR A
	LSR A
	LSR A
L0B61	CMP #$0A
	BMI L0B68
	CLC
	ADC #$07
L0B68	ADC #$30
	JMP OUTPUT
L0B6D	LDA $03F0,X
	JSR OUTPUT
	INX
	CPX #$06
	BNE L0B6D
L0B78	RTS
L0B79	LDA #$00
L0B7B	STA $4B
L0B7D	LDA ($40),Y
	CMP $4B
	BEQ L0B8C
	JSR OUTPUT
	INY
	BNE L0B7D
	JMP MAIN
L0B8C	INY
	RTS

;--------------------------------------------------------------
; Tables
;--------------------------------------------------------------
PWRLO	.byte $10,$E8,$64,$0A,$01	; 10000,1000,100,10,1 low bytes
PWRHI	.byte $27,$03,$00,$00,$00	; high bytes
READY	.byte $2E,$59,$44,$41,$45,$52,$2A,$0D	; CR "*READY." (reversed)

;==============================================================
; KIM-1 SYSTEM DEPENDENT PART
;==============================================================

;--------------------------------------------------------------
; CR_LF: print a carriage return (OUTPUT adds the line feed)
;--------------------------------------------------------------
CR_LF	LDA #$0D

;--------------------------------------------------------------
; OUTPUT: print character in A through the KIM monitor.
; Preserves A, X and Y (the interpreter relies on this).
; A CR ($0D) is sent as CR+LF, as the PET did.
;--------------------------------------------------------------
OUTPUT	STA OUTTMP
	TXA
	PHA
	TYA
	PHA
	LDA OUTTMP
	CMP #$0D
	BNE OUT1
	JSR OUTCH
	LDA #$0A
OUT1	JSR OUTCH
	PLA
	TAY
	PLA
	TAX
	LDA OUTTMP
	RTS

;--------------------------------------------------------------
; GETCHAR: blocking read of one character via the KIM monitor.
; Returns char (7 bit) in A, preserves X and Y.
;--------------------------------------------------------------
GETCHAR	TXA
	PHA
	TYA
	PHA
	JSR GETCH
	AND #$7F
	STA TMPCH
	.if ECHO != 0
	JSR OUTPUT
	.endif
	PLA
	TAY
	PLA
	TAX
	LDA TMPCH
	RTS

;--------------------------------------------------------------
; Line input
;--------------------------------------------------------------
L0BA5	JSR CR_LF
L0BA8	JMP INBUFF
L0BAB	JMP L0BDF

INBUFF	JSR GETCHAR
	CMP #$20
	BEQ INBUFF	; skip leading blanks
	LDX #$00
L0BB7	STA INBUF,X
	SEC
	SBC #$0D
	BEQ L0BC5
	JSR GETCHAR
	INX
	BNE L0BB7
L0BC5	STA INBUF,X	; A = 0: terminate line
	STA KEYBUF	; forget any key grabbed earlier
	LDA #<INBUF
	STA $40
	LDA #>INBUF
	STA $41
	LDY #$00
	RTS

;--------------------------------------------------------------
; Single character input  (v=$)  - does NOT wait for a key.
; Returns 0 in A if nothing was typed.
;--------------------------------------------------------------
L0BDF	STY $4B
	JSR ONESHOT
	LDY $4B
	LDX #$00
	RTS

; ONESHOT: non-blocking key read, returns 0 in A if no key came.
;
; The KIM has no UART: a character can only be decoded if we see the
; falling edge of its START bit.  Entering GETCH while the line is
; low in the MIDDLE of a frame makes it take a data bit for the start
; bit (e.g. 'Y' was read as 'V').  Therefore:
;   1. SYNC   wait until the line has been high for about one frame
;             (= it is idle, so the next low level IS a start bit)
;   2. arm    poll PA7 in a tight loop; on the first low level jump
;             straight into GETCH
; A key that arrives while the program is busy elsewhere (between two
; v=$ calls) is lost; a wrong key is never returned.
;--------------------------------------------------------------
ONESHOT
	.if KEYMODE != 0
	JMP GETCHAR	; wait for a key
	.endif
	JSR SYNC
	BCC NOKEY
	LDY IDLB
ARM0	LDX #$00
ARM1	BIT SAD		; N = PA7
	BPL GOT		; low = start bit
	DEX
	BNE ARM1
	DEY
	BNE ARM0
NOKEY	LDA #$00
	RTS
GOT	JSR GETCH
	AND #$7F
	RTS

;--------------------------------------------------------------
; SYNC: wait until PA7 has stayed high for IDLB*256 samples.
; Returns C=1 when the line is idle, C=0 if it never became idle.
; Destroys A, X, Y.
;--------------------------------------------------------------
SYNC	LDA #$08
	STA TMOB
SY2	LDY IDLB
SY3	LDX #$00
SY4	BIT SAD
	BPL SY5		; low: start counting again
	DEX
	BNE SY4
	DEY
	BNE SY3
	SEC
	RTS
SY5	DEC TMOB
	BEQ SY9
	LDY #$FF
SY6	LDX #$00
SY7	BIT SAD
	BMI SY2		; high again
	DEX
	BNE SY7
	DEY
	BNE SY6
SY9	CLC
	RTS

;--------------------------------------------------------------
; BRKCHK: called after every statement (only if BRKEN=1).
; Any activity on the serial line stops the program.
;--------------------------------------------------------------
BRKCHK	.if BRKEN == 0 || KEYMODE != 0
	RTS
	.endif
	BIT SAD
	BMI BRK9	; idle
	JSR SYNC	; let the frame finish
	JMP MAIN
BRK9	RTS

;--------------------------------------------------------------
; CALIB: derive IDLB from the bit time the monitor measured when
; the first character was typed after reset (CNTH30:CNTL30).
; IDLB = CNTH30*16 + CNTL30/16 + 1  (limit 255)  ~ 13 bit times.
;--------------------------------------------------------------
CALIB	LDA CNTL30
	LSR A
	LSR A
	LSR A
	LSR A
	STA IDLB
	LDA CNTH30
	ASL A
	ASL A
	ASL A
	ASL A
	CLC
	ADC IDLB
	BCS CAL9
	ADC #$01
	BCC CAL8
CAL9	LDA #$FF
CAL8	STA IDLB
	RTS

;--------------------------------------------------------------
; Sign-on message
;--------------------------------------------------------------
WELCOME	LDX #$00
WEL1	LDA TITLE,X
	BEQ WEL2
	JSR OUTPUT
	INX
	BNE WEL1
WEL2	RTS

TITLE	.byte $0D
	.text "GAME65 by Hitoshi Suzuki"
	.byte $0D
	.text "(c) 1979 ASCII Publishing"
	.byte $0D
	.text "KIM-1 port"
	.byte $0D,$0D,$00
