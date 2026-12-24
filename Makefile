Q2_CC ?= clang
Q2_LD ?= ld.lld
PYTHON ?= python3
Q2_FLAGS = --target=mipsel-linux-gnu -march=mips32r2 -mabi=32 -mfp64 -mnan=2008 -mabs=2008 \
	-mno-abicalls -fno-pic -G0 -ffreestanding -fno-builtin -fno-stack-protector \
	-fno-unwind-tables -fno-asynchronous-unwind-tables
Q2_CFLAGS ?= -Oz -Wall -Wextra
CORE = $(wildcard vendor/dinorunner/src/*.c)
SOURCES = src/app.c src/q2_lang.c $(CORE)
INCLUDES = -Isrc -Ivendor/dinorunner/include -Ibuild
HEADERS = $(wildcard src/*.h vendor/dinorunner/include/*.h vendor/dinorunner/src/*.h)
OBJECTS = $(addprefix build/q2/,$(SOURCES:.c=.o) src/platform_q2.o)
CARD = dist/.dino-runner
LANGS = $(wildcard lang/*.q2l)

all: dist/q2-dino-runner.zip

build/sprites.inc: assets/100-offline-sprite.png tools/pack-sprites.py
	mkdir -p $(@D)
	$(PYTHON) tools/pack-sprites.py $< > $@.tmp
	mv $@.tmp $@

build/q2/%.o: %.c $(HEADERS)
	mkdir -p $(@D)
	$(Q2_CC) $(Q2_FLAGS) $(Q2_CFLAGS) -std=c99 $(INCLUDES) -c $< -o $@

build/q2/src/app.o: build/sprites.inc

$(CARD)/q2-dino-runner: $(OBJECTS)
	mkdir -p $(@D)
	$(Q2_LD) -m elf32ltsmip -static -e __start -s -z noexecstack -o $@ $^

$(CARD)/q2app: q2app Makefile
	mkdir -p $(@D)
	tr -d '\r' < $< > $@

$(CARD)/LICENSE.txt: LICENSE assets/LICENSE-Chromium.txt
	mkdir -p $(@D)
	cat $^ > $@

$(CARD)/%.png: %.png
	mkdir -p $(@D)
	cp $< $@

$(CARD)/lang/%.q2l: lang/%.q2l
	mkdir -p $(@D)
	cp $< $@

dist/q2-dino-runner.zip: $(CARD)/q2-dino-runner $(CARD)/q2app $(CARD)/LICENSE.txt $(CARD)/icon.png $(CARD)/icon-40.png $(CARD)/pane.png $(addprefix $(CARD)/,$(LANGS))
	cd dist && rm -f q2-dino-runner.zip && zip -q q2-dino-runner.zip $(patsubst dist/%,%,$^)

build/check: tests/check.c $(SOURCES) $(HEADERS) build/sprites.inc
	$(CC) $(CFLAGS) -O2 -Wall -Wextra -std=c99 $(INCLUDES) -o $@ tests/check.c $(SOURCES)

build/lang-check: tests/lang_check.c src/q2_lang.c src/q2_lang.h
	mkdir -p $(@D)
	$(CC) -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -std=c11 -Isrc -o $@ $(filter %.c,$^)

check: build/check build/lang-check
	./build/check
	python3 tools/langpack.py check
	./build/lang-check lang build

clean:
	rm -rf build dist

.PHONY: all check clean
