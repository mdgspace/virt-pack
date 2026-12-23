CC := cc
SRC := src/main.c src/make.c
OBJS := $(SRC:.c=.o)

PREFIX ?= /usr/local
CFLAGS += -DPREFIX=\"$(PREFIX)\"
BINDIR := $(PREFIX)/bin
SCRIPTDIR := $(PREFIX)/share/virt-pack

all: virt-pack

virt-pack: $(OBJS)
	$(CC) -o $@ $^ $(CFLAGS)

install: all
	mkdir -p $(DESTDIR)$(BINDIR) $(DESTDIR)$(SCRIPTDIR)
	install virt-pack $(DESTDIR)$(BINDIR)
	cp -r scripts $(DESTDIR)$(SCRIPTDIR)
	chmod -R 755 $(DESTDIR)$(SCRIPTDIR)/scripts

uninstall:
	rm -f $(DESTDIR)$(BINDIR)/virt-pack
	rm -rf $(DESTDIR)$(SCRIPTDIR)

clean:
	rm -f virt-pack src/*.o

.PHONY: all install uninstall clean
