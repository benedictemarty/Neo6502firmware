# ***************************************************************************************
# ***************************************************************************************
#
# Name     : Makefile
# Author   : Paul Robson (paul@robsons.org.uk)
# Date     : 20th November 2023
# Reviewed : No
# Purpose  : Main firmware makefile, most of the work is done by CMake.
#
# ***************************************************************************************
# ***************************************************************************************

ifeq ($(OS),Windows_NT)
include build_env\common.make
else
include build_env/common.make
endif


# ***************************************************************************************
#
# Remake everything to release state
#
# ***************************************************************************************

all: firmware-deps emulator-deps-nix emulator-deps-win
	$(CMAKEDIR) bin
	@echo building firmware
	$(MAKE) -B -C kernel release
	$(MAKE) -B -C $(BASICDIR) release FWDIR=$(ROOTDIR)
	$(MAKE) -B -C firmware release
	@echo building emulators
	$(MAKE) -B -C emulator release
	$(MAKE) -B -C examples release
	@echo building release package
	$(MAKE) -B -C release


# ***************************************************************************************
#
# Make firmware only
#
# ***************************************************************************************

firmware: firmware-deps
	@echo building firmware
	$(CMAKEDIR) bin
	$(MAKE) -B -C kernel release
	$(MAKE) -B -C firmware release


# ***************************************************************************************
#
# Make emulator only
#
# ***************************************************************************************

windows: emulator-deps-nix emulator-deps-win
	@echo building windows emulator
	$(CMAKEDIR) bin
	$(MAKE) -B -C kernel
	$(MAKE) -B -C emulator clean
	$(MAKE) -B -C emulator ewindows
	$(MAKE) -B -C examples release

linux: emulator-deps-nix
	@echo building nix emulator
	$(CMAKEDIR) bin
	$(MAKE) -B -C kernel
	$(MAKE) -B -C emulator clean
	$(MAKE) -B -C emulator elinux
	$(MAKE) -B -C examples release

macos: emulator-deps-nix
	@echo building macos emulator
	make -B -C emulator emacos
	make -B -C examples release




# ***************************************************************************************
#
# Verify that dependencies are installed
#
# ***************************************************************************************

firmware-deps:
	@echo checking for firmware dependencies:
	@cmake             --version
	@g++               --version
	@arm-none-eabi-g++ --version
	@# NOTE: this is not accounting for 'arm-none-eabi-newlib'

emulator-deps-win:
	@x86_64-w64-mingw32-g++ --version

emulator-deps-nix:
	@echo checking for emulator dependencies:
	@g++         --version
	@64tass      --version
	@sdl2-config --version
	@zip         --version
	@python3     --version
	@python3 -c 'from importlib.metadata import version ; pkg="gitpython" ; print("python-%s: %s" % (pkg , version(pkg)))'
	@python3 -c 'from importlib.metadata import version ; pkg="pillow" ; print("python-%s: %s" % (pkg , version(pkg)))'

# ***************************************************************************************
#
# Clean everything
#
# ***************************************************************************************

