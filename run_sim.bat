vsim -voptargs=+acc work.risc8_core_tb -do "
  run -all
  quit -f
" > transcript.txt
