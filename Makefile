CC      ?= gcc
CFLAGS  ?= -O2 -Wall -Wextra -Wshadow -Wformat=2 -Wno-unused-parameter
PKGS     = gtk+-3.0 x11 gl
SAN      = -O1 -g -fno-omit-frame-pointer -fsanitize=address,undefined

dolar-saver: dolar-saver.c
	$(CC) $(CFLAGS) $$(pkg-config --cflags $(PKGS)) -o $@ $< $$(pkg-config --libs $(PKGS)) -lm

# binario de teste com AddressSanitizer e UBSan: acusa acesso invalido a
# memoria, estouro e vazamento. Nao e para instalar.
dolar-saver-asan: dolar-saver.c
	$(CC) $(SAN) $(ASAN_DEFS) -Wall -Wextra -Wno-unused-parameter $$(pkg-config --cflags $(PKGS)) -o $@ $< $$(pkg-config --libs $(PKGS)) -lm

asan: dolar-saver-asan

# dados malformados x tamanhos de tela, sob os sanitizers
check: dolar-saver-asan
	./tests/check.sh

clean:
	rm -f dolar-saver dolar-saver-asan

.PHONY: asan check clean
