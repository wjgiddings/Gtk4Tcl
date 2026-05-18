# Makefile for Gtk4Tcl
PACKAGE_NAME = Gtk4Tcl
VERSION = 1.1.0

CC = gcc
CFLAGS = -fPIC -Wall -fvisibility=hidden $(shell pkg-config --cflags gtk4 libffi tcl8.6 libspelling-1 vte-2.91-gtk4)
LIBS = $(shell pkg-config --libs gtk4 libffi tcl8.6 libspelling-1 vte-2.91-gtk4) -lGL -ldl -lX11

SRC_DIR = src
TARGET = $(SRC_DIR)/gtk4tcl.so
OBJS = $(SRC_DIR)/tcl_gtk_ffi.o

all: $(TARGET) docs stubs

$(TARGET): $(OBJS)
	$(CC) -shared -o $@ $^ $(LIBS)

$(SRC_DIR)/%.o: $(SRC_DIR)/%.c
	$(CC) $(CFLAGS) -c $< -o $@

clean:
	rm -f $(OBJS) $(TARGET)
	rm -rf docs/*.html
	rm -rf devdocs/*.html devdocs/*.svg devdocs/*.dot
	rm -f *.deb
	rm -rf deb_build
	rm -f Gtk4Tcl_Stubs.tcl
	rm -f $(PACKAGE_NAME)-Docs-Dashboard-*.zip



test: all
	TCLLIBPATH=. tclsh demos/commands/css_demo.tcl

ci: all
	@echo "Running CI automated tests..."
	TCLLIBPATH=. tclsh scripts/ci_test.tcl

# Installation
DESTDIR ?=
PREFIX ?= /usr/local
INSTALL_DIR = $(DESTDIR)$(PREFIX)/lib/tcltk/$(PACKAGE_NAME)$(VERSION)

install: all
	mkdir -p $(INSTALL_DIR)
	cp pkgIndex.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl.tcl $(INSTALL_DIR)/
	# Copy modular components, excluding development artifacts
	cp src/Gtk4Tcl_Core.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Config.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Widgets.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_DnD.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Data.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Builder.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_List.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Theme.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Profile.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Lint.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_GL.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Media.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Web.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Source.tcl $(INSTALL_DIR)/
	cp src/Gtk4Tcl_Terminal.tcl $(INSTALL_DIR)/
	cp src/gtk4tcl.so $(INSTALL_DIR)/
	cp Gtk4Tcl_Stubs.tcl $(INSTALL_DIR)/
	cp LICENSE $(INSTALL_DIR)/
	cp license.terms $(INSTALL_DIR)/
	cp changelog $(INSTALL_DIR)/
	mkdir -p $(INSTALL_DIR)/docs
	cp docs/*.html $(INSTALL_DIR)/docs/
	cp docs/*.css $(INSTALL_DIR)/docs/
	cp docs/*.js $(INSTALL_DIR)/docs/
	cp docs/*.png $(INSTALL_DIR)/docs/

deb: all
	@echo "Building Debian package..."
	@rm -rf deb_build
	@mkdir -p deb_build/DEBIAN
	@mkdir -p deb_build/usr/lib/tcltk/$(PACKAGE_NAME)$(VERSION)
	@$(MAKE) install DESTDIR=deb_build PREFIX=/usr
	@mkdir -p deb_build/usr/share/doc/gtk4tcl
	@cp LICENSE deb_build/usr/share/doc/gtk4tcl/copyright
	@cp changelog deb_build/usr/share/doc/gtk4tcl/changelog.Debian
	@gzip -9n deb_build/usr/share/doc/gtk4tcl/changelog.Debian
	@echo "Package: gtk4tcl" > deb_build/DEBIAN/control
	@echo "Version: $(VERSION)" >> deb_build/DEBIAN/control
	@echo "Section: libs" >> deb_build/DEBIAN/control
	@echo "Priority: optional" >> deb_build/DEBIAN/control
	@echo "Architecture: $(shell dpkg --print-architecture)" >> deb_build/DEBIAN/control
	@echo "Depends: libgtk-4-1, tcl (>= 8.6), libffi8, libspelling-1-1, libvte-2.91-gtk4-0" >> deb_build/DEBIAN/control
	@echo "Maintainer: wjgiddings <wjgiddings@gmail.com>" >> deb_build/DEBIAN/control
	@echo "Description: Gtk4Tcl - A modern GTK4 bridge for Tcl." >> deb_build/DEBIAN/control
	@echo " Gtk4Tcl provides a high-level, Tcl-friendly API for building GTK4 applications." >> deb_build/DEBIAN/control
	@echo " It includes GtkBuilder support, MVC data binding, and a custom widget framework." >> deb_build/DEBIAN/control
	@dpkg-deb --build deb_build $(PACKAGE_NAME)-$(VERSION).deb
	@rm -rf deb_build
	@echo "Package created: $(PACKAGE_NAME)-$(VERSION).deb"

uninstall:
	rm -rf $(INSTALL_DIR)

reinstall: uninstall install

docs: $(TARGET)
	@echo "Generating User documentation..."
	@mkdir -p docs
	@TCLLIBPATH=. tclsh scripts/generate_docs.tcl

dev-docs: $(TARGET)
	@mkdir -p devdocs
	@TCLLIBPATH=. tclsh scripts/generate_devdocs.tcl

stubs: $(TARGET)
	@echo "Generating API Stub definitions..."
	@TCLLIBPATH=. tclsh scripts/generate_stubs.tcl

install-deps:
	@echo "Installing system dependencies..."
	@sudo apt-get update && sudo apt-get install -y \
		gcc make pkg-config tcl-dev libgtk-4-dev libffi-dev libspelling-1-dev

dist: all
	@echo "Creating release bundle..."
	@rm -rf $(PACKAGE_NAME)-$(VERSION)
	@mkdir -p $(PACKAGE_NAME)-$(VERSION)/src
	@mkdir -p $(PACKAGE_NAME)-$(VERSION)/docs
	@mkdir -p $(PACKAGE_NAME)-$(VERSION)/demos
	@mkdir -p $(PACKAGE_NAME)-$(VERSION)/scripts
	@cp pkgIndex.tcl $(PACKAGE_NAME)-$(VERSION)/
	@cp Gtk4Tcl_Stubs.tcl $(PACKAGE_NAME)-$(VERSION)/
	@cp src/Gtk4Tcl*.tcl $(PACKAGE_NAME)-$(VERSION)/src/
	@rm -f $(PACKAGE_NAME)-$(VERSION)/src/Gtk4Tcl_stripped.tcl
	@rm -f $(PACKAGE_NAME)-$(VERSION)/src/Gtk4Tcl~bak.tcl
	@cp src/*.c $(PACKAGE_NAME)-$(VERSION)/src/
	@cp src/gtk4tcl.so $(PACKAGE_NAME)-$(VERSION)/src/
	@cp -r docs/* $(PACKAGE_NAME)-$(VERSION)/docs/
	@cp -r demos/* $(PACKAGE_NAME)-$(VERSION)/demos/
	@cp -r scripts/* $(PACKAGE_NAME)-$(VERSION)/scripts/
	@cp Makefile $(PACKAGE_NAME)-$(VERSION)/
	@cp README.md $(PACKAGE_NAME)-$(VERSION)/
	@cp LICENSE $(PACKAGE_NAME)-$(VERSION)/
	@cp license.terms $(PACKAGE_NAME)-$(VERSION)/
	@cp changelog $(PACKAGE_NAME)-$(VERSION)/
	@tar -cjf $(PACKAGE_NAME)-$(VERSION).tar.bz2 $(PACKAGE_NAME)-$(VERSION)
	@rm -rf $(PACKAGE_NAME)-$(VERSION)
	@echo "Bundle created: $(PACKAGE_NAME)-$(VERSION).tar.bz2"
	
backup:
	@echo "Creating timestamped backup..."
	@zip -r $(PACKAGE_NAME)-$(shell date +%Y%m%d_%H%M%S).zip . -x "src/*.o" -x "src/*.so" -x "*.deb" -x "deb_build/*" -x ".git/*" -x "Gtk4Tcl-*.tar.bz2"

docs-dash-zip: all dev-docs
	@echo "Creating documentation and dashboard zipfile..."
	@rm -rf $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)
	@mkdir -p $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/src
	@cp pkgIndex.tcl $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp Gtk4Tcl_Stubs.tcl $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp Gtk4Tcl_Dashboard.tcl $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp README.md $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp LICENSE $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp license.terms $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp changelog $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp src/Gtk4Tcl*.tcl $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/src/
	@rm -f $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/src/Gtk4Tcl_stripped.tcl
	@rm -f $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/src/Gtk4Tcl~bak.tcl
	@cp src/gtk4tcl.so $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/src/
	@cp -r docs $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp -r devdocs $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@cp -r demos $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)/
	@zip -r $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION).zip $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)
	@rm -rf $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION)
	@echo "Zipfile created: $(PACKAGE_NAME)-Docs-Dashboard-$(VERSION).zip"


release: all deb dist docs-dash-zip
	@echo "Gtk4Tcl v$(VERSION) release artifacts generated."

.PHONY: all clean test install uninstall reinstall docs dev-docs stubs install-deps deb dist release backup docs-dash-zip

