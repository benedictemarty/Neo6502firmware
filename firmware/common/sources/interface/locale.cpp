// ***************************************************************************************
// ***************************************************************************************
//
//      Name :      locale.cpp
//      Authors :   Paul Robson (paul@robsons.org.uk)
//      Date :      29th January 2024
//      Reviewed :  No
//      Purpose :   Locale Handling
//
// ***************************************************************************************
// ***************************************************************************************

#include "common.h"
#include "interface/kbdcodes.h"
#include "interface/settings.h"

static bool _LOCMatchModifiers(uint8_t modState,uint8_t modRequired);

// ***************************************************************************************
//
//								Locale Data
//
// ***************************************************************************************

static const uint8_t _KBDLocaleData[] = {
	#include "data/neolocale.h"
};

static const uint8_t *_KBDLocaleCurrent = NULL;
static uint8_t _KBDLocaleCode[2] = { 0,0 };								// T-149 : upper-case letters of the current locale, 0,0 if none

// ***************************************************************************************
//
//									Set Locale
//
// ***************************************************************************************

static uint8_t _LOCApply(char c1,char c2,bool verbose) {
	bool succeed = false;
	c1 = tolower(c1);c2 = tolower(c2);	
	const uint8_t *search = _KBDLocaleData;
	_KBDLocaleCurrent = NULL;_KBDLocaleCode[0] = _KBDLocaleCode[1] = 0;
	while (search[0] != 0) {  													// Look through the locale table
		if (c1 == search[1] && c2 == search[2]) {  								// Found the locale, use it
			_KBDLocaleCurrent = search+3;	
			if (verbose) CONWriteString("Locale is now '%c%c'\r", c1, c2);
			_KBDLocaleCode[0] = toupper(c1);_KBDLocaleCode[1] = toupper(c2);
			succeed = true;
		}  	
		search += search[0];													// Follow the list.
	}
	if (!succeed && verbose) CONWriteString("Setting the locale failed.\r");
	return succeed ? 0 : 1;													// T-149 : error 1 if the locale is unknown
}

//		T-134 point 2 : 1,6 keeps the locale in the settings sector (like 1,24), written only when it changes ;
//		a failed write does not fail the call (the locale is set for this session).

uint8_t LOCSetLocale(char c1,char c2) {
	uint8_t err = _LOCApply(c1,c2,true);
	if (err == 0) {
		char name[3] = { (char)tolower(c1),(char)tolower(c2),0 };
		SETSetString(SETTINGS_LOCALE,SETTINGS_LOCALE_LEN,name);
	}
	return err;
}

//		Applied at start up, silently (no message on the console, nothing written).

void LOCLoadFromStorage(void) {
	const char *name = SETGetString(SETTINGS_LOCALE);
	if (name[0] && name[1]) _LOCApply(name[0],name[1],false);
}

void LOCGetLocale(uint8_t *c1,uint8_t *c2) { *c1 = _KBDLocaleCode[0];*c2 = _KBDLocaleCode[1]; }

// ***************************************************************************************
//
//								Process locale fixes
//
// ***************************************************************************************

uint8_t LOCLocaleMapping(uint8_t asciiCode,uint8_t keyCode,uint8_t modifiers) {

	if (_KBDLocaleCurrent != NULL) {  											// Is there a locale conversion ?	
		const uint8_t *keyCheck = _KBDLocaleCurrent; 							// Scan the locale list
		while (*keyCheck != 0xFF) {
			if (_LOCMatchModifiers(modifiers,keyCheck[0]) &&   					// If the modifiers match
				keyCheck[1] == keyCode) {   									// And the keycode match
				 	asciiCode = keyCheck[2];  									// Use this one.
			}
			keyCheck += 3;
		}
	}
	return asciiCode;
}

// ***************************************************************************************
//
//								Check modifiers match
//
// ***************************************************************************************

static bool _LOCMatchModifiers(uint8_t modState,uint8_t modRequired) {
	if (modRequired == KEY_NOSHIFT) {  											// Not-shifted is a special case.
		return (modState == 0);
	} else {  																	// All other modifiers
		return (modState & modRequired) != 0; 
	}
}

// ***************************************************************************************
//
//		Date 		Revision
//		==== 		========
//
// ***************************************************************************************
