# Waveforms

This file explains every signal of the four-candidate Smart Voting Machine in detail, using simple language.

[Back to the project README](README.md)

## Original GTKWave simulation

![Actual GTKWave output](images/gtkwave-all-four-votes.webp)

The original capture shows four accepted votes, a rejected fifth attempt and a reset. The individual diagrams below are reconstructed from this screenshot and the repository testbench timing (0–190 ns); they are not separately captured simulations.

## How to read the diagrams

- The horizontal axis shows simulation time in nanoseconds (ns).
- A single-bit signal is HIGH when it is 1 and LOW when it is 0.
- A bus contains several bits; the value written inside the bus shows their combined binary or hexadecimal value.
- Vertical transitions show when a signal changes.
- All diagrams share the same 0–190 ns time scale so you can compare when events occur.

## 1. Clock (`clk`)

![clk timing diagram](images/waveforms/clk.svg)

The clock is like the **heartbeat** of the voting machine. It tells the register and counter when to perform their work.

- It changes from LOW (0) to HIGH (1), then back to LOW.
- A rising edge is the instant the clock changes from 0 to 1.
- HIGH time = 5 ns, LOW time = 5 ns, and one complete clock period = 10 ns.
- The simulated frequency is 100 MHz, with a 50% duty cycle.

The rising edges occur at 5, 15, 25, 35 ns and so on. The decoder does not wait for the clock; however, the register and counter both use the rising edges. For example, Candidate A is stored at 15 ns and counted at 25 ns.

## 2. Reset (`rst`)

![rst timing diagram](images/waveforms/rst.svg)

Reset works like the **clear button on a calculator**. It removes previous votes and starts the total from zero.

| rst | Meaning |
| --- | --- |
| 0 | Normal operation |
| 1 | Clear the vote register and vote counter |

In this simulation:

- **0–10 ns:** Reset is HIGH at the beginning, so the register and total count are zero.
- **10–160 ns:** Reset is LOW, allowing normal voting. The total eventually reaches four.
- **160–170 ns:** Reset becomes HIGH again, immediately clearing the count from 04 to 00 and making max_vote LOW.
- **170–190 ns:** Reset is LOW and the machine is ready for another round.

This is an active-high asynchronous reset. It does not need to wait for a rising clock edge.

## 3. Candidate inputs (`candidate[3:0]`)

![candidate[3:0] (hex) timing diagram](images/waveforms/candidate.svg)

This four-bit input represents the signals available for the four candidates. Each bit belongs to one candidate.

| Bit | Candidate | Input in this simulation |
| --- | --- | --- |
| candidate[0] | A | 1 |
| candidate[1] | B | 1 |
| candidate[2] | C | 1 |
| candidate[3] | D | 1 |

The testbench sets the bus to binary 1111 (hexadecimal F) throughout the simulation. This means every candidate input is available to be selected. It does **not** mean four votes have already been counted. The voter still needs to select a candidate and activate the voting enable.

For example, if the candidate bus were 0101 instead, only A and C would have HIGH input bits. Selecting B or D would make the MUX output LOW and block a new vote.

**Note:** The candidate bus is not shown in the original GTKWave screenshot; this individual diagram is based on the testbench assignment.

## 4. Global enable (`en_global`)

![en_global timing diagram](images/waveforms/en-global.svg)

This signal works like a **Cast Vote button**.

- When en_global is 0, the decoder produces zero, so it does not generate any new vote code.
- When en_global is 1, the chosen candidate can submit a vote if its selected MUX input is HIGH.

| HIGH interval (ns) | Requested vote |
| --- | --- |
| 10–20 | A |
| 40–50 | B |
| 70–80 | C |
| 100–110 | D |
| 130–140 | A again (fifth attempt) |

Each pulse lasts one clock period, 10 ns. The fifth pulse still appears in the waveform because the testbench requests another vote. The counter rejects that request because the maximum limit has already been reached.

