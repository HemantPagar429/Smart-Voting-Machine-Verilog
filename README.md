# Smart Voting Machine — Verilog RTL

**Four reusable IP blocks · Hierarchical design · Verilator · GTKWave**

An educational digital voting system that selects one of four candidates (A–D), registers a valid vote on a clock edge, counts accepted votes and stops when the total reaches four. An active-high reset clears the machine for another round.

## Architecture

![Corrected RTL block diagram](images/block-diagram.svg)

The diagram is redrawn from the supplied case-study reference and shows the actual RTL wiring:

- The candidate bus has four input bits. The MUX selects **one bit**, not a two-bit address.
- The decoder receives the same two-bit selection bus directly; its enable is the AND of the MUX output and the global enable.
- Four D flip-flops store the one-hot decoder code.
- The counter increments once for each nonzero registered code and saturates at four.
- Clock and reset connect to the two sequential blocks, not to the combinational MUX and decoder.

The case-study reference labels the counter as both a two-bit counter and a 0–4 counter. Two bits cannot represent 4 (three bits are required). This implementation deliberately retains the **eight-bit count bus** visible in the supplied GTKWave screenshot, while limiting the count to 4. The maximum flag indicates four accepted votes, not whether all candidate inputs are high.

## IP blocks

| Block | File | Function |
| --- | --- | --- |
| 1 | `mux4to1.v` | Selects candidate input D0, D1, D2 or D3. |
| 2 | `decoder2to4.v` | Generates a one-hot candidate code when enabled. |
| 3 | `vote_register.v` | Stores the code on the positive clock edge; asynchronous reset clears all bits. |
| 4 | `vote_counter.v` | Increments the total for a registered vote unless the limit has been reached. |
| Integration | `smart_voting_machine.v` | Connects the four IP blocks. |
| Verification | `tb_smart_voting_machine.v` | Self-checking testbench with four votes, a fifth attempt and reset. |

### Candidate selection

| Candidate | sel[1:0] | Decoder (binary) | GTKWave (hex) |
| --- | --- | --- | --- |
| A | 00 | 0001 | 1 |
| B | 01 | 0010 | 2 |
| C | 10 | 0100 | 4 |
| D | 11 | 1000 | 8 |
| No new vote | any | 0000 | 0 |

The one-hot codes identify candidates; they are **not** vote totals.

## Inputs and outputs

| Signal | Width | Meaning |
| --- | --- | --- |
| clk | 1 | Clock (10 ns period in the testbench). |
| rst | 1 | Active-high asynchronous reset. |
| candidate | 4 | Candidate input bits; a selected bit must be high to allow the vote. |
| sel | 2 | Candidate selection. |
| en_global | 1 | Voting request; pulse for one clock period. |
| count | 8 | Combined total of accepted votes (0–4). |
| max_vote | 1 | High when count equals four. |

## Working principle

1. Choose a candidate using `sel`.
2. Raise `en_global` for a single clock period. If the selected MUX input is high, the decoder generates the matching one-hot code.
3. The vote register captures that code on the next rising edge.
4. On the following rising edge, the counter reads the registered vote and increments.
5. At count = 4, `max_vote` becomes high and further increments are blocked. The decoder and register can still show attempted votes, but the total stays at four.
6. Raising `rst` clears the register and counter immediately; the maximum flag returns low.

## Actual simulation waveform

![User-supplied GTKWave waveform showing all four votes, fifth rejection and reset](images/gtkwave-all-four-votes.webp)

This is the original output screenshot supplied by the project author. The repository recreates the RTL and preserves the same 190 ns testbench timing. The testbench has additional one-hot checks; the screenshot is from the author's preceding testbench, not a newly generated capture.

<details>
<summary>Earlier two-vote simulation (A and C only)</summary>

![Original two-vote GTKWave capture](images/gtkwave-initial-two-votes.webp)

This earlier screenshot documents the initial prototype, before the four-vote limit and all-candidate test were added.

</details>

### Waveform explanation

For separate timing diagrams and brief explanations of all ten signals, see **[Waveforms.md](Waveforms.md)**.

| Waveform | What to observe |
| --- | --- |
| clk | A rising edge every 10 ns. |
| rst | High from 0–10 ns and 160–170 ns; clears registered votes and count. |
| en_global | Five 10 ns pulses starting at 10, 40, 70, 100 and 130 ns. |
| mux_out | Always 1 because all four candidate input bits are 1 in this test. |
| sel | Changes from 00 to 01, 10, 11, then 00. |
| decoder_out | One-hot pulse for each selection: 1, 2, 4, 8, 1. |
| register_out | Follows the decoder at the next rising clock edge. |
| count | 00 → 01 → 02 → 03 → 04 → 00; no increment on fifth attempt. |
| max_vote | High from 115 to 160 ns, while count is 4. |

### Results

| Candidate / event | Decoder active (ns) | Register captures (ns) | Count event (ns) | Total | max_vote |
| --- | ---: | ---: | ---: | ---: | ---: |
| Initial reset | — | — | 0 | 0 | 0 |
| A | 10 | 15 | 25 | 1 | 0 |
| B | 40 | 45 | 55 | 2 | 0 |
| C | 70 | 75 | 85 | 3 | 0 |
| D | 100 | 105 | 115 | 4 | 1 |
| Fifth attempt (A) | 130 | 135 | 145 | 4 | 1 |
| Final reset | — | — | 160 | 0 | 0 |

![Expected vote count over time](images/vote-count.svg)

**Example:** at 10 ns, A is selected and voting is enabled. At 15 ns, the register captures 0001. At 25 ns, the counter reads the previous register value and increments to 1. This two-edge behavior follows from nonblocking assignments in the clocked RTL.

## Run the project

Tools: Verilog HDL, Verilator 5.x with timing and trace support, GTKWave, a C++ compiler, Make and optionally VS Code / Ubuntu WSL.

From the repository directory:

```bash
make sim
make wave
```

Or compile and run manually:

```bash
verilator --binary --timing --trace \
  --top-module tb_smart_voting_machine \
  mux4to1.v decoder2to4.v vote_register.v \
  vote_counter.v smart_voting_machine.v tb_smart_voting_machine.v
./obj_dir/Vtb_smart_voting_machine
gtkwave voting.vcd
```

In GTKWave, open the DUT scope and add clk, rst, candidate, sel, en_global, mux_out, decoder_out, register_out, count and max_vote. Select Zoom Fit to see the full 190 ns sequence.

The self-checking testbench uses `$fatal` for unexpected decoder, register, count or maximum-flag values. The expected final terminal message is `ALL SIX TEST CASES PASSED` (four votes, extra attempt and reset). The updated self-checking testbench should be re-run locally; a simulator was not available in the repository preparation environment.

## Scope and limitations

- This is a learning project, not a certified election system.
- The total counter combines all candidates; there are no individual candidate tallies.
- A high voting enable held across multiple cycles can count more than once. Use a one-clock pulse.
- The supplied capture sets every candidate input high. Exhaustive MUX tests with mixed input patterns, disabled requests, and reset during an in-flight vote are future verification work.
- A physical FPGA implementation would need input synchronization, debouncing, and appropriate voting security controls.

## Future improvements

Individual candidate counters, pulse detection, configurable capacity, FPGA implementation, and additional automated test cases.

## Author

Hemant Pagar — Digital Electronics / VLSI / RTL Design learning project.
