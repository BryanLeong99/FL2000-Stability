# GPL-2.0. Standalone macOS build of this fork (no upstream artwork required).
BREW ?= /opt/homebrew
USB_PREFIX ?= $(BREW)/opt/libusb
CC = clang
INC = -I"$(USB_PREFIX)/include/libusb-1.0"
LIBS = -L"$(USB_PREFIX)/lib" -lusb-1.0
FW = -framework Foundation -framework CoreGraphics -framework ScreenCaptureKit -framework CoreMedia -framework CoreVideo -framework Metal -framework IOKit -framework DiskArbitration
FLAGS = -arch arm64 -fobjc-arc -O2 -Wall $(INC)
APP = FL2000 Stability.app
BIN = $(APP)/Contents/MacOS/FL2000Display
ID = com.bryandev.fl2000stability
.PHONY: all app recovery-test usb-layout-test unit-test gpu-test check clean
all: app
engine.o: engine.m engine.h usb_layout.h
	$(CC) $(FLAGS) -c engine.m -o $@
app: engine.o app/main.m app/Info.plist recovery_policy.h LICENSE
	mkdir -p "$(APP)/Contents/MacOS" "$(APP)/Contents/Frameworks" "$(APP)/Contents/Resources"
	$(CC) $(FLAGS) app/main.m engine.o $(LIBS) $(FW) -framework AppKit -framework ServiceManagement -o "$(BIN)"
	cp app/Info.plist "$(APP)/Contents/Info.plist"
	cp LICENSE "$(APP)/Contents/Resources/LICENSE.txt"
	cp "$(USB_PREFIX)/COPYING" "$(APP)/Contents/Resources/libusb-LICENSE.txt"
	cp -L "$(USB_PREFIX)/lib/libusb-1.0.dylib" "$(APP)/Contents/Frameworks/libusb-1.0.0.dylib"
	chmod u+w "$(APP)/Contents/Frameworks/libusb-1.0.0.dylib"
	install_name_tool -id @rpath/libusb-1.0.0.dylib "$(APP)/Contents/Frameworks/libusb-1.0.0.dylib"
	@set -e; old=$$(otool -L "$(BIN)" | awk '/libusb/{print $$1; exit}'); test -n "$$old"; if [ "$$old" != "@rpath/libusb-1.0.0.dylib" ]; then install_name_tool -change "$$old" @rpath/libusb-1.0.0.dylib "$(BIN)"; fi
	install_name_tool -add_rpath @executable_path/../Frameworks "$(BIN)"
	codesign --force --sign - "$(APP)/Contents/Frameworks/libusb-1.0.0.dylib"
	codesign --force --sign - --identifier $(ID) "$(APP)"
	codesign --verify --deep --strict "$(APP)"
	plutil -lint "$(APP)/Contents/Info.plist"
recovery-test:
	$(CC) -std=c11 -Wall -Wextra -Werror -pedantic tests/recovery_test.c -o tests/recovery_test
	./tests/recovery_test
unit-test:
	$(CC) $(FLAGS) -w tests/unit_test.m $(LIBS) $(FW) -o tests/unit_test
	./tests/unit_test
gpu-test:
	$(CC) $(FLAGS) -w tools/gpucomp_test.m $(LIBS) $(FW) -o tools/gpucomp_test
	./tools/gpucomp_test
usb-layout-test:
	$(CC) -std=c11 -Wall -Wextra -Werror -pedantic tests/usb_layout_test.c -o tests/usb_layout_test
	./tests/usb_layout_test
check: recovery-test usb-layout-test unit-test gpu-test
clean:
	rm -rf "$(APP)" engine.o tests/recovery_test tests/usb_layout_test tests/unit_test tools/gpucomp_test
