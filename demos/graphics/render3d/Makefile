CC = gcc
CFLAGS = -O3 -fPIC -Wall -std=c11 $(shell pkg-config --cflags tcl)
LIBS = $(shell pkg-config --libs tcl) -lGL -lm

TARGET = render3d_ext.so
SRCS = render3d_ext.c

all: $(TARGET)

$(TARGET): render3d_ext.o
	$(CC) -shared -o $@ $^ $(LIBS)

%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

clean:
	rm -f *.o $(TARGET)
