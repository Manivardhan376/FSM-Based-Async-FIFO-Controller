# FSM-Based Asynchronous FIFO Controller

Verilog design of a 64 x 8 asynchronous FIFO controlled by two independent FSMs.
The writer fills the FIFO until it is FULL, then the reader empties it until it is EMPTY,
then the cycle repeats. Writing and reading never happen at the same time.

* FIFO depth 64, data width 8 bits, active-high reset
* Write clock `clkA`, read clock `clkB` (the clocks are asynchronous: clkB starts 2.3 ns after clkA)
* Data pattern `0x00 -> 0x01 -> 0x02 -> 0x03 -> 0x00 -> ...`
* Simulated for 3 clock cases: 100/100 MHz, 100/75 MHz, 75/100 MHz

## Files

| File | Purpose |
|---|---|
| `sync_2ff.v` | 2-flip-flop synchronizer (carries FULL / EMPTY to the other clock side) |
| `fifo_async.v` | Asynchronous FIFO, Gray-code pointers, 64 x 8 |
| `write_fsm.v` | Write FSM (clkA): `IDLE`, `WRITE`, `WAIT_EMPTY` |
| `read_fsm.v` | Read FSM (clkB): `IDLE`, `WAIT_FULL`, `READ`, with data capture and check |
| `top_async_fifo.v` | Top level, connects everything (design file to compile) |
| `tb_async_fifo.v` | Testbench: runs the 3 clock cases at the same time, self-checking |
| `Case-1.png`, `Case-2.png`, `Case-3.png` | Waveforms for each clock case |

## How it works

1. **WRITE phase:** `write_fsm` writes one word per clkA cycle (`wr_en = 1`) until `full` = 1.
2. The FULL flag crosses to clkB through `sync_2ff` (`full_b`). `read_fsm` leaves `WAIT_FULL`.
3. **READ phase:** `read_fsm` reads one word per clkB cycle (`rd_en = 1`) until `empty` = 1.
   Every word is captured in `rx_data` and compared with the expected 0,1,2,3 sequence.
4. The EMPTY flag crosses to clkA (`empty_a`). `write_fsm` leaves `WAIT_EMPTY` and the cycle repeats.

## Results (10 us simulation)

| | Case 1: 100 / 100 MHz | Case 2: 100 / 75 MHz | Case 3: 75 / 100 MHz |
|---|---|---|---|
| Words written / read | 506 / 448 | 437 / 384 | 425 / 384 |
| Complete write+read rounds | 7 | 6 | 6 |
| First FULL (waveform) | ~745 ns | ~745 ns | ~953 ns |
| First EMPTY (waveform) | ~1407 ns | ~1636 ns | ~1617 ns |
| Time of one round | 1330 ns | 1560 ns | 1560 ns |
| Writes while FULL | 0 | 0 | 0 |
| Reads while EMPTY | 0 | 0 | 0 |
| Reading and writing together | 0 | 0 | 0 |
| Wrong data | 0 | 0 | 0 |

## Observations

* **Every phase moves exactly 64 words**, so FULL and EMPTY both appear once per round in all three cases
  and the 0,1,2,3 pattern continues without a break from round to round.
* **Case 1 (equal clocks):** write phase = 64 x 10 ns = 640 ns, read phase = 640 ns. A round takes 1330 ns:
  the extra ~50 ns is the time the flags need to cross the synchronizers (about 5 cycles).
* **Case 2 (clkA faster):** the write phase is short (640 ns) and the read phase is long (64 x 13.33 ns = 853 ns).
  The writer waits in `WAIT_EMPTY` for most of the round. A round takes 1560 ns.
* **Case 3 (clkB faster):** the opposite. The write phase is long (853 ns) and the read phase is short (640 ns),
  so the reader waits in `WAIT_FULL`. A round also takes 1560 ns.
* Cases 2 and 3 have the same round time because they differ only in which side is slower.
  The slower clock sets the length of its phase.
* FULL and EMPTY drop a few cycles *after* the other side starts (about 50 to 70 ns here). That is the 2-FF
  synchronizer delay, and it is why the flags are safe but slightly pessimistic.
* Because the phases do not overlap, throughput (64 words per round, about 41 to 48 M words/s) is lower than
  the clock rate. Overlapping read and write would be faster but is not what this controller is meant to do.

## Waveforms

**Case 1: 100 / 100 MHz**

![Case 1](Case-1.png)

**Case 2: 100 / 75 MHz**

![Case 2](Case-2.png)

**Case 3: 75 / 100 MHz**

![Case 3](Case-3.png)

## Run it

**EDA Playground** (Icarus Verilog 12.0, tick "Open EPWave after run"):
* Put `top_async_fifo.v` in the design pane. It uses `` `include `` for the other four design files,
  so add `sync_2ff.v`, `write_fsm.v`, `fifo_async.v` and `read_fsm.v` as extra tabs with the same names.
* Put `tb_async_fifo.v` in the testbench pane and click Run.
* The log ends with `CASE 1 PASS`, `CASE 2 PASS`, `CASE 3 PASS`.
* In EPWave use Get Signals and add the `c1_`, `c2_`, `c3_` signals.

**Command line:**
```
iverilog -g2005 -o sim.vvp top_async_fifo.v tb_async_fifo.v
vvp sim.vvp
```
(compile only these two files; the others are pulled in by `` `include ``)
