define greet
printf '%s\n' hello
printf '%s\n' world
endef

ifdef FAST
all: fast
else ifdef SLOW
all:
ifdef VERBOSE
	$(greet)
else
	@echo hello
endif
	@echo done
else
all:
	@echo other
endif
