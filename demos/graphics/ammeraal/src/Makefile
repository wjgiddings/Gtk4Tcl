CC=gcc
CFLAGS=-O2 -Wall -lm

SRCS=$(wildcard *.c)
# Filter out trafo.c since it's an object file needed by others, not a standalone binary
BINS=$(filter-out trafo, $(SRCS:.c=))

all: $(BINS)

%: %.c
	$(CC) $< -o $@ $(CFLAGS)

# Some programs need trafo.c linked in
genrota: genrota.c trafo.c
	$(CC) genrota.c trafo.c -o genrota $(CFLAGS)

cable: cable.c trafo.c
	$(CC) cable.c trafo.c -o cable $(CFLAGS)

clean:
	rm -f $(BINS) *.o
