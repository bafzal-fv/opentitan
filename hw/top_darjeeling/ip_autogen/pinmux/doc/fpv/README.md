# Pinmux FPV plan

This plan scopes block-level formal property verification (FPV) of the complete [pinmux][], including its register banks.
The [requirements](requirements.md) state the expected behavior, and the [testplan](../../data/pinmux_env_fpv_testplan.hjson) lists the checks for each requirement.

## Verification boundary

The primary contains the single TL-UL interface, registers, sleep retention and wakeup logic.

The checks verify behavior at the Pinmux top-level interfaces with input stimulus constrained by the [environment assumptions][assumptions].

| Interface                       | Environment                                                                                             | Pinmux behavior checked |
| ------------------------------- | ------------------------------------------------------------------------------------------------------- | ----------------------- |
| Peripherals                     | Output data and output enables are unconstrained.                                                       | Each peripheral input receives its selected multiplexed I/O (MIO) source or its fixed dedicated I/O (DIO) connection. |
| Pad ring                        | Each pad input changes independently.                                                                   | Output data, output enable and attributes of each pad. |
| TL-UL host                      | The [host assumptions][assumptions] apply, and request fields may be malformed.                         | The response to each request, including error responses for malformed requests. |
| Alert handler                   | The [handshake assumptions][assumptions] apply.                                                         | Fatal alert signaling and the [ping response][r-fatal-alert]. |
| Power manager                   | The [power manager assumptions][assumptions] apply.                                                     | Pad wakeup requests. |
| Clock and reset managers        | The [always-on clock](#clocks) runs at one fifth of `clk_i`, and each reset is applied once at startup. | Asynchronous behavior at clock-domain crossings. |

## Verification scope

### Features in scope

| Feature requirements                                                 | Testpoints |
| -------------------------------------------------------------------- | ---------- |
| [Input selection][r-input-selection]                                 | [`input_select`](../../data/pinmux_env_fpv_testplan.hjson#input_select), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Output selection][r-output-selection]                               | [`output_select`](../../data/pinmux_env_fpv_testplan.hjson#output_select), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Pad attributes][r-pad-attributes]                                   | [`pad_attr`](../../data/pinmux_env_fpv_testplan.hjson#pad_attr), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Sleep retention][r-sleep-retention]                                 | [`sleep_retention`](../../data/pinmux_env_fpv_testplan.hjson#sleep_retention), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Register banks and bus][r-register-block-and-bus]                   | [`register_block`](../../data/pinmux_env_fpv_testplan.hjson#register_block), [`tlul_bus`](../../data/pinmux_env_fpv_testplan.hjson#tlul_bus), [`alert`](../../data/pinmux_env_fpv_testplan.hjson#alert), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Register locks][r-register-locks]                                   | [`register_block`](../../data/pinmux_env_fpv_testplan.hjson#register_block), [`regwen`](../../data/pinmux_env_fpv_testplan.hjson#regwen), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Wakeup detectors][r-wakeup-detectors]                               | [`wakeup_detect`](../../data/pinmux_env_fpv_testplan.hjson#wakeup_detect), [`wakeup_cause`](../../data/pinmux_env_fpv_testplan.hjson#wakeup_cause), [`wakeup_sync`](../../data/pinmux_env_fpv_testplan.hjson#wakeup_sync) |

### Security countermeasures

The [register description][register-description] declares the security countermeasures, and the [requirements page][r-security] maps each one to its requirements.
The [security countermeasure testplan][sec-cm-testplan] lists a standard testpoint for each countermeasure except `LC_HW_DEBUG_CLR.INTERSIG.MUBI`, which the FPV testpoint `debug_enable` checks.

### Out of scope

* **Wakeup with `clk_i` stopped.**
  The proofs keep `clk_i` running for pad wakeup.
  This clock can stop during [sleep][].
* **Reset during operation.**
  The proofs apply reset only at startup.
  The [reset structure checks](#reset-structure-checks) cover part of that gap by tracing which resets reach the register state.
* **Alert signaling faults.**
  The proofs never corrupt the alert ping and acknowledge pairs, so they do not check these faults or the [in-band reset][alert-reset-local].
  The FPV testbenches of the alert primitives check them on `prim_alert_sender`, which the pinmux instantiates.

## Types of FPV checks

In testplan tables with a Kind column, each check has one or two of these types.

| Check type                    | What the check establishes |
| ----------------------------- | -------------------------- |
| `forward`                     | A trigger or a condition produces the required response. |
| `backward`                    | A response occurs only after or together with its trigger or condition. |
| Forward and backward (`both`) | The observed value equals an expected value, in every cycle or whenever a stated condition holds. |
| `legal`                       | A value stays inside its permitted set. |
| `stable`                      | A value holds over a stated period or until a specified event. |
| `structure`                   | The elaborated design has the required connections and none that are forbidden. |

## Testbench architecture

The formal top `pinmux_fpv_top` instantiates `pinmux_part_primary` and `pinmux_part_secondary` with the Earl Grey pinmux configuration.
It connects their `p2s` and `s2p` interfaces as the Earl Grey top does and uses the same pad configuration in both partitions.
The checker `pinmux_fpv_env` binds to `pinmux_fpv_top`.
The TL-UL and CSR checkers observe the primary partition.
The environment will use the [dvsim][] entry `pinmux_env_fpv`.

### Feature checkers

| Checker              | What the checker verifies |
| -------------------- | ------------------------- |
| Input selection      | Each peripheral input against its `MIO_PERIPH_INSEL` or [reset selection][r-input-selection], with the masking of a JTAG pad while a TAP is enabled and the fixed DIO inputs. |
| Pad output           | The output data, output enable and [attributes][r-pad-attributes] of each pad, from its `MIO_OUTSEL`, reset and restricted [output selections][r-output-selection], the TAP override, [sleep retention][r-sleep-retention] and the fixed DIO routes. |
| Locks, bus and alert | A valid write leaves a locked pad attribute unchanged, and the CSR checker expects the write to receive no error. For a [failed request][r-bus-terms], the checker expects a fatal alert even without a completed handshake and an error response if the handshake completes. |
| Wakeup               | The request of each enabled detector for its [cause bit][r-wakeup-detectors] on its programmed edge or timed condition, the priority of a software clear on the same `clk_aon_i` edge, and `pin_wkup_req_o` as the OR of the [cause bits][r-the-wakeup-request]. For a pad outside the top configuration’s wakeup list, the checker expects 0 at the detector input. |

### TL-UL ABVIP

The TL-UL ABVIP builds on the existing OpenTitan [TL-UL protocol checker][tlul-checker], `tlul_assert`, and checks each response against the TL-UL device protocol.
A shared bus monitor matches each accepted request to its response for the other checkers.
The bus and alert checker derives expected integrity codes from `tlul_pkg`.
Separate FPV testbenches cover the SECDED modules used by the register interface.

### CSR checker

The CSR checker builds on the CSR assertions that `reggen` generates for FPV (`pinmux_csr_assert_fpv`), which cover reads and writes of registers that hardware does not write.
For the [`register_block` testpoint](../../data/pinmux_env_fpv_testplan.hjson#register_block), it checks [reset values][r-register-fields] and [reads and writes][r-register-fields] of fields that hardware can update.
It checks each field's update priority when software and hardware write on the same edge, including fields where a software clear wins.
It also covers [`ALERT_TEST`][r-bus-terms], [`REGWEN` locks][r-register-locks] and [error responses][r-error-conditions].

### Reset structure checks

These checks inspect the elaborated RTL during proof setup.
A missing flop is reported as an error, and a forbidden connection stops the setup.
With hardware debug enabled, a non-debug-module (NDM) reset asserts `rst_ni` and `rst_aon_ni` but not `rst_sys_ni`, and the JTAG and DFT strap state must survive it.

| State      | Flops                                                                                                                                                                                                                       | Reset rule |
| ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- |
| Registers  | The reggen fields and the pad attribute registers of the [primary clock domain][r-clock-and-reset-domains].                                                                                                                 | Each flop resets on `rst_ni` through wires or buffers only ([REQ_REG_01d][r-register-fields]). |

## Assumptions and proof limits

### Clocks

Both partitions use `clk_i`, and the primary also uses `clk_aon_i`.
The proofs keep both partitions powered and run both clocks continuously at a 5:1 ratio of `clk_i` to `clk_aon_i`.
At this ratio, a configuration or threshold write and a later enable write can reach their [AON copies][r-wakeup-terms] on the same `clk_aon_i` edge.
The [write-ordering check][r-the-aon-copies] covers this case.

### Checker timing

Some checks apply only after a synchronizer or start-up delay:

| Check                          | Applies only after |
| ------------------------------ | ------------------ |
| Wakeup detection               | Four synchronized samples have filled the history of the filter after `rst_aon_ni` is released. |

The TAP selection row names only `lc_dft_en_i`, because the RISC-V TAP selection uses the latched debug enable, not the live `lc_hw_debug_en_i`.

### Environment assumptions

**TL-UL host.**
The host keeps at most one request outstanding per source ID, as `tlul_assert` requires.
The proof also requires the host to hold `a_valid` and the request fields until acceptance.
The host may send instruction fetches or malformed requests with valid integrity codes during the [error condition][r-error-conditions] checks.
The [failed request][r-bus-terms] checks also allow incorrect integrity codes.

**Alert handler.**
The proof assumes that the handler drives complementary pairs in the [four-phase handshake][alert-handshake-local].
The model allows up to eight `clk_i` cycles for a reply at each phase where the sender waits.
It sends the next ping at least four `clk_i` cycles after the previous ping response completes, based on the [ping timer][alert-ping-timer-local].

**Power manager.**
The power manager drives `sleep_en_i` [synchronously][darjeeling-config] to `clk_i`, and the model pulses `strap_en_i` for one `clk_i` cycle after each full reset, never after an [NDM reset][pinmux].

**Detector programming.**
The detection checks assume that `MODE` and `CNT_TH` stay fixed while the detector remains enabled in the AON domain.

[assumptions]: #environment-assumptions
[r-fatal-alert]: requirements.md#fatal-alert
[r-input-selection]: requirements.md#input-selection
[r-output-selection]: requirements.md#output-selection
[r-pad-attributes]: requirements.md#pad-attributes
[r-sleep-retention]: requirements.md#sleep-retention
[r-register-block-and-bus]: requirements.md#register-block-and-bus
[r-register-locks]: requirements.md#register-locks
[r-wakeup-detectors]: requirements.md#wakeup-detectors
[r-security]: requirements.md#security-countermeasures
[sec-cm-testplan]: ../../data/pinmux_sec_cm_testplan.hjson
[sleep]: ../theory_of_operation.md#retention-and-wakeup-features
[alert-reset-local]: ../../../alert_handler/doc/theory_of_operation.md#employed-solution
[r-bus-terms]: requirements.md#terms-used-in-the-register-block-and-bus-requirements
[r-the-wakeup-request]: requirements.md#the-wakeup-request
[tlul-checker]: ../../../../../ip/tlul/doc/TlulProtocolChecker.md
[r-register-fields]: requirements.md#register-fields
[r-error-conditions]: requirements.md#error-conditions
[r-clock-and-reset-domains]: requirements.md#clock-and-reset-domains
[r-wakeup-terms]: requirements.md#terms-used-in-the-wakeup-requirements
[r-the-aon-copies]: requirements.md#the-aon-copies
[alert-handshake-local]: ../../../alert_handler/doc/theory_of_operation.md#differential-alert-signaling
[alert-ping-timer-local]: ../../../alert_handler/doc/theory_of_operation.md#lfsr-timer
[darjeeling-config]: ../../../../data/top_darjeeling.hjson

[pinmux]: ../theory_of_operation.md
[register-description]: ../../data/pinmux.hjson
[dvsim]: https://github.com/lowRISC/dvsim
