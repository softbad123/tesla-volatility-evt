# Thin wrapper so that `make` and `make clean` work where make is available.
# On Windows without make, just run:  Rscript R/99_run_all.R

RSCRIPT ?= Rscript

.PHONY: all data clean check

all:
	$(RSCRIPT) R/99_run_all.R

data:
	$(RSCRIPT) data/fetch_data.R

clean:
	rm -rf output/tables/*.csv output/figures/*.png
