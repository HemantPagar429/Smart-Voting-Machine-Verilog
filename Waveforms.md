# Waveforms

This file explains every signal of the four-candidate Smart Voting Machine in short, simple language.

[Back to the project README](README.md)

## Original GTKWave simulation

![Actual GTKWave output](images/gtkwave-all-four-votes.webp)

The original capture shows four accepted votes, a rejected fifth attempt and a reset. The individual diagrams below are reconstructed from this screenshot and the repository testbench timing (0–190 ns); they are not separately captured simulations.

## 1. Clock (`clk`)

![clk timing diagram](images/waveforms/clk.svg)

The heartbeat of the circuit. The clock changes every 5 ns, so one period is 10 ns (100 MHz). The register and counter act on rising edges.

## 2. Reset (`rst`)

![rst timing diagram](images/waveforms/rst.svg)

HIGH clears the register and counter immediately. Reset is active from 0–10 ns and 160–170 ns; afterward the machine is ready again.

## 3. Candidate inputs (`candidate[3:0]`)

![candidate[3:0] (hex) timing diagram](images/waveforms/candidate.svg)

All four input bits are 1 (`1111`, hex `F`) throughout the testbench. This bus is assigned in the testbench but is not displayed in the supplied GTKWave screenshot.

## 4. Global enable (`en_global`)

![en_global timing diagram](images/waveforms/en-global.svg)

Acts like a Cast Vote button. Each 10 ns HIGH pulse submits a vote request: A at 10 ns, B at 40 ns, C at 70 ns, D at 100 ns and a fifth attempt at 130 ns.

## 5. Candidate selection (`sel[1:0]`)

![sel[1:0] (binary) timing diagram](images/waveforms/sel.svg)

Chooses the candidate: `00` = A, `01` = B, `10` = C, `11` = D. Selecting a candidate does not itself cast a vote.

## 6. Multiplexer output (`mux_out`)

![mux_out timing diagram](images/waveforms/mux-out.svg)

The MUX sends the selected candidate input to the enable gate. Because all four inputs are HIGH, its output remains 1 for the entire test.

## 7. Decoder output (`decoder_out[3:0]`)

![decoder_out[3:0] (hex) timing diagram](images/waveforms/decoder-out.svg)

Converts a valid selection into a one-hot code: A = `0001`, B = `0010`, C = `0100`, D = `1000`. GTKWave displays these as hex 1, 2, 4 and 8. Zero means no new vote request.

## 8. Vote register (`register_out[3:0]`)

![register_out[3:0] (hex) timing diagram](images/waveforms/register-out.svg)

Temporarily stores the one-hot code on the next rising clock edge. The values are captured at 15, 45, 75, 105 and 135 ns.

## 9. Total vote count (`count[7:0]`)

![count[7:0] (hex) timing diagram](images/waveforms/count.svg)

Counts accepted votes on the rising edge after registration. The count rises to 1, 2, 3 and 4 at 25, 55, 85 and 115 ns. It remains 4 during the fifth attempt and returns to zero at 160 ns.

## 10. Maximum vote flag (`max_vote`)

![max_vote timing diagram](images/waveforms/max-vote.svg)

Becomes HIGH when the total reaches four at 115 ns, preventing the fifth vote from increasing the count. Reset at 160 ns clears the count and this flag.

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

**In short:** select → enable → decode → register → count. The count is held at four until reset.
