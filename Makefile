PREFIX  ?= /usr/local
DESTDIR ?=
BINDIR   = $(PREFIX)/bin
MANDIR   = $(PREFIX)/share/man/man1
COMPDIR  = $(PREFIX)/share/bash-completion/completions
DOCDIR   = $(PREFIX)/share/doc/tmproot
VERSION := $(shell sed -n 's/^VERSION="\(.*\)"/\1/p' tmproot)

.PHONY: all install uninstall lint test deb orig source dist clean
all:
	@echo "Nothing to build. Try: make install | make test | make deb"

install:
	install -Dm755 tmproot   $(DESTDIR)$(BINDIR)/tmproot
	install -Dm644 man/tmproot.1 $(DESTDIR)$(MANDIR)/tmproot.1
	install -Dm644 completions/tmproot $(DESTDIR)$(COMPDIR)/tmproot
	install -Dm644 README.md $(DESTDIR)$(DOCDIR)/README.md

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/tmproot $(DESTDIR)$(MANDIR)/tmproot.1 $(DESTDIR)$(COMPDIR)/tmproot
	rm -rf $(DESTDIR)$(DOCDIR)

lint:
	shellcheck -x -S warning tmproot tests/smoke.sh tests/pkg-lifecycle.sh debian/tests/smoke completions/tmproot
	groff -man -Tutf8 -ww -z man/tmproot.1

test:
	sudo tests/smoke.sh

deb:
	dpkg-buildpackage -us -uc -b
	@echo "Built: ../tmproot_$(VERSION)-1_all.deb"

dist:
	git archive --prefix=tmproot-$(VERSION)/ -o tmproot-$(VERSION).tar.gz HEAD

# Upstream tarball for a non-native Debian source package (no debian/ inside).
orig:
	git archive --prefix=tmproot-$(VERSION)/ -o ../tmproot_$(VERSION).orig.tar.gz HEAD -- . ':(exclude)debian'

# Signed-ready source package: ../tmproot_<version>-1.dsc, .debian.tar.xz, _source.changes
source: orig
	dpkg-buildpackage -S -us -uc

clean:
	rm -f tmproot-*.tar.gz
	rm -rf debian/tmproot debian/.debhelper debian/files debian/*.log debian/*.substvars debian/debhelper-build-stamp
