; sndtick.asm — T-171 : le gestionnaire de son avance à 50 Hz, pas à chaque trame (60 Hz).
; 8,7 note canal 0 (440 Hz, 200 cs, volume 0) : 200 / 2 + 1 = 101 pas de 20 ms ; trames (5,37) comptées
; jusqu'à ce que 8,6 rende 0. À 50 Hz : 101 x 60 / 50 = 121 trames ($79), 120 à 123 acceptées ; un pas par
; trame en donnait 101 ($65). La carte a les deux mêmes cadences : même attendu.
; Sortie attendue (console) : "PLAY 00 FRAMES 79 END" ($78 à $7B)
; SPDX-License-Identifier: EUPL-1.2
; Auteur : bmarty <bmarty@mailo.com>
;   64tass --mw65c02 --nostart --output=sndtick.neo6502 sndtick.asm

NEO = 0                     ; 1 : construit pour neo (fin par jmp $FFFF) — run_neo.sh passe NEO=1
ptr2   = $F4
logLen = $1FFE               ; journal $2000..

* = $800

API_COMMAND    = $FF00
API_FUNCTION   = $FF01
API_ERROR      = $FF02
API_PARAMETERS = $FF04

ptr   = $F0
t0    = $F2

start:
  stz logLen                ; journal vide ($2000)
  lda #$20
  sta logLen+1
  lda #12
  jsr wchar
  ldx #<splay
  ldy #>splay
  jsr print
  jsr frames
  sta t0
  stz API_PARAMETERS        ; 8,7 : canal 0
  lda #<440
  sta API_PARAMETERS+1
  lda #>440
  sta API_PARAMETERS+2
  lda #200                  ; 2 s
  sta API_PARAMETERS+3
  stz API_PARAMETERS+4
  stz API_PARAMETERS+5      ; glissando 0
  stz API_PARAMETERS+6
  stz API_PARAMETERS+7      ; type 0 (carre)
  stz API_PARAMETERS+8      ; volume 0
  lda #7
  ldx #8
  jsr api
  jsr perr
playing:
  stz API_PARAMETERS        ; 8,6 : notes restantes du canal 0
  lda #6
  ldx #8
  jsr api
  lda API_PARAMETERS
  bne playing
  jsr frames
  sec
  sbc t0
  sta t0
  ldx #<sframes
  ldy #>sframes
  jsr print
  lda t0
  jsr hex
  ldx #<sfin
  ldy #>sfin
  jsr print
halt:
.if NEO
  jmp $FFFF                 ; neo : sortie de l'émulateur (memory.dump)
.endif
  rts                       ; retour à l'appelant (NeoDOS pour un .NEO)

frames:                     ; 5,37 : compteur de trames, octet bas
  lda #37
  ldx #5
  jsr api
  lda API_PARAMETERS
  rts

perr:
  lda API_ERROR
  jmp hex

api:
  sta API_FUNCTION
  stx API_COMMAND
wait:
  lda API_COMMAND
  bne wait
  rts

wchar:
  pha                       ; journal en RAM $2000.. (longueur 16 bits en $1FFE) : tests/toolbox/run_neo.sh
  phy
  ldy logLen
  sty ptr2
  ldy logLen+1
  sty ptr2+1
  ldy #0
  sta (ptr2),y
  inc logLen
  bne wc1
  inc logLen+1
wc1:
  ply
  pla
  sta API_PARAMETERS
  lda #6
  sta API_FUNCTION
  lda #2
  sta API_COMMAND
  jmp wait

print:
  stx ptr
  sty ptr+1
  ldy #0
ploop:
  lda (ptr),y
  beq pdone
  phy
  jsr wchar
  ply
  iny
  bne ploop
pdone:
  rts

hex:
  pha
  lsr a
  lsr a
  lsr a
  lsr a
  jsr nibble
  pla
  and #15
nibble:
  cmp #10
  bcc digit
  adc #6
digit:
  adc #'0'
  jmp wchar

splay:   .text "PLAY ", 0
sframes: .text " FRAMES ", 0
sfin:    .text " END", 13, 0
