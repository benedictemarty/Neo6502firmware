// test_mixed_bornes.cpp — MixTextPixel (mode 4) ne répond que dans la grille (25 rangées, 200 lignes) ;
// compilé avec ASan : une lecture hors de mixMask fait échouer.
// Auteur : bmarty <bmarty@mailo.com>
#include <stdio.h>
#include "common.h"

static uint8_t bank[8192];
uint8_t T80Colour(int i) { return (uint8_t)i; }
uint8_t *BNKRamBank(void) { return bank; }
int GFXIsMixedMode(void) { return 1; }

int main(void) {
	uint8_t c;
	int errors = 0;
	MixInit();
	if (MixSetCells(0,0,MIX_COLS-1,MIX_ROWS-1,1) != 0) errors++;
	for (int y = -1;y <= 240;y++) {
		for (int x = 0;x < 320;x++) {
			if (MixTextPixel(x,y,&c) != (y >= 0 && y < MIX_ROWS * 8)) errors++;
		}
	}
	printf(errors ? "ECHEC : %d pixels\n" : "OK : texte pour y = 0 à 199 seulement\n",errors);
	return errors != 0;
}
