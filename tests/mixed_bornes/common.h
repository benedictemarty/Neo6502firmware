// common.h minimal pour compiler mixed.cpp sur PC (test_mixed_bornes.cpp).
#pragma once
#include <stdint.h>
#include <string.h>
uint8_t T80Colour(int i);
uint8_t *BNKRamBank(void);
int GFXIsMixedMode(void);
#include "interface/mixed.h"