The enable must be pulsed for one clock period in this design. Holding it HIGH across multiple rising clock edges can register repeated votes; the RTL does not implement button debouncing or edge detection.

## 5. Candidate selection (`sel[1:0]`)

![sel[1:0] (binary) timing diagram](images/waveforms/sel.svg)

The two-bit selection signal tells the multiplexer and decoder **which candidate has been chosen**. Two bits can represent four different selections.

| Time interval (ns) | sel | Candidate |
| --- | --- | --- |
| 0–40 | 00 | A |
| 40–70 | 01 | B |
| 70–100 | 10 | C |
| 100–130 | 11 | D |
| 130–190 | 00 | A |

For example, at 40 ns sel changes to 01. This selects Candidate B. Because en_global also becomes HIGH, the decoder generates B's one-hot code.

Notice that sel remains 00 after 140 ns even when voting is disabled. This is normal: selecting a candidate is different from submitting a vote.

## 6. Multiplexer output (`mux_out`)

![mux_out timing diagram](images/waveforms/mux-out.svg)

The 4:1 multiplexer is like a four-way switch. It receives four input bits and passes only the selected bit to its one-bit output.

| sel | Selected input | mux_out in this test |
| --- | --- | --- |
| 00 | candidate[0] (A) | 1 |
| 01 | candidate[1] (B) | 1 |
| 10 | candidate[2] (C) | 1 |
| 11 | candidate[3] (D) | 1 |

All four candidate inputs are 1, so mux_out stays HIGH from 0 to 190 ns, even when sel changes. This is expected.

The decoder's enable is the AND of mux_out and en_global. Therefore, a HIGH mux_out does not automatically create a vote. Both signals must be HIGH.

The constant HIGH result confirms the expected behavior for the all-ones input pattern, but other input patterns would be needed to fully test the MUX.

## 7. Decoder output (`decoder_out[3:0]`)

![decoder_out[3:0] (hex) timing diagram](images/waveforms/decoder-out.svg)

The 2:4 decoder converts the two-bit selection into a four-bit **one-hot code**. One-hot means exactly one bit is HIGH for the selected candidate.

| Vote request | sel | Binary decoder output | Hex displayed in GTKWave |
| --- | --- | --- | --- |
| A | 00 | 0001 | 1 |
| B | 01 | 0010 | 2 |
| C | 10 | 0100 | 4 |
| D | 11 | 1000 | 8 |
| Disabled | Any | 0000 | 0 |

The decoder is a combinational block, so in the simulation its output changes when selection or enable changes, without waiting for a clock edge.

| Time interval (ns) | Decoder output | Meaning |
| --- | --- | --- |
| 0–10 | 0 | No request |
| 10–20 | 1 | A |
| 40–50 | 2 | B |
| 70–80 | 4 | C |
| 100–110 | 8 | D |
| 130–140 | 1 | Fifth attempt (A) |
| Remaining intervals | 0 | No new request |

The values 1, 2, 4 and 8 identify candidates; they are **not vote totals**. In particular, hexadecimal 8 means Candidate D, not eight votes. The decoder also still generates A's code during the fifth attempt because the maximum flag blocks the counter, not the decoder.

## 8. Vote register (`register_out[3:0]`)

![register_out[3:0] (hex) timing diagram](images/waveforms/register-out.svg)

The vote register is a small temporary memory consisting of four D flip-flops. It stores the decoder's four-bit output at a rising clock edge.

Unlike the decoder, register_out does not change immediately when en_global changes. It waits until the next rising edge.

| Candidate | Decoder becomes active | Register stores code | Register clears | Stored hex code |
| --- | ---: | ---: | ---: | --- |
| A | 10 ns | 15 ns | 25 ns | 1 |
| B | 40 ns | 45 ns | 55 ns | 2 |
| C | 70 ns | 75 ns | 85 ns | 4 |
| D | 100 ns | 105 ns | 115 ns | 8 |
| Fifth attempt | 130 ns | 135 ns | 145 ns | 1 |

