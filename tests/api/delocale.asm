; delocale.asm — T-169 : la locale « de » (clavier allemand QWERTZ) donne enfin ä ö ü ß Ä Ö Ü, °, §, ´ et les AltGr.
; Les lignes de ces touches étaient en commentaire dans de.locale (amont Olav Schettler) : ö ä ü ß rendaient ; ' [ -.
; Scancodes HID injectés par le crochet hid: (delocale.args), MM/SC = modificateur MM (02 Maj, 40 AltGr) :
;   2F ü, 02/2F Ü, 33 ö, 02/33 Ö, 34 ä, 02/34 Ä, 2D ß, 02/2D ?, 40/2D \, 35 ^, 02/35 °, 02/20 §, 2E ´,
;   40/64 |, 40/24 {, 1C z, 1D y, 40/1F ², 40/10 µ, 40/14 @, 02/1E !, 02/1F "
; Sortie attendue (22 touches lues par 2,1) :
;   KEYS FC DC F6 D6 E4 C4 DF 3F 5C 5E B0 A7 B4 7C 7B 7A 79 B2 B5 40 21 22 / END
; Essayé dans l'émulateur seulement : la table amont n'a jamais été relue sur un vrai clavier allemand.
; SPDX-License-Identifier: EUPL-1.2
; Auteur : bmarty <bmarty@mailo.com>
;   64tass --mw65c02 --nostart --output=delocale.neo6502 delocale.asm

NEO = 0                     ; 1 : construit pour neo (fin par jmp $FFFF) — run_neo.sh passe -D NEO=1
ptr2   = $F4
logLen = $1FFE               ; journal $2000..

* = $800

API_COMMAND    = $FF00
API_FUNCTION   = $FF01
API_ERROR      = $FF02
API_PARAMETERS = $FF04

ptr   = $F0
cnt   = $E18

start:
  stz logLen                ; journal vide ($2000)
  lda #$20
  sta logLen+1
  lda #12
  jsr wchar                 ; CLS
  lda #'d'                  ; 1,6 Set Locale "de"
  sta API_PARAMETERS
  lda #'e'
  sta API_PARAMETERS+1
  lda #6
  ldx #1
  jsr api

flush:                      ; vider la file clavier : un résidu s'y glissait et décalait tout
  lda #1
  ldx #2
  jsr api
  lda API_PARAMETERS
  bne flush

  ldx #<skeys               ; KEYS : les touches lues par 2,1
  ldy #>skeys
  jsr print
  lda #22
  sta cnt
kloop:
  lda #1                    ; 2,1 Read Character (attend une touche)
  ldx #2
  jsr api
  lda API_PARAMETERS
  beq kloop
  jsr hex
  lda #' '
  jsr wchar
  dec cnt
  bne kloop
  jsr cr

  ldx #<sfin
  ldy #>sfin
  jsr print
halt:
.if NEO
  jmp $FFFF                 ; neo : sortie de l'émulateur (memory.dump)
.endif
  rts

cr:
  lda #13
  jmp wchar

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

skeys:  .text "KEYS ", 0
slock0:  .text "LOCK ", 0
sfin:   .text "END", 13, 0
