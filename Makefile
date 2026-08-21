CC ?= gcc
CFLAGS = -Wall -Wextra -D_FILE_OFFSET_BITS=64 -O2
FUSE_CFLAGS = $(shell pkg-config --cflags fuse3 2>/dev/null || pkg-config --cflags fuse)
FUSE_LIBS = $(shell pkg-config --libs fuse3 2>/dev/null || pkg-config --libs fuse)

SRCDIR = src
TARGETS = mkmemefs memefs

all: $(TARGETS)

mkmemefs: $(SRCDIR)/mkmemefs.c
	$(CC) $(CFLAGS) -o $@ $<

memefs: $(SRCDIR)/memefs.c
	$(CC) $(CFLAGS) $(FUSE_CFLAGS) -o $@ $< $(FUSE_LIBS) -pthread

clean:
	rm -f $(TARGETS) *.img *.o
	rm -rf test_mount

.PHONY: all clean
