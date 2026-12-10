# Pinmux FPV plan

This plan scopes block-level formal property verification (FPV) of the complete [pinmux][], including its register banks.
The [requirements](requirements.md) state the expected behavior, and the [testplan](../../data/pinmux_env_fpv_testplan.hjson) lists the checks for each requirement.

${"##"} Verification boundary

% if topname == "earlgrey":
Earl Grey places the primary partition in the always-on (AON) power domain and the secondary partition in the Main power domain.
% endif
The primary contains the single TL-UL interface, registers, sleep retention and wakeup logic.
% if topname == "earlgrey":
The secondary has its own routing muxes and sends the boundary scan bypass signals to the primary.
The primary applies the bypass after sleep retention and JTAG.

![Pinmux interfaces and block-level FPV boundary](pinmux_fpv_system.svg)
% endif

The checks verify behavior at the Pinmux top-level interfaces with input stimulus constrained by the [environment assumptions][assumptions].

| Interface                       | Environment                                                                                             | Pinmux behavior checked |
| ------------------------------- | ------------------------------------------------------------------------------------------------------- | ----------------------- |
| Peripherals                     | Output data and output enables are unconstrained.                                                       | Each peripheral input receives its selected multiplexed I/O (MIO) source or its fixed dedicated I/O (DIO) connection. |
| Pad ring                        | Each pad input changes independently.                                                                   | Output data, output enable and attributes of each pad. |
| TL-UL host                      | The [host assumptions][assumptions] apply, and request fields may be malformed.                         | The response to each request, including error responses for malformed requests. |
| Alert handler                   | The [handshake assumptions][assumptions] apply.                                                         | Fatal alert signaling and the [ping response][r-fatal-alert]. |
% if topname == "earlgrey":
| Power manager                   | The [power manager assumptions][assumptions] apply.                                                     | Pad and USB wakeup requests. |
| Life cycle controller           | Controls take any 4-bit value, and the strap override is unconstrained.                                 | JTAG to the life cycle test access port (TAP), when selected and when isolated. |
| `rv_dm`                         | The debug module returns any TAP response.                                                              | The RISC-V TAP request and the [latched debug enable][r-latched-debug-enable]. |
| DFT and analog sensor top (AST) | Scan mode and the DFT TAP hold input are unconstrained.                                                 | The DFT TAP request and the sampled DFT straps. |
| RRAM macro                      | The macro returns any TAP response.                                                                     | The RRAM TAP request when access is enabled, and the values driven during isolation. |
| usbdev and the USB PHY          | USB inputs are unconstrained except for the [pull-up enables][assumptions].                             | USB wakeup module connections and the response to USB wake events. |
% endif
% if topname == "darjeeling":
| Power manager                   | The [power manager assumptions][assumptions] apply.                                                     | Pad wakeup requests. |
% endif
% if topname == "englishbreakfast":
| Power manager                   | The [power manager assumptions][assumptions] apply.                                                     | Pad and USB wakeup requests. |
| Life cycle controller           | Controls take any 4-bit value, and the strap override is unconstrained.                                 | JTAG to the life cycle test access port (TAP), when selected and when isolated. |
| `rv_dm`                         | The debug module returns any TAP response.                                                              | The RISC-V TAP request and the [latched debug enable][r-latched-debug-enable]. |
| DFT and analog sensor top (AST) | Scan mode and the DFT TAP hold input are unconstrained.                                                 | The DFT TAP request and the sampled DFT straps. |
| usbdev and the USB PHY          | USB inputs are unconstrained except for the [pull-up enables][assumptions].                             | USB wakeup module connections and the response to USB wake events. |
% endif
| Clock and reset managers        | The [always-on clock](#clocks) runs at one fifth of `clk_i`, and each reset is applied once at startup. | Asynchronous behavior at clock-domain crossings. |

${"##"} Verification scope

${"##"}# Features in scope

| Feature requirements                                                 | Testpoints |
| -------------------------------------------------------------------- | ---------- |
% if topname == "earlgrey":
| [Input selection][r-input-selection]                                 | [`input_select`](../../data/pinmux_env_fpv_testplan.hjson#input_select), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state), [`input_pad_restriction`](../../data/pinmux_env_fpv_testplan.hjson#input_pad_restriction) |
| [Output selection][r-output-selection]                               | [`output_select`](../../data/pinmux_env_fpv_testplan.hjson#output_select), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state), [`output_pad_restriction`](../../data/pinmux_env_fpv_testplan.hjson#output_pad_restriction) |
% endif
% if topname != "earlgrey":
| [Input selection][r-input-selection]                                 | [`input_select`](../../data/pinmux_env_fpv_testplan.hjson#input_select), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Output selection][r-output-selection]                               | [`output_select`](../../data/pinmux_env_fpv_testplan.hjson#output_select), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
% endif
| [Pad attributes][r-pad-attributes]                                   | [`pad_attr`](../../data/pinmux_env_fpv_testplan.hjson#pad_attr), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Sleep retention][r-sleep-retention]                                 | [`sleep_retention`](../../data/pinmux_env_fpv_testplan.hjson#sleep_retention), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Register banks and bus][r-register-block-and-bus]                   | [`register_block`](../../data/pinmux_env_fpv_testplan.hjson#register_block), [`tlul_bus`](../../data/pinmux_env_fpv_testplan.hjson#tlul_bus), [`alert`](../../data/pinmux_env_fpv_testplan.hjson#alert), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Register locks][r-register-locks]                                   | [`register_block`](../../data/pinmux_env_fpv_testplan.hjson#register_block), [`regwen`](../../data/pinmux_env_fpv_testplan.hjson#regwen), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [Wakeup detectors][r-wakeup-detectors]                               | [`wakeup_detect`](../../data/pinmux_env_fpv_testplan.hjson#wakeup_detect), [`wakeup_cause`](../../data/pinmux_env_fpv_testplan.hjson#wakeup_cause), [`wakeup_sync`](../../data/pinmux_env_fpv_testplan.hjson#wakeup_sync) |
% if topname == "earlgrey":
| [USB wakeup][r-usb-wakeup]                                           | [`usb_wakeup_ports`](../../data/pinmux_env_fpv_testplan.hjson#usb_wakeup_ports), [`usb_wakeup`](../../data/pinmux_env_fpv_testplan.hjson#usb_wakeup) |
| [Strap sampling][r-strap-sampling]                                   | [`tap_strap_sampling`](../../data/pinmux_env_fpv_testplan.hjson#tap_strap_sampling) |
| [Latched debug enable][r-latched-debug-enable]                       | [`debug_enable`](../../data/pinmux_env_fpv_testplan.hjson#debug_enable) |
| [TAP selection and the JTAG pads][r-tap-selection-and-the-jtag-pads] | [`tap_select`](../../data/pinmux_env_fpv_testplan.hjson#tap_select), [`jtag_pad`](../../data/pinmux_env_fpv_testplan.hjson#jtag_pad), [`tap_strap_sampling`](../../data/pinmux_env_fpv_testplan.hjson#tap_strap_sampling), [`debug_enable`](../../data/pinmux_env_fpv_testplan.hjson#debug_enable), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [RRAM TAP][r-rram-tap]                                               | [`rram_tap_select`](../../data/pinmux_env_fpv_testplan.hjson#rram_tap_select), [`tap_select`](../../data/pinmux_env_fpv_testplan.hjson#tap_select) |
| [DFT straps][r-dft-straps]                                           | [`dft_strap_sampling`](../../data/pinmux_env_fpv_testplan.hjson#dft_strap_sampling) |
| [Boundary scan bypass][r-boundary-scan-bypass]                       | [`boundary_scan_bypass`](../../data/pinmux_env_fpv_testplan.hjson#boundary_scan_bypass) |
% endif
% if topname == "englishbreakfast":
| [USB wakeup][r-usb-wakeup]                                           | [`usb_wakeup_ports`](../../data/pinmux_env_fpv_testplan.hjson#usb_wakeup_ports), [`usb_wakeup`](../../data/pinmux_env_fpv_testplan.hjson#usb_wakeup) |
| [Strap sampling][r-strap-sampling]                                   | [`tap_strap_sampling`](../../data/pinmux_env_fpv_testplan.hjson#tap_strap_sampling) |
| [Latched debug enable][r-latched-debug-enable]                       | [`debug_enable`](../../data/pinmux_env_fpv_testplan.hjson#debug_enable) |
| [TAP selection and the JTAG pads][r-tap-selection-and-the-jtag-pads] | [`tap_select`](../../data/pinmux_env_fpv_testplan.hjson#tap_select), [`jtag_pad`](../../data/pinmux_env_fpv_testplan.hjson#jtag_pad), [`tap_strap_sampling`](../../data/pinmux_env_fpv_testplan.hjson#tap_strap_sampling), [`debug_enable`](../../data/pinmux_env_fpv_testplan.hjson#debug_enable), [`reset_state`](../../data/pinmux_env_fpv_testplan.hjson#reset_state) |
| [DFT straps][r-dft-straps]                                           | [`dft_strap_sampling`](../../data/pinmux_env_fpv_testplan.hjson#dft_strap_sampling) |
% endif

${"##"}# Security countermeasures

The [register description][register-description] declares the security countermeasures, and the [requirements page][r-security] maps each one to its requirements.
% if topname == "earlgrey":
The [security countermeasure testplan][sec-cm-testplan] lists a standard testpoint for each countermeasure except `LC_HW_DEBUG_CLR.INTERSIG.MUBI`, which the FPV testpoint [`debug_enable`](../../data/pinmux_env_fpv_testplan.hjson#debug_enable) checks.
The [boundary scan testpoint](../../data/pinmux_env_fpv_testplan.hjson#boundary_scan_bypass) checks the life cycle qualifier for `LC_BOUNDARY_SCAN_EN.INTERSIG.MUBI`.
% endif
% if topname == "darjeeling":
The [security countermeasure testplan][sec-cm-testplan] lists a standard testpoint for each countermeasure except `LC_HW_DEBUG_CLR.INTERSIG.MUBI`, which the FPV testpoint `debug_enable` checks.
% endif
% if topname == "englishbreakfast":
The [security countermeasure testplan][sec-cm-testplan] lists a standard testpoint for each countermeasure except `LC_HW_DEBUG_CLR.INTERSIG.MUBI`, which the FPV testpoint [`debug_enable`](../../data/pinmux_env_fpv_testplan.hjson#debug_enable) checks.
% endif

${"##"}# Out of scope

* **Wakeup with `clk_i` stopped.**
% if topname != "darjeeling":
  The proofs keep `clk_i` running for pad and USB wakeup.
% endif
% if topname == "darjeeling":
  The proofs keep `clk_i` running for pad wakeup.
% endif
  This clock can stop during [sleep][].
* **Reset during operation.**
  The proofs apply reset only at startup.
% if topname != "darjeeling":
  The [reset structure checks](#reset-structure-checks) cover part of that gap by tracing which resets reach the JTAG, DFT strap, USB wakeup and register state.
% endif
% if topname == "darjeeling":
  The [reset structure checks](#reset-structure-checks) cover part of that gap by tracing which resets reach the register state.
% endif
* **Alert signaling faults.**
% if topname != "darjeeling":
  The proofs never corrupt the alert ping and acknowledge pairs, so they do not check these faults or the [in-band reset][alert-reset].
% endif
% if topname == "darjeeling":
  The proofs never corrupt the alert ping and acknowledge pairs, so they do not check these faults or the [in-band reset][alert-reset-local].
% endif
  The FPV testbenches of the alert primitives check them on `prim_alert_sender`, which the pinmux instantiates.

${"##"} Types of FPV checks

In testplan tables with a Kind column, each check has one or two of these types.

| Check type                    | What the check establishes |
| ----------------------------- | -------------------------- |
| `forward`                     | A trigger or a condition produces the required response. |
| `backward`                    | A response occurs only after or together with its trigger or condition. |
| Forward and backward (`both`) | The observed value equals an expected value, in every cycle or whenever a stated condition holds. |
| `legal`                       | A value stays inside its permitted set. |
| `stable`                      | A value holds over a stated period or until a specified event. |
| `structure`                   | The elaborated design has the required connections and none that are forbidden. |

${"##"} Testbench architecture

The formal top `pinmux_fpv_top` instantiates `pinmux_part_primary` and `pinmux_part_secondary` with the Earl Grey pinmux configuration.
It connects their `p2s` and `s2p` interfaces as the Earl Grey top does and uses the same pad configuration in both partitions.
The checker `pinmux_fpv_env` binds to `pinmux_fpv_top`.
The TL-UL and CSR checkers observe the primary partition.
The environment will use the [dvsim][] entry `pinmux_env_fpv`.

% if topname == "earlgrey":
![Pinmux FPV testbench and its checkers](pinmux_fpv_tb.svg)

% endif
${"##"}# Feature checkers

| Checker              | What the checker verifies |
| -------------------- | ------------------------- |
% if topname == "earlgrey":
| Input selection      | Each peripheral input against its `MIO_PERIPH_INSEL` or [reset selection][r-input-selection], with the masking of a JTAG pad while a TAP is enabled and the fixed DIO inputs. It checks both partition outputs against the shared input selection for I3C0 SCL and SDA. |
% endif
% if topname != "earlgrey":
| Input selection      | Each peripheral input against its `MIO_PERIPH_INSEL` or [reset selection][r-input-selection], with the masking of a JTAG pad while a TAP is enabled and the fixed DIO inputs. |
% endif
| Pad output           | The output data, output enable and [attributes][r-pad-attributes] of each pad, from its `MIO_OUTSEL`, reset and restricted [output selections][r-output-selection], the TAP override, [sleep retention][r-sleep-retention] and the fixed DIO routes. |
% if topname == "earlgrey":
| Boundary scan bypass | The final selection for each pad, the secondary's per-pad enable and supported attribute bits, and the tie-offs and connections in the complete wrapper. |
% endif
| Locks, bus and alert | A valid write leaves a locked pad attribute unchanged, and the CSR checker expects the write to receive no error. For a [failed request][r-bus-terms], the checker expects a fatal alert even without a completed handshake and an error response if the handshake completes. |
| Wakeup               | The request of each enabled detector for its [cause bit][r-wakeup-detectors] on its programmed edge or timed condition, the priority of a software clear on the same `clk_aon_i` edge, and `pin_wkup_req_o` as the OR of the [cause bits][r-the-wakeup-request]. For a pad outside the top configuration${chr(0x2019)}s wakeup list, the checker expects 0 at the detector input. |
% if topname == "earlgrey":
| USB wakeup           | The [module connections][r-connections], including its clock `clk_aon_i` and reset `rst_aon_ni`, the [USB wakeup request][r-the-wake-events], and the [pull-up enables][r-the-pull-ups] at the pads from usbdev or from the active module. It checks that usbdev and the wakeup module receive USB sense from the same input selection. |
| Straps and TAPs      | The sampling of the [TAP straps][r-strap-sampling] and [DFT straps][r-dft-straps], the setting and clearing of the [latched debug enable][r-latched-debug-enable], and JTAG routing and isolation under the [TAP enable conditions][r-tap-terms]. The checker gives the expected TAP selection to the pad output and input selection checkers. |
% endif
% if topname == "englishbreakfast":
| USB wakeup           | The [module connections][r-connections], including its clock `clk_aon_i` and reset `rst_aon_ni`, the [USB wakeup request][r-the-wake-events], and the [pull-up enables][r-the-pull-ups] at the pads from usbdev or from the active module. It checks that usbdev and the wakeup module receive USB sense from the primary mux. |
| Straps and TAPs      | The sampling of the [TAP straps][r-strap-sampling] and [DFT straps][r-dft-straps], the setting and clearing of the [latched debug enable][r-latched-debug-enable], and JTAG routing and isolation under the [TAP enable conditions][r-tap-terms]. The checker gives the expected TAP selection to the pad output and input selection checkers. |
% endif

${"##"}# TL-UL ABVIP

The TL-UL ABVIP builds on the existing OpenTitan [TL-UL protocol checker][tlul-checker], `tlul_assert`, and checks each response against the TL-UL device protocol.
A shared bus monitor matches each accepted request to its response for the other checkers.
The bus and alert checker derives expected integrity codes from `tlul_pkg`.
Separate FPV testbenches cover the SECDED modules used by the register interface.

${"##"}# CSR checker

The CSR checker builds on the CSR assertions that `reggen` generates for FPV (`pinmux_csr_assert_fpv`), which cover reads and writes of registers that hardware does not write.
For the [`register_block` testpoint](../../data/pinmux_env_fpv_testplan.hjson#register_block), it checks [reset values][r-register-fields] and [reads and writes][r-register-fields] of fields that hardware can update.
It checks each field's update priority when software and hardware write on the same edge, including fields where a software clear wins.
It also covers [`ALERT_TEST`][r-bus-terms], [`REGWEN` locks][r-register-locks] and [error responses][r-error-conditions].

${"##"}# Reset structure checks

These checks inspect the elaborated RTL during proof setup.
A missing flop is reported as an error, and a forbidden connection stops the setup.
With hardware debug enabled, a non-debug-module (NDM) reset asserts `rst_ni` and `rst_aon_ni` but not `rst_sys_ni`, and the JTAG and DFT strap state must survive it.

| State      | Flops                                                                                                                                                                                                                       | Reset rule |
| ---------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------- |
% if topname != "darjeeling":
| JTAG       | The [sampled TAP straps][r-between-samples-and-after-reset], the [latched debug enable][r-setting-and-holding] and the [registered enables][r-life-cycle-enables-and-the-ndm-reset] of the life cycle, RISC-V and DFT TAPs. | Neither `rst_ni` nor `rst_aon_ni` reaches the reset pin or the data logic. |
| DFT straps | The [sampled DFT straps][r-between-samples] `dft_strap_q` and their [valid bit][r-between-samples] `dft_strap_valid_q`.                                                                                                     | The same as for the JTAG state. |
| USB wakeup | Every flop of the USB wakeup module.                                                                                                                                                                                        | Each flop resets on the [always-on reset][r-connections] `rst_aon_ni`. Data inputs are not checked, because they can come from flops on `rst_ni`. |
% endif
| Registers  | The reggen fields and the pad attribute registers of the [primary clock domain][r-clock-and-reset-domains].                                                                                                                 | Each flop resets on `rst_ni` through wires or buffers only ([REQ_REG_01d][r-register-fields]). |

${"##"} Assumptions and proof limits

${"##"}# Clocks

Both partitions use `clk_i`, and the primary also uses `clk_aon_i`.
The proofs keep both partitions powered and run both clocks continuously at a 5:1 ratio of `clk_i` to `clk_aon_i`.
At this ratio, a configuration or threshold write and a later enable write can reach their [AON copies][r-wakeup-terms] on the same `clk_aon_i` edge.
The [write-ordering check][r-the-aon-copies] covers this case.

${"##"}# Checker timing

Some checks apply only after a synchronizer or start-up delay:

| Check                          | Applies only after |
| ------------------------------ | ------------------ |
% if topname != "darjeeling":
| TAP selection                  | Each change of `lc_dft_en_i` (the DFT TAP enable) has passed its two-flop synchronizer. |
| JTAG pad output and attributes | Each change of `lc_dft_en_i` or `lc_nvm_debug_en_i` has passed its synchronizer. |
% endif
| Wakeup detection               | Four synchronized samples have filled the history of the filter after `rst_aon_ni` is released. |

% if topname != "darjeeling":
The TAP selection row names only `lc_dft_en_i`, because the RISC-V TAP selection uses the [latched debug enable][r-latched-debug-enable], not the live `lc_hw_debug_en_i`.
% endif
% if topname == "darjeeling":
The TAP selection row names only `lc_dft_en_i`, because the RISC-V TAP selection uses the latched debug enable, not the live `lc_hw_debug_en_i`.
% endif

${"##"}# Environment assumptions

**TL-UL host.**
The host keeps at most one request outstanding per source ID, as `tlul_assert` requires.
The proof also requires the host to hold `a_valid` and the request fields until acceptance.
The host may send instruction fetches or malformed requests with valid integrity codes during the [error condition][r-error-conditions] checks.
The [failed request][r-bus-terms] checks also allow incorrect integrity codes.

**Alert handler.**
% if topname != "darjeeling":
The proof assumes that the handler drives complementary pairs in the [four-phase handshake][alert-handshake].
% endif
% if topname == "darjeeling":
The proof assumes that the handler drives complementary pairs in the [four-phase handshake][alert-handshake-local].
% endif
The model allows up to eight `clk_i` cycles for a reply at each phase where the sender waits.
% if topname != "darjeeling":
It sends the next ping at least four `clk_i` cycles after the previous ping response completes, based on the [ping timer][alert-ping-timer].
% endif
% if topname == "darjeeling":
It sends the next ping at least four `clk_i` cycles after the previous ping response completes, based on the [ping timer][alert-ping-timer-local].
% endif

**Power manager.**
% if topname == "earlgrey":
The power manager drives `sleep_en_i` [synchronously][top-config] to `clk_i`, and the model pulses `strap_en_i` for one `clk_i` cycle after each full reset, never after an [NDM reset][ndm-reset].

**Boundary scan.**
The [boundary scan testpoint](../../data/pinmux_env_fpv_testplan.hjson#boundary_scan_bypass) models the signals from DFT and isolation.
While Main is isolated, the primary sees a bypass enable of 0 for every pad.
During Main reset, the DFT model keeps all bypass requests at 0.
The model also leaves bypass disabled on the JTAG pads used by the TAP that controls boundary scan.
% endif
% if topname == "darjeeling":
The power manager drives `sleep_en_i` [synchronously][darjeeling-config] to `clk_i`, and the model pulses `strap_en_i` for one `clk_i` cycle after each full reset, never after an [NDM reset][pinmux].
% endif
% if topname == "englishbreakfast":
The power manager drives `sleep_en_i` [synchronously][english-breakfast-config] to `clk_i`, and the model pulses `strap_en_i` for one `clk_i` cycle after each full reset, never after an [NDM reset][ndm-reset-2].
% endif

**Detector programming.**
The detection checks assume that `MODE` and `CNT_TH` stay fixed while the detector remains enabled in the AON domain.
% if topname != "darjeeling":

**USB suspend.**
The proof holds both pull-up enables stable for four `clk_aon_i` cycles before a [suspend request][usb-aon-wake], so the wakeup module captures their synchronized values.
Exactly one enable is asserted in each cycle from the start of that window through the request, as on a connected [Suspended link][usb-link-state].
After the request, the enables are unconstrained on purpose because usbdev may lose power [during deep sleep][usb-suspend].
% endif

[assumptions]: #environment-assumptions
[r-fatal-alert]: requirements.md#fatal-alert
% if topname != "darjeeling":
[r-latched-debug-enable]: requirements.md#latched-debug-enable
% endif
[r-input-selection]: requirements.md#input-selection
[r-output-selection]: requirements.md#output-selection
[r-pad-attributes]: requirements.md#pad-attributes
[r-sleep-retention]: requirements.md#sleep-retention
[r-register-block-and-bus]: requirements.md#register-block-and-bus
[r-register-locks]: requirements.md#register-locks
[r-wakeup-detectors]: requirements.md#wakeup-detectors
% if topname != "darjeeling":
[r-usb-wakeup]: requirements.md#usb-wakeup
% endif
% if topname != "darjeeling":
[r-strap-sampling]: requirements.md#strap-sampling
% endif
% if topname != "darjeeling":
[r-tap-selection-and-the-jtag-pads]: requirements.md#tap-selection-and-the-jtag-pads
% endif
% if topname == "earlgrey":
[r-rram-tap]: requirements.md#rram-tap
% endif
% if topname != "darjeeling":
[r-dft-straps]: requirements.md#dft-straps
% endif
% if topname == "earlgrey":
[r-boundary-scan-bypass]: requirements.md#boundary-scan-bypass
% endif
[r-security]: requirements.md#security-countermeasures
[sec-cm-testplan]: ../../data/pinmux_sec_cm_testplan.hjson
[sleep]: ../theory_of_operation.md#retention-and-wakeup-features
% if topname != "darjeeling":
[alert-reset]: ../../../../../top_earlgrey/ip_autogen/alert_handler/doc/theory_of_operation.md#employed-solution
% endif
% if topname == "darjeeling":
[alert-reset-local]: ../../../alert_handler/doc/theory_of_operation.md#employed-solution
% endif
[r-bus-terms]: requirements.md#terms-used-in-the-register-block-and-bus-requirements
[r-the-wakeup-request]: requirements.md#the-wakeup-request
% if topname != "darjeeling":
[r-connections]: requirements.md#connections
% endif
% if topname != "darjeeling":
[r-the-wake-events]: requirements.md#the-wake-events
% endif
% if topname != "darjeeling":
[r-the-pull-ups]: requirements.md#the-pull-ups
% endif
% if topname != "darjeeling":
[r-tap-terms]: requirements.md#terms-used-in-the-tap-selection-requirements
% endif
[tlul-checker]: ../../../../../ip/tlul/doc/TlulProtocolChecker.md
[r-register-fields]: requirements.md#register-fields
[r-error-conditions]: requirements.md#error-conditions
% if topname != "darjeeling":
[r-between-samples-and-after-reset]: requirements.md#between-samples-and-after-reset
% endif
% if topname != "darjeeling":
[r-setting-and-holding]: requirements.md#setting-and-holding
% endif
% if topname != "darjeeling":
[r-life-cycle-enables-and-the-ndm-reset]: requirements.md#life-cycle-enables-and-the-ndm-reset
% endif
% if topname != "darjeeling":
[r-between-samples]: requirements.md#between-samples
% endif
[r-clock-and-reset-domains]: requirements.md#clock-and-reset-domains
[r-wakeup-terms]: requirements.md#terms-used-in-the-wakeup-requirements
[r-the-aon-copies]: requirements.md#the-aon-copies
% if topname != "darjeeling":
[alert-handshake]: ../../../../../top_earlgrey/ip_autogen/alert_handler/doc/theory_of_operation.md#differential-alert-signaling
% endif
% if topname == "darjeeling":
[alert-handshake-local]: ../../../alert_handler/doc/theory_of_operation.md#differential-alert-signaling
% endif
% if topname != "darjeeling":
[alert-ping-timer]: ../../../../../top_earlgrey/ip_autogen/alert_handler/doc/theory_of_operation.md#lfsr-timer
% endif
% if topname == "darjeeling":
[alert-ping-timer-local]: ../../../alert_handler/doc/theory_of_operation.md#lfsr-timer
% endif
% if topname == "earlgrey":
[top-config]: ../../../../data/top_earlgrey.hjson
% endif
% if topname == "earlgrey":
[ndm-reset]: ../../../../../top_earlgrey/ip_autogen/pinmux/doc/theory_of_operation.md#non-debug-module-reset
% endif
% if topname == "darjeeling":
[darjeeling-config]: ../../../../data/top_darjeeling.hjson
% endif
% if topname == "englishbreakfast":
[english-breakfast-config]: ../../../../data/top_englishbreakfast.hjson
% endif
% if topname != "darjeeling":
[usb-aon-wake]: ../../../../../ip/usbdev/doc/theory_of_operation.md#optional-external-aonwake-functionality
% endif
% if topname != "darjeeling":
[usb-link-state]: ../../../../../ip/usbdev/doc/theory_of_operation.md#usb-link-state
% endif
% if topname != "darjeeling":
[usb-suspend]: ../../../../../ip/usbdev/doc/wake_resume.md#suspending
% endif

[pinmux]: ../theory_of_operation.md
[register-description]: ../../data/pinmux.hjson
[dvsim]: https://github.com/lowRISC/dvsim
% if topname == "englishbreakfast":
[ndm-reset-2]: ../theory_of_operation.md#non-debug-module-reset
% endif
