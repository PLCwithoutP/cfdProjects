#!/bin/bash
/bin/python3 plot_ttr_vs_time.py \
	--case "hB_case4_TTR_dsmc" .  \
	--field Ttra_mixture \
	--title "N2-N V-T & C-V Relaxation" \
	--output n2n_vt_cv_ttr_dsmc.png \
	--export-csv

/bin/python3 plot_ttr_vs_time.py \
	--case "hB_case4_TVib_dsmc" .  \
	--field Tvib_N2 \
	--title "N2-N V-T & C-V Relaxation" \
	--output n2n_vt_cv_tvib_dsmc.png \
	--export-csv

/bin/python3 plot_relaxation.py \
    --case "$ T_{tr} $ (dsmcFoam+)" hB_case4_TTR_dsmc.csv \
    --case "$ T_{vib, N_2} $ (dsmcFoam+)" hB_case4_TVib_dsmc.csv \
    --field "Temp" \
    --title "N2-N V-T & C-V Relaxation Comparison" \
    --output n2n_vt_cv_relaxation.png \
    --export-csv

open n2n_vt_cv_relaxation.png