For A, the decoder produces 0001 at 10 ns. At 15 ns, the rising clock edge arrives and the register stores 0001. At 20 ns the decoder clears, but the register keeps its stored value until the rising edge at 25 ns.

This is why register_out looks similar to decoder_out but is shifted by 5 ns in this test. The fifth request can still be stored; acceptance is decided by the counter. The register is temporary memory, not a permanent tally for each candidate.

## 9. Total vote count (`count[7:0]`)

![count[7:0] (hex) timing diagram](images/waveforms/count.svg)

This is the main result of the voting machine: the **combined number of accepted votes**. The counter uses an eight-bit output, but the logic limits its value to four.

The counter increases by one on a rising clock edge when the previous register value is nonzero and max_vote is LOW. It does not add the numeric decoder code: a D vote (code 8) still adds exactly one.

| Time interval (ns) | GTKWave count (hex) | Decimal total | Explanation |
| --- | --- | ---: | --- |
| 0–25 | 00 | 0 | No counted votes yet |
| 25–55 | 01 | 1 | A accepted |
| 55–85 | 02 | 2 | B accepted |
| 85–115 | 03 | 3 | C accepted |
| 115–160 | 04 | 4 | D accepted; limit reached |
| 160–190 | 00 | 0 | Reset cleared the count |

**Why does the count update later?** At 10 ns A is requested. At 15 ns the register stores A, but the counter reads the old register value (zero). At 25 ns the counter sees the stored A code, so it increases to one. The register also clears at 25 ns, but the counter has already read its previous value.

The same process repeats for the other candidates. The fifth attempt at 145 ns cannot increase 04 to 05 because max_vote is HIGH.

![Vote count versus time](images/vote-count.svg)

This is a total counter, not four independent candidate counters.

## 10. Maximum vote flag (`max_vote`)

![max_vote timing diagram](images/waveforms/max-vote.svg)

This flag is like a **Voting Full indicator**. It tells the counter that the maximum allowed total has been reached.

The Verilog condition is:

```verilog
assign max_vote = (count == 8'd4);
```

| Time interval (ns) | max_vote | Meaning |
| --- | --- | --- |
| 0–115 | 0 | Fewer than four votes counted |
| 115–160 | 1 | Four votes counted; extra increments blocked |
| 160–190 | 0 | Total has been reset to zero |

When D's vote is counted at 115 ns, count changes to 4 and max_vote becomes HIGH. When another A vote is requested at 130 ns, the decoder and register still operate. However, at 145 ns the counter sees the existing HIGH maximum flag and does not increment.

When reset becomes HIGH at 160 ns, the count clears to zero. As a result max_vote automatically returns LOW. This confirms the four-vote limit and the reset behavior in the supplied waveform.

## Summary of voting events

| Event | Vote request | Register captures | Count update | Total |
| --- | ---: | ---: | ---: | ---: |
| Initial reset | — | — | 0 ns | 0 |
| Candidate A | 10 ns | 15 ns | 25 ns | 1 |
| Candidate B | 40 ns | 45 ns | 55 ns | 2 |
| Candidate C | 70 ns | 75 ns | 85 ns | 3 |
| Candidate D | 100 ns | 105 ns | 115 ns | 4 |
| Fifth attempt (A) | 130 ns | 135 ns | 145 ns (blocked) | 4 |
| Final reset | — | — | 160 ns | 0 |

## Complete example: Candidate A

| Step | Time | What happens |
| --- | ---: | --- |
| 1 | 10 ns | Reset is LOW, sel = 00 and en_global goes HIGH. |
| 2 | 10 ns | MUX output is 1 and decoder immediately generates 0001. |
| 3 | 15 ns | Register captures 0001 on a rising clock edge. |
| 4 | 20 ns | Global enable goes LOW and decoder returns to 0000. |
| 5 | 25 ns | Counter reads the previous registered value and increments to one. Register clears. |

The other candidates follow the same process. After four accepted votes, the maximum flag prevents further counting until reset.

**In short:** select → enable → decode → register → count. The count is held at four until reset.