# Tests de la toolbox (T-12) : tests/toolbox/*.asm joués dans bin/neo, journal comparé à *.expected
test-toolbox:
	for t in tests/toolbox/*.asm; do tests/toolbox/run_neo.sh $$(basename $$t .asm) || exit 1; done

# Tests de l'API Trinity hors toolbox (tests/api/*.asm : 3,27, 1,20-21...)
test-api:
	for t in tests/api/*.asm; do TESTDIR=tests/api tests/toolbox/run_neo.sh $$(basename $$t .asm) || exit 1; done

# Tests de démarrage dans neo (T-37, ADR-0001 f) : tests/boot/run_boot.sh
test-boot:
	tests/boot/run_boot.sh

# Rien de ce qu'exécute le cœur 1 pendant l'affichage ne vit en flash (T-44, T-93, T-101, T-102 : traits rouges).
# firmware/scripts/core1_flash.py est repris tel quel de ~/reload-emulator/tools (commit c0530d5, bmarty) ; la règle
# de Trinity est plus stricte que son code de sortie : aucune fonction ET aucune donnée en flash, et exactement un
# appel indirect (dvi_dma_irq_handler -> scanline_callback). Un nouvel appel indirect doit être vérifié à la main.
COEUR1_ELF ?= firmware/firmware.elf
# Racines de Trinity (C++ : noms décorés, que les racines par défaut de l'outil, en C, ne trouvent pas).
COEUR1_RACINES = --racine _ZL10core1_mainv --racine _ZL18_scanline_callbackv
test-coeur1:
	@[ -f $(COEUR1_ELF) ] || { echo "test-coeur1 : $(COEUR1_ELF) absent (make -C firmware build)"; exit 1; }
	@r=$$(python3 firmware/scripts/core1_flash.py $(COEUR1_ELF) $(COEUR1_RACINES) --court) || true; echo "test-coeur1 : $$r"; \
	echo "$$r" | grep -q "^0 fonction(s) en flash, 0 littéral(aux) en flash, 1 appel(s) indirect(s)$$" \
	|| { python3 firmware/scripts/core1_flash.py $(COEUR1_ELF) $(COEUR1_RACINES); echo "test-coeur1 : ÉCHEC"; exit 1; }; echo "test-coeur1 : OK"

# Aucune fonction de l'API ne disparaît (T-118 : une insertion dans un .inc avait effacé 5,42). Compare les dispatchs
# générés à tests/api/fonctions.txt ; après l'ajout voulu d'une fonction : python3 tests/tools/api_fonctions.py --ref
test-fonctions:
	cd firmware/common && python3 scripts/makedispatch.py dispatch.config > include/data/dispatch_code.h
	python3 tests/tools/api_fonctions.py

# Synthétiseur compilé sur PC (T-80) : sndcreator.cpp contre un common.h minimal
test-snd:
	@mkdir -p build
	g++ -O2 -Wall -Itests/snd -Ifirmware/common/include tests/snd/test_sndcreator.cpp firmware/common/sources/interface/sndcreator.cpp -o build/test_sndcreator
	build/test_sndcreator

# Noms de fichiers en Latin-1 (T-130) : conversion Latin-1 <-> UTF-8 (filenames.cpp) et FatFs du firmware (son ffconf.h)
# sur une image FAT faite par mkfs.fat. test-noms-ancien = contre-essai : ancien ffconf.h (CP437, FF_LFN_UNICODE 0, celui
# de la 0.16.85) sans conversion, qui doit ÉCHOUER (« cd été » ne trouve pas « Été »).
FATFS = firmware/lib/fatfs/source
MKFSFAT ?= $(shell command -v mkfs.fat || echo /usr/sbin/mkfs.fat)
test-noms:
	@mkdir -p build
	gcc -O1 -c -I$(FATFS) $(FATFS)/ff.c -o build/noms_ff.o && gcc -O1 -c -I$(FATFS) $(FATFS)/ffunicode.c -o build/noms_ffunicode.o
	gcc -O1 -c -I$(FATFS) $(FATFS)/ffsystem.c -o build/noms_ffsystem.o
	g++ -O1 -Wall -Ifirmware/common/include -I$(FATFS) tests/noms/test_noms.cpp firmware/common/sources/interface/filenames.cpp \
		build/noms_ff.o build/noms_ffunicode.o build/noms_ffsystem.o -o build/test_noms
	@rm -f build/noms.img && $(MKFSFAT) -C build/noms.img 1024 > /dev/null
	build/test_noms build/noms.img

test-noms-ancien:
	@rm -rf build/noms-ancien && mkdir -p build/noms-ancien && cp $(FATFS)/* build/noms-ancien/
	git show 3d8cebef:$(FATFS)/ffconf.h > build/noms-ancien/ffconf.h
	echo '#define FF_TRINITY_RUN 128' >> build/noms-ancien/ffconf.h	# ff.c actuel (T-144) avec l'ancien ffconf.h
	gcc -O1 -c -Ibuild/noms-ancien build/noms-ancien/ff.c -o build/noms-ancien/ff.o
	gcc -O1 -c -Ibuild/noms-ancien build/noms-ancien/ffunicode.c -o build/noms-ancien/ffunicode.o
	g++ -O1 -Wall -DNOMS_ANCIEN -Ifirmware/common/include -Ibuild/noms-ancien tests/noms/test_noms.cpp \
		firmware/common/sources/interface/filenames.cpp build/noms-ancien/ff.o build/noms-ancien/ffunicode.o -o build/noms-ancien/test_noms
	@rm -f build/noms-ancien/noms.img && $(MKFSFAT) -C build/noms-ancien/noms.img 1024 > /dev/null
	build/noms-ancien/test_noms build/noms-ancien/noms.img

# T-144 : f_read lit les grappes contiguës en un seul disk_read (au plus FF_TRINITY_RUN secteurs). FatFs du firmware sur
# deux images : FAT16 à grappes de 4 Ko (comme la clé A: de la carte) et FAT32 à grappes de 512 o. test-grappes-ancien =
# contre-essai : ff.c d'avant T-144 (commit a7a017c6), qui doit ÉCHOUER aux tailles de disk_read.
GRAPPES_FF ?= $(FATFS)/ff.c
test-grappes:
	@mkdir -p build/grappes
	gcc -O1 -c -I$(FATFS) $(GRAPPES_FF) -o build/grappes/ff.o && gcc -O1 -c -I$(FATFS) $(FATFS)/ffunicode.c -o build/grappes/ffunicode.o
	gcc -O1 -c -I$(FATFS) $(FATFS)/ffsystem.c -o build/grappes/ffsystem.o
	g++ -O1 -Wall -I$(FATFS) tests/grappes/test_grappes.cpp build/grappes/ff.o build/grappes/ffunicode.o build/grappes/ffsystem.o -o build/grappes/test_grappes
	@rm -f build/grappes/f16.img build/grappes/f32.img
	@$(MKFSFAT) -F 16 -s 8 -C build/grappes/f16.img 20480 > /dev/null && $(MKFSFAT) -F 32 -s 1 -C build/grappes/f32.img 40960 > /dev/null
	build/grappes/test_grappes build/grappes/f16.img && build/grappes/test_grappes build/grappes/f32.img

# Bornes de MixTextPixel (mode 4, T-170) sur PC, sous ASan.
test-mixed-bornes:
	@mkdir -p build/mixed_bornes
	g++ -std=c++17 -g -Wall -fsanitize=address,undefined -fno-sanitize-recover -Itests/mixed_bornes -Ifirmware/common/include \
		firmware/common/sources/interface/mixed.cpp tests/mixed_bornes/test_mixed_bornes.cpp -o build/mixed_bornes/test
	build/mixed_bornes/test

test-grappes-ancien:
	@mkdir -p build/grappes
	git show a7a017c6:$(FATFS)/ff.c > build/grappes/ff_ancien.c
	cp $(FATFS)/ff.h $(FATFS)/diskio.h $(FATFS)/ffconf.h build/grappes/
	$(MAKE) --no-print-directory test-grappes GRAPPES_FF=build/grappes/ff_ancien.c

# T-167 : msc_host.c du TinyUSB du firmware (copie dédiée, corrigée par firmware/patches/apply-tinyusb.sh) : l'échec d'un
# transfert doit donner une commande en échec. test-msc-ancien = contre-essai : le msc_host.c d'origine (TUSB_ORIGINE,
# un TinyUSB 0.21.0 sans le correctif), qui doit ÉCHOUER.
TUSB ?= $(PICO_TINYUSB_PATH)
test-msc:
	@[ -f "$(TUSB)/src/class/msc/msc_host.c" ] || { echo "test-msc : PICO_TINYUSB_PATH (ou TUSB) à définir"; exit 1; }
	@mkdir -p build/usb
	gcc -O1 -ffunction-sections -fdata-sections -Wl,--gc-sections -Itests/usb -I$(TUSB)/src tests/usb/test_msc.c -o build/usb/test_msc
	build/usb/test_msc

# T-168 : msc_recovery.cpp (nouvelle détection d'une clé) sur PC, pile USB remplacée par des bouchons
STOCKAGE = firmware/sources/hardware/storage
test-recovery:
	@[ -f "$(TUSB)/src/tusb.h" ] || { echo "test-recovery : PICO_TINYUSB_PATH (ou TUSB) à définir"; exit 1; }
	@mkdir -p build/usb
	g++ -O1 -Wall -Itests/usb -I$(TUSB)/src -I$(STOCKAGE) tests/usb/test_recovery.cpp $(STOCKAGE)/msc_recovery.cpp -o build/usb/test_recovery
	build/usb/test_recovery

# T-168 : nouvelle détection d'un port par hub.c (TinyUSB du firmware), sur PC
test-hub:
	@[ -f "$(TUSB)/src/host/hub.c" ] || { echo "test-hub : PICO_TINYUSB_PATH (ou TUSB) à définir"; exit 1; }
	@mkdir -p build/usb
	gcc -O1 -ffunction-sections -fdata-sections -Wl,--gc-sections -DCFG_TUH_HUB=1 -Itests/usb -I$(TUSB)/src tests/usb/test_hub.c -o build/usb/test_hub
	build/usb/test_hub

test-msc-ancien:
	$(MAKE) --no-print-directory test-msc TUSB=$(TUSB_ORIGINE)

# Outils carte (tests/api/outils/*.asm) : assemblés puis emballés en .NEO dans ~/neo-carte/cle-usb.
# Une cible, parce que la 0.10.5 a corrigé late.asm sans pouvoir le reconstruire (routine cr retirée
# par erreur, assemblage cassé) et que la clé a gardé des mois un binaire périmé.
CLEUSB ?= $(HOME)/neo-carte/cle-usb
MKNEO  ?= $(NEODOSDIR)tools/mkneo.py

outils:
	@mkdir -p $(CLEUSB)
	@for t in tests/api/outils/*.asm; do \
		n=$$(basename $$t .asm); \
		64tass --mw65c02 --nostart -q -o $(CLEUSB)/$$n.neo6502 $$t || exit 1; \
		$(PYTHON) $(MKNEO) $(CLEUSB)/$$n.neo6502 $(CLEUSB)/$$(echo $$n | tr a-z A-Z).NEO 800 800 $$n || exit 1; \
	done

# Tests API pour la carte (T-98) : tests/api/*.asm assemblés avec NEO = 0 (retour par RTS à NeoDOS, journal
# laissé en $2000), emballés en .NEO (nom tronqué à 8 lettres), avec leurs attendus et fichiers, dans
# $(CLEUSB)/TESTS. Sans les tests à crochets neo (.args) ou à modem factice (.modem). Joués par
# firmware/scripts/neotests.sh (SWD).
tests-carte:
	@rm -rf $(CLEUSB)/TESTS && mkdir -p $(CLEUSB)/TESTS/src
	@for t in tests/api/*.asm; do \
		n=$$(basename $$t .asm); \
		[ -e tests/api/$$n.args ] || [ -e tests/api/$$n.modem ] || [ -e tests/api/$$n.nocarte ] && continue; \
		N=$$(echo $$n | cut -c1-8 | tr a-z A-Z); \
		64tass --mw65c02 --nostart -q -o $(CLEUSB)/TESTS/src/$$n.neo6502 $$t || exit 1; \
		$(PYTHON) $(MKNEO) $(CLEUSB)/TESTS/src/$$n.neo6502 $(CLEUSB)/TESTS/$$N.NEO 800 800 $$n || exit 1; \
		cp tests/api/$$n.expected* $(CLEUSB)/TESTS/src/; cp tests/api/$$n.carte.expected.re $(CLEUSB)/TESTS/src/ 2>/dev/null; \
		[ -e tests/api/$$n.bin ] && cp tests/api/$$n.bin $(CLEUSB)/TESTS/; \
		echo "$$N $$n" >> $(CLEUSB)/TESTS/src/liste.txt; \
	done; echo "tests-carte : $$(wc -l < $(CLEUSB)/TESTS/src/liste.txt) tests dans $(CLEUSB)/TESTS"

clean:
	$(MAKE) -B -C kernel clean
	$(MAKE) -B -C $(BASICDIR) clean
	$(MAKE) -B -C emulator clean
	$(MAKE) -B -C firmware clean

