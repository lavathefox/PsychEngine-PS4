TARGET := PsychEnginePS4
CONTENT_ID := IV0000-PSYC00001_00-PSYCHENGINE00000
TITLE_ID := PSYC00001
TITLE := Friday Night Funkin' Psych Engine
APP_VER := 01.00
VERSION := 01.00
ICON := ../art/icons/iconOG.png

TOOLCHAIN := $(OO_PS4_TOOLCHAIN)

ifeq ($(shell uname -s),Darwin)
CDIR := macos
else
CDIR := linux
endif

BIN := $(TOOLCHAIN)/bin/$(CDIR)
PKGTOOL := $(BIN)/PkgTool.Core

CXX := clang++
LD := ld.lld

SRCDIR := src
LIBDIR := lib
OUTDIR := build
SHADDIR := $(OUTDIR)/shadps4

SOURCES := $(wildcard $(SRCDIR)/*.cpp)
OBJECTS := $(patsubst $(SRCDIR)/%.cpp,$(OUTDIR)/%.o,$(SOURCES))
STATICLIBS := $(wildcard $(LIBDIR)/*.a)

LIBS := -lc -lkernel -lc++ -lSceVideoOut -lScePad -lSceUserService -lSceAudioOut

COMMON := --target=x86_64-pc-freebsd12-elf -fPIC -funwind-tables -isysroot $(TOOLCHAIN) -isystem $(TOOLCHAIN)/include
CXXFLAGS := $(COMMON) -I. -isystem $(TOOLCHAIN)/include/c++/v1 -std=c++17 -O2 -c
LDFLAGS := -m elf_x86_64 -pie --script $(TOOLCHAIN)/link.x --eh-frame-hdr -L$(TOOLCHAIN)/lib $(LIBS) $(TOOLCHAIN)/lib/crt1.o

PKG := $(OUTDIR)/$(CONTENT_ID).pkg

all:
	$(MAKE) hx
	$(MAKE) pkg
	$(MAKE) shadps4

pkg: $(PKG)

shadps4: $(SHADDIR)/$(TARGET).elf $(SHADDIR)/eboot.bin $(SHADDIR)/sce_sys/param.sfo $(SHADDIR)/sce_sys/icon0.png

HXCPP_SYS = "$$(haxelib libpath hxcpp)/src/hx/libs/std/Sys.cpp"

hx:
	mkdir -p "$$(haxelib libpath hxcpp)/toolchain"
	cp openorbis-toolchain.xml "$$(haxelib libpath hxcpp)/toolchain/openorbis-toolchain.xml"
	printf '#include <locale.h>\n' > "$$(haxelib libpath hxcpp)/include/xlocale.h"
	sed -i 's/_wsetlocale(LC_TIME,l\.wchar_str())/setlocale(LC_TIME,l.utf8_str())/' $(HXCPP_SYS)
	sed -i 's/^#error Unknow system string/return HX_CSTRING("BSD");/' $(HXCPP_SYS)
	grep -qF 'return HX_CSTRING("BSD");' $(HXCPP_SYS)
	! grep -q '_wsetlocale(LC_TIME,l.wchar_str())' $(HXCPP_SYS)
	rm -rf build/hx
	haxe build.hxml
	mkdir -p $(LIBDIR)
	cp $(OUTDIR)/hx/*.a $(LIBDIR)/

$(OUTDIR):
	mkdir -p $(OUTDIR)/sce_sys

$(OUTDIR)/%.o: $(SRCDIR)/%.cpp | $(OUTDIR)
	$(CXX) $(CXXFLAGS) -o $@ $<

$(OUTDIR)/$(TARGET).elf: $(OBJECTS) $(STATICLIBS)
	$(LD) $(OBJECTS) $(STATICLIBS) -o $@ $(LDFLAGS)

$(OUTDIR)/eboot.bin: $(OUTDIR)/$(TARGET).elf
	$(BIN)/create-fself -in=$< -out=$(OUTDIR)/$(TARGET).oelf --eboot $@ --paid 0x3800000000000011

$(SHADDIR)/$(TARGET).elf: $(OUTDIR)/eboot.bin
	mkdir -p $(SHADDIR)
	cp $(OUTDIR)/$(TARGET).oelf $@

$(SHADDIR)/eboot.bin: $(OUTDIR)/eboot.bin
	mkdir -p $(SHADDIR)
	cp $< $@

$(SHADDIR)/sce_sys/param.sfo: $(OUTDIR)/sce_sys/param.sfo
	mkdir -p $(SHADDIR)/sce_sys
	cp $< $@

$(SHADDIR)/sce_sys/icon0.png: $(OUTDIR)/sce_sys/icon0.png
	mkdir -p $(SHADDIR)/sce_sys
	cp $< $@

$(OUTDIR)/sce_sys/param.sfo: | $(OUTDIR)
	mkdir -p $(OUTDIR)/sce_sys
	$(PKGTOOL) sfo_new $@
	$(PKGTOOL) sfo_setentry $@ APP_TYPE --type Integer --maxsize 4 --value 0
	$(PKGTOOL) sfo_setentry $@ APP_VER --type Utf8 --maxsize 8 --value '$(APP_VER)'
	$(PKGTOOL) sfo_setentry $@ ATTRIBUTE --type Integer --maxsize 4 --value 0
	$(PKGTOOL) sfo_setentry $@ CATEGORY --type Utf8 --maxsize 4 --value 'gd'
	$(PKGTOOL) sfo_setentry $@ CONTENT_ID --type Utf8 --maxsize 48 --value '$(CONTENT_ID)'
	$(PKGTOOL) sfo_setentry $@ DOWNLOAD_DATA_SIZE --type Integer --maxsize 4 --value 0
	$(PKGTOOL) sfo_setentry $@ SYSTEM_VER --type Integer --maxsize 4 --value 0
	$(PKGTOOL) sfo_setentry $@ TITLE --type Utf8 --maxsize 128 --value "$(TITLE)"
	$(PKGTOOL) sfo_setentry $@ TITLE_ID --type Utf8 --maxsize 12 --value '$(TITLE_ID)'
	$(PKGTOOL) sfo_setentry $@ VERSION --type Utf8 --maxsize 8 --value '$(VERSION)'

$(OUTDIR)/sce_sys/icon0.png: $(ICON) | $(OUTDIR)
	mkdir -p $(OUTDIR)/sce_sys
	convert $< -resize '512x512!' -strip PNG32:$@

$(OUTDIR)/pkg.gp4: $(OUTDIR)/eboot.bin $(OUTDIR)/sce_sys/param.sfo $(OUTDIR)/sce_sys/icon0.png
	cd $(OUTDIR) && $(BIN)/create-gp4 -out pkg.gp4 --content-id=$(CONTENT_ID) --files "eboot.bin sce_sys/param.sfo sce_sys/icon0.png"

$(PKG): $(OUTDIR)/pkg.gp4
	cd $(OUTDIR) && $(PKGTOOL) pkg_build pkg.gp4 .

clean:
	rm -rf $(OUTDIR)

.PHONY: all pkg hx shadps4 clean
