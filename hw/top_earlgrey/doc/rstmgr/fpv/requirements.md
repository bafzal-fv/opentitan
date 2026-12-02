# Reset Manager FPV requirements

These requirements establish the expected behavior of the Earl Grey reset manager for formal verification.
They describe how power-on, power manager and software requests control the reset trees and their leaves, together with shadow resets, consistency checks, reset indications, fatal alerts and scan mode.
Each requirement states one testable behavior and identifies the checks planned to verify it.

The [Reset Manager FPV plan](README.md#how-the-plan-fits-together) explains the verification approach.
Its testpoints group related requirements and define their checks.
The [`rstmgr_env_fpv_requirements.hjson`](../../../data/rstmgr_env_fpv_requirements.hjson) file contains the same requirements in HJSON format for tools to read.

An unmarked requirement has kind `spec`.
The *RTL* mark identifies a requirement that the specification does not state; its behavior follows the implementation or remains subject to an open specification question.
A partial mark, such as (*RTL*: the delay from the request to the assertion of the leaves), identifies only the unspecified detail.
The check descriptions state what can be verified and which questions remain unresolved.

Each group's Conditions state its scope and relevant countermeasures.
Outside the scan-mode group, the requirements apply while scan mode is off.
A delay counted in leaf clock edges assumes that clock runs.
When assertion or release has no specified cycle count, the check requires it once the necessary clocks have run long enough, without imposing a fixed latency.
Requirement identifiers remain stable; gaps or changes in their order have no behavioral meaning.

## Requirements by stage

| Stage | Requirements |
|---|---|
| V1 | 18 |
| V2 | 35 |
| V2S | 21 |

The stages and priorities schedule the verification work.
Each requirement is counted once, at the stage of its testpoint.
[Sign-off criteria per stage](README.md#sign-off-criteria-per-stage) gives the criteria that close a stage.
Within a stage, the priority 1 checks are scheduled first.

## Groups

| Group | Requirements | `spec` | `RTL` | Testpoints | Security-relevant |
|---|---|---|---|---|---|
| [Reset topology](#reset-topology) | 2 | 2 | 0 | `module_cascade` | no |
| [Leaf reset safeguards](#leaf-reset-safeguards) | 17 | 17 | 0 | `leaf_shadow`, `cnsty_fault`, `cnsty_no_false`, `error_alert`, `cnsty_fsm`, `rst_en` | yes |
| [Reset trees](#reset-trees) | 51 | 48 | 3 | `por_assert`, `por_release`, `por_main`, `root_assert`, `root_release`, `root_report`, `leaf_assert`, `leaf_release`, `power_domains`, `leaf_sw_rst`, `sw_rst_lock`, `sw_rst_ctrl`, `sw_rst_blocks`, `reset_requests` | yes |
| [Scan mode](#scan-mode) | 2 | 1 | 1 | `scan_mubi`, `scan_reset` | yes |
| [Registers and bus](#registers-and-bus) | 2 | 2 | 0 | `error_alert` | yes |
| **Total** | **74** | **70** | **4** | | |

A group is security-relevant when a security property of the chip depends on its requirements.

## Terms

| Term | Meaning |
|---|---|
| Leaf reset, leaf output | One output of `resets` ([Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals): "Leaf resets fed to the system.") for one leaf of the top's reset list in one of its power domains. The shadow leaves count as leaf resets. |
| Leaf clock | The clock that the reset list gives the leaf ([`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson)). A requirement that counts edges of a leaf clock after an event counts only the edges after that event; an edge at the same time as the event does not count. |
| POR root | The root of `rst_por_n` ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)), `por_aon` in the reset list ([`resets.nodes por_aon` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson)). Verification observes it at the AON bit of `por_aon` on `resets` ([`resets` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson): "the reset is output from rstmgr to top level struct"), the bit that [`module.pwrmgr.reset_connections` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson) give the power manager's `rst_slow_ni`. |
| Life cycle root, system root | The root of `rst_lc_n` or of `rst_sys_n` ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)) in one power domain; `lc_src` and `sys_src` in the reset list ([`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson)). |
| Root of a leaf | The root that the reset list names as the leaf's parent ([`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson)), in the leaf's power domain. |
| Power-on inputs | The two bits of `por_n` ([Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals): "There is one root reset signal for each core power domain."): the AON power-on input and the Main power-on input. Verification takes the AON bit to be the `aon_pok` of [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree). |
| Power-on reset of a domain | A reset of one power domain: it is asserted while the POR root is asserted. For the Main domain, it is also asserted while the Main power-on input is 0 ([Clocking and Reset](../../design/README.md#clocking-and-reset): "When one of these power-okay signals drop, the corresponding domain in `top_earlgrey` is reset."). Every root of the domain is asserted while it is asserted ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology): "when a particular reset asserts, all downstream resets also assert."). No specification says when the Main power-on input releases its domain. Verification observes it at the domain's bit of `por_aon` on `resets`; [`module.pwrmgr.reset_connections` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson) give the Main bit to the power manager's `rst_main_ni`. |
| POR leaf, life cycle leaf, system leaf | A leaf reset whose root in the leaf table is POR, life cycle or system, and that has no software bit. The shadow leaves are life cycle leaves. |
| Software leaf `i`, leaf under software control | The leaf reset that the leaf table gives software bit `i`, in its power domain. Its root is the life cycle root, but it is not a life cycle leaf. |
| Check timeout | The interval allowed between a leaf reset assertion and the corresponding root or software request assertion: "A timeout period corresponding to the maximum synchronization delay is used to cover both waits." ([Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)). No specification gives its value, unit or clock. |
| Assertion without cause | An assertion of a leaf reset after the leaf, its root and its software request have all stayed released for longer than the check timeout, when its root and its software request then stay released for longer than the check timeout |
| AON clock | `clk_aon_i` ([Hardware Interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md#hardware-interfaces)), the always-on clock of 200 kHz, key `clk_freqs.aon` of the reset manager configuration of the top |
| Life cycle request, system request | The power manager's request on `pwr` for the life cycle or system tree of one power domain ([Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals): "Power manager can request for specific domains of the lc/sys reset tree to assert.") |
| Software request of a leaf | Its bit of `SW_RST_CTRL_N` at 0 ([`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)) |
| Shadowed leaf | A leaf that the reset list marks `shadowed: true`: `lc` and `lc_io_div4` (key `shadowed` of the reset manager configuration of the top). Each has a shadow leaf in each of its power domains. |
| MuBi4True, MuBi4False | The values 6 and 9 of a 4-bit multibit boolean ([prim_mubi_pkg.sv](../../../../ip/prim/rtl/prim_mubi_pkg.sv)). They come from the shared primitive package that both ends of a port use; no specification gives them. |
| The reset manager's own reset | `rst_ni`, the life cycle io_div4 leaf of the AON domain ([`module.rstmgr.reset_connections` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson)) |
| Scan mode on | `scanmode_i` is MuBi4True |
| Scan select of a root | The select that chooses `scan_rst_ni` over a root after the scan mode decode; each root has one |
| Reset request | A life cycle request or a system request of the power manager on `pwr` |
| Software write | A write request on `tl` that is neither an illegal request nor a failed request, and whose `a_mask` sets every byte lane that its address and size make active. A write that a lock blocks is a software write. A requirement that names a software write makes no claim on other writes. |
| Alert event | One full handshake of an alert on its differential pair ([Differential Alert Signaling](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#differential-alert-signaling): "Alerts are encoded differentially and signaled using a full handshake"). A fatal alert repeats it until reset ([Alerts per Module](../../../../../doc/contributing/hw/comportability/README.md#alerts-per-module)). |
| Illegal request, failed request | Defined in the Conditions of the group Registers and bus |
| Leaf table | The Earl Grey leaf resets, with the root, clock, power domains and software control bit of each leaf. The table below defines the expected connections used by the checks. |
| `NumSwResets` | The number of leaf resets under software control, which are the leaf resets that the reset list marks `sw: true`. The value on Earl Grey is 10 ([`param_list` NumSwResets in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson)). |
| `PorStretchCount` | The count of the power-on stretcher: the number of consecutive cycles of the AON clock for which the AON power-on input must stay 1 before the POR root releases. The value is 32 ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree): "The count by default is 32."). |
| Filter stages | The stages of the filter that the AON power-on input passes through before the stretcher counts. The filter acts as a synchronizer, and its default is 3 stages ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree): "The filter acts as a synchronizer and is by default 3 stages."). The stretcher counts only while every stage is 1 ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)). |
| `SecMaxSyncDelay` | The maximum synchronization delay for the checks of a parent and a child reset, counted in rising edges of a leaf clock ([`param_list` SecMaxSyncDelay in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)). The value is 2 ([Hardware Interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md#hardware-interfaces)), and the top sets no other value. |
| `IndicationDelay` | The number of rising edges of the leaf clock within which a reset-active indication becomes MuBi4False after its leaf releases. No document gives a value ([Integration Considerations](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#integration-considerations): "the skew between reset / clock state changes and the indication signals is bounded."). |
| Hardware reset request | A reset request of the kind "HW reset Request" in the summary of reset requests, such as an `aon_timer` reset request or an `alert_handler` escalation request ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). |
| Directed software system reset request | A reset request of the kind "Directed SW system reset request" in the summary of reset requests, which the register `RESET_REQ` raises ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). |
| Non-debug-module reset request | A reset request of the kind "Ndm reset request" in the summary of reset requests, which `rv_dm` raises ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). The reset manager has no input from `rv_dm`: it sees the request only through the requests that the power manager raises on `pwr`. |
| Low power entry | A deep sleep entry of the kind "SW low power entry" in the summary of reset requests, which a wait-for-interrupt instruction starts ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). |

### Leaf resets of Earl Grey

The [top reset list](../../../data/top_earlgrey.hjson) defines the roots, clocks and software control.
The [reset manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson) defines power domains and shadowing.
Each requirement applies only to the power domains listed for its leaf.
Each shadowed leaf also has a separate shadow leaf in each listed domain.

| Leaf | Root | Leaf clock | Power domains | Software bit |
|---|---|---|---|---|
| `por` | POR | main | Aon | none |
| `por_io` | POR | io | Aon | none |
| `por_io_div4` | POR | io_div4 | Aon | none |
| `por_usb` | POR | usb | Aon | none |
| `lc`, shadowed | life cycle | main | Aon, Main | none |
| `lc_aon` | life cycle | aon | Aon, Main | none |
| `lc_io` | life cycle | io | Aon, Main | none |
| `lc_io_div4`, shadowed | life cycle | io_div4 | Aon, Main | none |
| `lc_usb` | life cycle | usb | Aon, Main | none |
| `sys` | system | main | Main | none |
| `sys_io_div4` | system | io_div4 | Aon | none |
| `spi_device` | life cycle | io_div4 | Main | 0 |
| `spi_host0` | life cycle | io | Main | 1 |
| `spi_host1` | life cycle | io | Main | 2 |
| `usb` | life cycle | usb | Main | 3 |
| `usb_aon` | life cycle | aon | Main | 4 |
| `i2c0` | life cycle | io_div4 | Main | 5 |
| `i2c1` | life cycle | io_div4 | Main | 6 |
| `i2c2` | life cycle | io_div4 | Main | 7 |
| `i3c0` | life cycle | io | Main | 8 |
| `i3c1` | life cycle | io | Main | 9 |

## Reset topology

*Conditions*

* The cascade of the trees ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)).
  The cascade from the POR tree is in the requirements of the POR reset tree.
* These requirements apply while scan mode is off.
  A reset is asserted when its value is 0.
* Two places of the specification disagree on the root of a software leaf.
  The cascade list ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)) gives a module reset two parents, the life cycle tree and the system tree.
  The description of the module reset ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)) and the reset list give a software leaf only the life cycle root.
* The requirement on the system root follows [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology), so its check waits on whether a software leaf follows the system root as well as the life cycle root.

Testpoints: [`module_cascade`](../../../data/rstmgr_env_fpv_testplan.hjson#module_cascade) (V2, priority 2).

<a id="req_top_01"></a>

**REQ_TOP_01**

Every leaf under software control shall be asserted while the life cycle root of its power domain is asserted.

Sources: [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)

Checked by: `module_cascade`: *software leaf follows life cycle root*.
The check compares each software leaf with the life cycle root of its domain at any time, and requires the leaf asserted while the root is asserted, whatever software writes.
A leaf that waits for an edge of its clock, or that software keeps released, fails.

<a id="req_top_02"></a>

**REQ_TOP_02**

Every leaf under software control shall be asserted while the system root of its power domain is asserted.

Sources: [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)

Checked by: `module_cascade`: *software leaf follows system root* (waits on a specification question).
With the system root asserted alone, this requirement asks the software leaves to assert, and [`REQ_LEAF_04`](#req_leaf_04) forbids it, since the leaf table builds every software leaf on the life cycle root.
This check waits until the specification settles whether a software leaf follows the system root, and the leaf part's _leaf parent equals leaf table root_ leaves a software leaf with the system root alone out until then.


## Leaf reset safeguards

This group is security-relevant ([Groups](#groups)).

*Conditions*

* The shadowed leaves listed in the leaf table; countermeasure `LEAF.RST.SHADOW` ([`countermeasures` LEAF.RST.SHADOW in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).
* These requirements apply while scan mode is off.
  A reset is asserted when its value is 0.
* The reset consistency requirements apply while `SecCheck` is 1.
  This condition does not apply to shadow resets or reset-active indications.
* Delays counted in leaf clock edges assume that clock runs.
  An assertion or release without a specified cycle count is required once the clocks it needs have run long enough.
* The consistency check of each leaf reset; countermeasure `LEAF.RST.BKGN_CHK` ([`countermeasures` LEAF.RST.BKGN_CHK in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).
* The state of each consistency check; countermeasure `LEAF.FSM.SPARSE` ([`countermeasures` LEAF.FSM.SPARSE in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).
* The reset-active indications for the alert handler.
* The specification says that every leaf reset has a consistency check ([Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)).
  The checks on the four leaf resets of `lc_io_div4` wait on whether a fault on one of them must raise the consistency error.

### Shadow resets

Testpoints: [`leaf_shadow`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_shadow) (V2S, priority 2).

<a id="req_shd_01"></a>

**REQ_SHD_01**

For every shadowed leaf, the reset manager shall drive a separate shadow leaf reset in each power domain of that leaf, with the same root and leaf clock as the leaf.

Sources: [Shadow Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#shadow-resets); [`countermeasures` LEAF.RST.SHADOW in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)

Checked by: `leaf_shadow`: *shadow leaf wired as shadowed leaf*, *shadow fault leaves shadowed leaf released*, *shadowed fault leaves shadow leaf released*.
The wiring check ties each of the four shadow leaves to the life cycle root of its domain, the clock of its shadowed leaf and its own bit of `resets`.
A shadow bit that copies the shadowed leaf's output passes it and fails _shadowed fault leaves shadow leaf released_.

<a id="req_shd_02a"></a>

**REQ_SHD_02a**

An assertion of a shadow leaf reset that its root did not cause shall not assert the leaf reset that it shadows.

Sources: [Shadow Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#shadow-resets); [`sec_cm_leaf_rst_shadow` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson)

Checked by: `leaf_shadow`: *shadow fault leaves shadowed leaf released*.
The proof frees the shadow leaf's output, so the leaf asserts while its root is released.
The check requires the shadowed leaf to assert only with its root, so a shadowed leaf that follows that output fails it.
A fault in logic that both leaves share is not covered: the fault location covered by the countermeasure remains an open question.

<a id="req_shd_02b"></a>

**REQ_SHD_02b**

An assertion of a shadowed leaf reset that its root did not cause shall not assert its shadow leaf reset.

Sources: [Shadow Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#shadow-resets)

Checked by: `leaf_shadow`: *shadowed fault leaves shadow leaf released*.
The proof frees the shadowed leaf's output, so the leaf asserts while its root is released.
The check requires the shadow leaf to assert only with its root, so a shadow leaf that follows that output fails it.
A fault in logic that both leaves share is not covered: the fault location covered by the countermeasure remains an open question.


### Reset consistency checks

Testpoints: [`cnsty_fault`](../../../data/rstmgr_env_fpv_testplan.hjson#cnsty_fault) (V2S, priority 1), [`cnsty_no_false`](../../../data/rstmgr_env_fpv_testplan.hjson#cnsty_no_false) (V2S, priority 1), [`error_alert`](../../../data/rstmgr_env_fpv_testplan.hjson#error_alert) (V2S, priority 2), [`cnsty_fsm`](../../../data/rstmgr_env_fpv_testplan.hjson#cnsty_fsm) (V2S, priority 2).

<a id="req_cns_01"></a>

**REQ_CNS_01**

When a leaf reset asserts without cause, as the Terms define it, the reset manager shall set `ERR_CODE.RESET_CONSISTENCY_ERR`.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks); [`ERR_CODE.RESET_CONSISTENCY_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code)

Checked by: `cnsty_fault`: *assertion without cause gives consistency error* (waits on a specification question), *consistency error sets consistency error bit*, *every leaf output has its check* (waits on a specification question), *life cycle div4 leaves checked* (waits on a specification question), *fault after software resets detected* (waits on a specification question).
_Consistency error sets consistency error bit_ requires the bit after an error. _Assertion without cause gives consistency error_, _every leaf output has its check_, _life cycle div4 leaves checked_ and _fault after software resets detected_ wait on the value of the check timeout. _Life cycle div4 leaves checked_ also waits on whether a fault on a life cycle io_div4 leaf must raise the consistency error, and _fault after software resets detected_ on whether a stored software request must stop counting as a cause.

<a id="req_cns_02"></a>

**REQ_CNS_02**

The reset manager shall not set `ERR_CODE.RESET_CONSISTENCY_ERR` while every leaf reset is asserted whenever its root is asserted, and every assertion of every leaf reset follows its root or its software request.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)

Checked by: `cnsty_no_false`: *no consistency error from held requests*, *no consistency error from free requests* (waits on a specification question), *no consistency error bit without error*, *no consistency error for following leaf*, *checks watch their own leaf's causes*, *software writes give no consistency error* (waits on a specification question), *no consistency error from long holds*.
Without a software bit, the per-leaf check forbids an error in any root cycle and the bit needs an error (Follows from).
With one, the result waits on how long software must hold a value of a software reset bit, and _no consistency error from long holds_ is weaker and closes nothing alone. whether software may raise a fatal alert after it has locked the alert test holds the free writes.

<a id="req_cns_03"></a>

**REQ_CNS_03**

While `ERR_CODE.RESET_CONSISTENCY_ERR` is 1, the reset manager shall send the fatal alert `fatal_cnsty_fault`.

Sources: [`alert_list` fatal_cnsty_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [`sec_cm_leaf_rst_bkgn_chk` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson)

Checked by: `error_alert`: *consistency error bit sends its alert*, *consistency alert repeats within handshake pause* (waits on a specification question).
The first check requires a handshake of `fatal_cnsty_fault` within `ErrBound` edges after the bit rises and a new one after each handshake ends.
A sender that never starts, or stops after one event, fails it.
The pause bound waits on a specification question.

<a id="req_cns_04"></a>

**REQ_CNS_04**

Once `ERR_CODE.RESET_CONSISTENCY_ERR` is 1, it shall stay 1 until the reset manager's own reset.

Sources: [Alert Hardware Implementation](../../../../../doc/contributing/hw/comportability/README.md#alert-hardware-implementation); [`ERR_CODE`](../../../ip_autogen/rstmgr/doc/registers.md#err_code)

Checked by: `error_alert`: *consistency error bit is sticky*.
The check compares the bit with 1 at every edge after it rose, until the reset manager's own reset asserts.
A bit that a software write, or the end of the check's error, clears fails it.

<a id="req_cns_05"></a>

**REQ_CNS_05**

When the state of a leaf reset's check takes a value that is not one of its valid states, the reset manager shall set `ERR_CODE.FSM_ERR`.

Sources: [`countermeasures` LEAF.FSM.SPARSE in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [`ERR_CODE.FSM_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code); [`sec_cm_leaf_fsm_sparse` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson)

Checked by: `cnsty_fsm`: *invalid check state gives FSM error* (waits on a specification question), *FSM error sets FSM error bit*.
_Invalid check state gives FSM error_ frees the state and requires an FSM error after every value that is not a valid state, held for one edge or more, so a missed value fails it.
It waits on which values are the valid states of a check. _FSM error sets FSM error bit_ requires that error to set the bit.

<a id="req_cns_06"></a>

**REQ_CNS_06**

While `ERR_CODE.FSM_ERR` is 1, the reset manager shall send the fatal alert `fatal_fault`.

Sources: [`alert_list` fatal_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)

Checked by: `error_alert`: *FSM error bit sends its alert*, *FSM alert repeats within handshake pause* (waits on a specification question).
The first check requires a handshake of `fatal_fault` within `ErrBound` edges after the bit rises and a new one after each handshake ends.
A sender that never starts, or stops after one event, fails it.
The pause bound waits on a specification question.

<a id="req_cns_07"></a>

**REQ_CNS_07**

Once `ERR_CODE.FSM_ERR` is 1, it shall stay 1 until the reset manager's own reset.

Sources: [Alert Hardware Implementation](../../../../../doc/contributing/hw/comportability/README.md#alert-hardware-implementation); [`ERR_CODE`](../../../ip_autogen/rstmgr/doc/registers.md#err_code)

Checked by: `error_alert`: *FSM error bit is sticky*.
The check compares the bit with 1 at every edge after it rose, until the reset manager's own reset asserts.
A bit that a software write, or the end of the check's error, clears fails it.

<a id="req_cns_08"></a>

**REQ_CNS_08**

Once the reset manager sends a fatal alert because a bit of `ERR_CODE` is 1, it shall keep sending that alert until its own reset.

Sources: [Alerts per Module](../../../../../doc/contributing/hw/comportability/README.md#alerts-per-module); [Alert Hardware Implementation](../../../../../doc/contributing/hw/comportability/README.md#alert-hardware-implementation)

Checked by: `error_alert`: *consistency error bit is sticky*, *consistency alert repeats within handshake pause* (waits on a specification question), *FSM error bit is sticky*, *FSM alert repeats within handshake pause* (waits on a specification question), *consistency error bit sends its alert*, *FSM error bit sends its alert*.
The stable checks keep each bit at 1 until the reset manager's own reset, and the forward checks require a new handshake after each one ends while the bit is 1.
An alert that stops fails a forward check, and a bit that clears fails a stable check.
The pause bound waits on a specification question.

<a id="req_cns_09"></a>

**REQ_CNS_09**

The reset manager shall not set `ERR_CODE.FSM_ERR` while the state of every leaf reset's check stays one of its valid states.

Sources: [`ERR_CODE.FSM_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code); [`countermeasures` LEAF.FSM.SPARSE in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)

Checked by: `cnsty_fsm`: *no FSM error from valid states* (waits on a specification question), *no FSM error without state fault*, *no FSM error bit without error*.
_No FSM error without state fault_ forbids any FSM error with no state fault. _No FSM error from valid states_ allows an error only after an invalid value, with the state free, and it waits on which values are the valid states of a check. _No FSM error bit without error_ allows the bit only after an FSM error.
An error for a valid state fails the checks on the state.

<a id="req_cns_10"></a>

**REQ_CNS_10**

When the root of a leaf reset asserts and the leaf reset stays released for longer than the check timeout, the reset manager shall set `ERR_CODE.RESET_CONSISTENCY_ERR`.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks); [`ERR_CODE.RESET_CONSISTENCY_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code)

Checked by: `cnsty_fault`: *unfollowed root gives consistency error* (waits on a specification question), *consistency error sets consistency error bit*, *every leaf output has its check* (waits on a specification question), *life cycle div4 leaves checked* (waits on a specification question).
_Unfollowed root gives consistency error_ keeps the freed leaf released after its root asserts and requires the error, and _consistency error sets consistency error bit_ requires the bit. _Unfollowed root gives consistency error_, _every leaf output has its check_ and _life cycle div4 leaves checked_ wait on the value of the check timeout. _Life cycle div4 leaves checked_ also waits on whether a fault on a life cycle io_div4 leaf must raise the consistency error.


### Reset indications for the alert handler

Testpoints: [`rst_en`](../../../data/rstmgr_env_fpv_testplan.hjson#rst_en) (V2, priority 2).

<a id="req_ind_01"></a>

**REQ_IND_01**

The reset-active indication of a leaf reset shall be MuBi4True in every cycle in which the leaf reset is asserted.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler)

Checked by: `rst_en`: *indication equals MuBi4True while leaf asserted*, *leaf drives its own indication field*.
The check compares the indication with MuBi4True in every step in which the leaf is asserted, the step of an assertion with no clock edge included.
An indication that turns MuBi4True later than its leaf fails it.

<a id="req_ind_02a"></a>

**REQ_IND_02a**

After a leaf reset releases, its reset-active indication shall become MuBi4False within `IndicationDelay` rising edges of the leaf clock.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler); [Integration Considerations](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#integration-considerations)

Checked by: `rst_en`: *indication turns MuBi4False after leaf release* (waits on a specification question), *leaf drives its own indication field*.
The check *indication turns MuBi4False after leaf release* counts the leaf clock edges after the release and requires MuBi4False after `IndicationDelay` of them, so an indication that stays MuBi4True fails it.
It waits on the value of `IndicationDelay`.
The wiring check only ties the indication to its leaf.

<a id="req_ind_02b"></a>

**REQ_IND_02b**

While a leaf reset stays released, its reset-active indication shall stay MuBi4False once it has become MuBi4False.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler)

Checked by: `rst_en`: *indication stays MuBi4False while leaf released*, *leaf drives its own indication field*.
The check requires the indication to keep MuBi4False until the leaf asserts again.
An indication that changes while the leaf stays released fails it.

<a id="req_ind_03"></a>

**REQ_IND_03**

The reset-active indication of a leaf reset shall be MuBi4True or MuBi4False in every cycle.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler); [prim_mubi_pkg.sv](../../../../ip/prim/rtl/prim_mubi_pkg.sv)

Checked by: `rst_en`: *indication is MuBi4True or MuBi4False*, *leaf drives its own indication field*.
The check compares the indication with the two values in every step, before the bound of `IndicationDelay` too.
An indication that passes through another value while it changes fails it.


## Reset trees

This group is security-relevant ([Groups](#groups)).

*Conditions*

* The two power-on inputs and every leaf reset.
* These requirements apply while scan mode is off, for each leaf and power domain listed in the leaf table.
  A reset is asserted when its value is 0.
* Clock-counted delays assume the leaf clock runs.
  An assertion or release without a specified cycle count is required once the clocks it needs have run long enough.
* The software reset index `i` ranges from 0 to `NumSwResets` - 1.
* Two places of the specification disagree on which tree a non-debug-module reset request asserts outside the states PROD and PROD_END.
  The table of reset requests ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)) gives the life cycle tree, and the note below it ([Reset Information](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-information)) gives the system tree.
* The requirements on a non-debug-module reset request follow [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary), so their checks wait on which tree such a request asserts.
* Two places of the specification disagree on which blocks software can reset.
  [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets) and [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology) name `spi_device`, `usbdev`, `spi_host` and `i2c`, and the reset list also marks `i3c0` and `i3c1` ([`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson)).
* The requirements follow the reset list, because the specification says that the system decides how many leaf resets there are ([Output Leaf Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#output-leaf-resets)).

### POR reset tree

Testpoints: [`por_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#por_assert) (V1, priority 1), [`por_release`](../../../data/rstmgr_env_fpv_testplan.hjson#por_release) (V1, priority 1), [`por_main`](../../../data/rstmgr_env_fpv_testplan.hjson#por_main) (V2, priority 2).

<a id="req_por_01"></a>

**REQ_POR_01**

While the AON power-on input is 0, every leaf reset in every power domain shall be asserted, without waiting for a clock edge.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Clocking and Reset](../../design/README.md#clocking-and-reset)

Checked by: `por_assert`: *AON input 0 asserts POR root*; `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The checks require the POR root, the power-on reset of the Main domain and both roots of each domain to be asserted while the AON input is 0, with no clock edge.
Each leaf is asserted while its root is, so a design that waits for a clock edge or leaves one root released fails.

<a id="req_por_02"></a>

**REQ_POR_02**

No leaf reset shall release before the AON power-on input has been 1 for `PorStretchCount` consecutive cycles of the AON clock.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [`reset_stretcher` in rstmgr_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson)

Checked by: `por_release`: *POR root holds for stretch count*, *POR release counts the filter stages* (waits on a specification question); `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first check fails a POR root released before `PorStretchCount` AON clock edges have passed since the last 0.
Each leaf is asserted while its root is.
The bound with the filter stages waits on whether the earliest release of the POR root counts the filter stages.

<a id="req_por_03a"></a>

**REQ_POR_03a**

A 0 of any length on the AON power-on input, at any time, shall assert every leaf reset again.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Clocking and Reset](../../design/README.md#clocking-and-reset)

Checked by: `por_assert`: *AON input 0 asserts POR root*, *POR leaves assert despite stuck select* (waits on a specification question); `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The checks hold at every moment, so a 0 shorter than one AON clock period asserts every root again.
A design that filters out a short 0 fails.
A fault on the scan select waits on whether a stuck scan select of a root is within the scan countermeasure.

<a id="req_por_03b"></a>

**REQ_POR_03b**

After a 0 of any length on the AON power-on input, no leaf reset shall release before the input has stayed 1 for `PorStretchCount` consecutive cycles of the AON clock after that 0.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)

Checked by: `por_release`: *POR root holds for stretch count*, *POR release counts the filter stages* (waits on a specification question); `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
A 0 of any length, also one between two AON clock edges, sets the count back to 0, so a design that counts through a short 0 releases early and fails.
The bound with the filter stages waits until the specification settles whether the earliest release of the POR root counts the filter stages.

<a id="req_por_04"></a>

**REQ_POR_04**

Once the AON power-on input stays 1, the POR leaves shall release.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)

Checked by: `por_release`: *POR root eventually releases*; `leaf_release`: *leaf releases within the sync delay*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first check requires the POR root to release while the input stays 1 and the AON clock runs.
A POR leaf has no software request, so it releases within `SecMaxSyncDelay` edges of its leaf clock after the POR root.
A POR root that stays asserted forever fails.

<a id="req_por_05"></a>

**REQ_POR_05**

While the Main power-on input is 0, every leaf reset of the Main domain shall be asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Clocking and Reset](../../design/README.md#clocking-and-reset)

Checked by: `por_main`: *Main input 0 asserts power-on reset*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The checks require the power-on reset of the Main domain, and with it both roots of the Main domain, to be asserted at any time the Main input is 0.
Every leaf of the Main domain has one of these roots and is asserted while it is asserted.

<a id="req_por_06"></a>

**REQ_POR_06**

Once the Main power-on input stays 1 and the POR leaves have released, the Main power-on input shall no longer hold any leaf reset of the Main domain asserted. (*RTL*)

Sources: RTL.
No specification states this rule.
Related documentation: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)

Checked by: `por_main`: *Main power-on reset eventually releases*, *Main power-on reset releases after input* (waits on a specification question).
With the Main input 1 throughout, the first check requires the power-on reset of the Main domain to release after the POR root, so a domain held forever fails.
The second check waits until the specification settles when the Main power-on input releases its domain.

<a id="req_por_07"></a>

**REQ_POR_07**

A POR leaf shall not assert while the AON power-on input stays 1.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)

Checked by: `por_assert`: *only AON input asserts POR root*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The check fails a POR root that goes from released to asserted while the AON input is 1.
A POR leaf has no software request and asserts only with its root, so a POR leaf that asserts on the Main input or on a request fails.


### Life cycle reset tree

Testpoints: [`root_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#root_assert) (V1, priority 1), [`root_release`](../../../data/rstmgr_env_fpv_testplan.hjson#root_release) (V1, priority 1), [`root_report`](../../../data/rstmgr_env_fpv_testplan.hjson#root_report) (V2, priority 2).

<a id="req_lc_01a"></a>

**REQ_LC_01a**

Once the power manager raises the life cycle request of a power domain, every life cycle leaf of that domain shall assert. (*RTL*: the delay from the request to the assertion of the leaves)

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Life Cycle Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#life-cycle-reset-tree).
No specification states the delay from the request to the assertion of the leaves.

Checked by: `root_assert`: *life cycle request asserts its root*, *requested leaves assert despite stuck select* (waits on a specification question); `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *life cycle root is reported* (waits on a specification question).
The first check requires the life cycle root of the domain to assert while the request stays raised and the io_div4 clock inputs run.
Each life cycle leaf of the domain is asserted while that root is, so a design that ignores the request, or answers it in the other domain, fails.
The check under a stuck scan select waits until the specification settles whether a stuck scan select of a root is within the scan countermeasure.

<a id="req_lc_01b"></a>

**REQ_LC_01b**

While the power manager keeps the life cycle request of a power domain raised, every life cycle leaf of that domain shall stay asserted once it has asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)

Checked by: `root_assert`: *life cycle root holds while requested*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first check fails a life cycle root that releases while the request of its domain is still raised.
Each life cycle leaf of the domain is asserted while that root is, so it stays asserted too.

<a id="req_lc_02"></a>

**REQ_LC_02**

A life cycle leaf of a power domain shall not assert while the power-on reset of that domain stays released, unless the power manager has raised the life cycle request of that domain since the leaf last released.

Sources: [Life Cycle Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#life-cycle-reset-tree)

Checked by: `root_assert`: *unrequested life cycle root stays released*, *root upset asserts no leaf* (waits on a specification question); `por_main`: *only inputs assert Main power-on reset*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first checks fail a life cycle root that asserts while the power-on reset of its domain is released and no life cycle request of its domain was raised since the root last released.
A life cycle leaf asserts only with its root.
The check under an upset of a root waits until the specification settles whether a fault on a root is within what the consistency checks guard against.

<a id="req_lc_03"></a>

**REQ_LC_03**

When the power manager clears the life cycle request of a power domain and keeps it cleared, while the power-on reset of that domain stays released, every life cycle leaf of that domain shall release.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Fast Clock Domain FSM](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md#fast-clock-domain-fsm)

Checked by: `root_release`: *life cycle root eventually releases*; `leaf_release`: *leaf releases within the sync delay*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first check requires the life cycle root to release while the request stays cleared, the power-on reset stays released and the io_div4 clock inputs run.
A life cycle leaf has no software request, so it releases within `SecMaxSyncDelay` edges of its leaf clock after its root.

<a id="req_lc_04"></a>

**REQ_LC_04**

The reset manager shall report to the power manager on `pwr`, for each power domain, whether the life cycle root of that domain is asserted. (*RTL*)

Sources: RTL.
No specification states this rule.
Related documentation: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Fast Clock Domain FSM](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md#fast-clock-domain-fsm)

Checked by: `root_report`: *life cycle root is reported* (waits on a specification question).
No specification gives the content of the report, so the check waits until the specification settles what the reset manager reports to the power manager.
The check then compares the report of each domain with its life cycle root.


### System reset tree

Testpoints: [`root_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#root_assert) (V1, priority 1), [`root_release`](../../../data/rstmgr_env_fpv_testplan.hjson#root_release) (V1, priority 1), [`root_report`](../../../data/rstmgr_env_fpv_testplan.hjson#root_report) (V2, priority 2).

<a id="req_sys_01a"></a>

**REQ_SYS_01a**

Once the power manager raises the system request of a power domain, every system leaf of that domain shall assert. (*RTL*: the delay from the request to the assertion of the leaves)

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals).
No specification states the delay from the request to the assertion of the leaves.

Checked by: `root_assert`: *system request asserts system root*, *requested leaves assert despite stuck select* (waits on a specification question); `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *system root is reported* (waits on a specification question).
The first check requires the system root of the domain to assert while the request stays raised and the io_div4 clock inputs run.
Each system leaf of the domain is asserted while that root is.
The check under a stuck scan select waits until the specification settles whether a stuck scan select of a root is within the scan countermeasure.

<a id="req_sys_01b"></a>

**REQ_SYS_01b**

While the power manager keeps the system request of a power domain raised, every system leaf of that domain shall stay asserted once it has asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)

Checked by: `root_assert`: *system root holds while requested*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first check fails a system root that releases while the request of its domain is still raised.
Each system leaf of the domain is asserted while that root is.

<a id="req_sys_02"></a>

**REQ_SYS_02**

A system leaf of a power domain shall not assert while the power-on reset of that domain stays released, unless the power manager has raised the system request of that domain since the leaf last released.

Sources: [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree); [Life Cycle Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#life-cycle-reset-tree)

Checked by: `root_assert`: *unrequested system root stays released*, *root upset asserts no leaf* (waits on a specification question); `por_main`: *only inputs assert Main power-on reset*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first checks fail a system root that asserts while the power-on reset of its domain is released and no system request of its domain was raised since the root last released.
A system leaf asserts only with its root.
The check under an upset of a root waits until the specification settles whether a fault on a root is within what the consistency checks guard against.

<a id="req_sys_03"></a>

**REQ_SYS_03**

When the power manager clears the system request of a power domain and keeps it cleared, while the power-on reset of that domain stays released, every system leaf of that domain shall release.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)

Checked by: `root_release`: *system root eventually releases*; `leaf_release`: *leaf releases within the sync delay*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The first check requires the system root to release while the request stays cleared, the power-on reset stays released and the io_div4 clock inputs run.
A system leaf has no software request, so it releases within `SecMaxSyncDelay` edges of its leaf clock after its root.

<a id="req_sys_04"></a>

**REQ_SYS_04**

The reset manager shall report to the power manager on `pwr`, for each power domain, whether the system root of that domain is asserted. (*RTL*)

Sources: RTL.
No specification states this rule.
Related documentation: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)

Checked by: `root_report`: *system root is reported* (waits on a specification question).
No specification gives the content of the report, so the check waits until the specification settles what the reset manager reports to the power manager.
The check then compares the report of each domain with its system root.


### Output leaf resets

Testpoints: [`leaf_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_assert) (V1, priority 1), [`leaf_release`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_release) (V1, priority 1).

<a id="req_leaf_01"></a>

**REQ_LEAF_01**

A leaf reset shall be asserted while its root is asserted in the leaf's power domain, without waiting for an edge of its leaf clock.

Sources: [Output Leaf Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#output-leaf-resets); [Details and rationale for asynchronous active low reset strategy](../../../../../doc/contributing/hw/comportability/README.md#details-and-rationale-for-asynchronous-active-low-reset-strategy)

Checked by: `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The first check compares the leaf with its parent input in every step, also with no clock edge, so a leaf that waits for a clock edge fails it.
The wiring checks make the parent input the root of the leaf table and the leaf its own bit of `resets`, for the shadow leaves too.

<a id="req_leaf_02"></a>

**REQ_LEAF_02**

A leaf reset shall release no earlier than the first rising edge of its leaf clock after its root releases.

Sources: [Details and rationale for asynchronous active low reset strategy](../../../../../doc/contributing/hw/comportability/README.md#details-and-rationale-for-asynchronous-active-low-reset-strategy)

Checked by: `leaf_release`: *leaf release waits for clock edge*, *leaf clock equals leaf table clock*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The check allows a release only in a step in which the leaf clock rises, after the step of the root release.
A leaf that releases with its root, or with no edge of its clock, fails it.
The wiring checks make that clock the leaf clock of the table.

<a id="req_leaf_03"></a>

**REQ_LEAF_03**

A leaf reset shall release within `SecMaxSyncDelay` rising edges of its leaf clock after its root releases, while its software request, if it has one, stays released.

Sources: [Output Leaf Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#output-leaf-resets); [Hardware Interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md#hardware-interfaces)

Checked by: `leaf_release`: *leaf releases within the sync delay*, *leaf clock equals leaf table clock*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The check counts the rising edges of the leaf clock after the root and the software request have both released.
It requires the leaf released after `SecMaxSyncDelay` of them, so a leaf that stays asserted longer fails it.

<a id="req_leaf_04"></a>

**REQ_LEAF_04**

A leaf reset shall not assert while its root stays released and its software request, if it has one, has stayed released for at least `SecMaxSyncDelay` rising edges of its leaf clock.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)

Checked by: `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The check lets the leaf assert only with its parent input asserted or a recent software request, so a leaf that asserts with neither cause fails it.
The wiring check excludes a software leaf with the system root alone, which waits on whether a software leaf follows the system root.


### Power domains and reset trees

Testpoints: [`power_domains`](../../../data/rstmgr_env_fpv_testplan.hjson#power_domains) (V2, priority 2).

<a id="req_pd_01"></a>

**REQ_PD_01**

While the power manager raises both the life cycle and the system requests of the Main domain, every leaf reset of the Main domain shall be asserted, the leaves under software control included. (*RTL*: the delay from the requests to the assertion of the leaves)

Sources: [Power Domains and Reset Trees](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#power-domains-and-reset-trees).
No specification states the delay from the requests to the assertion of the leaves.

Checked by: `root_assert`: *life cycle request asserts its root*, *life cycle root holds while requested*, *system request asserts system root*, *system root holds while requested*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
Every leaf of the Main domain is a life cycle, system or software leaf.
The checks require both roots of Main to assert and stay asserted while their requests stay raised.
Each software leaf is asserted while its life cycle root is, and every other leaf while its root is.

<a id="req_pd_02"></a>

**REQ_PD_02**

A reset of the Main domain alone shall not assert any leaf reset of the AON domain.
A reset of the Main domain alone is the Main power-on input at 0, or requests on `pwr` for the Main domain only.

Sources: [Power Domains and Reset Trees](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#power-domains-and-reset-trees); [Clocking and Reset](../../design/README.md#clocking-and-reset)

Checked by: `por_assert`: *only AON input asserts POR root*; `root_assert`: *unrequested life cycle root stays released*, *unrequested system root stays released*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
A leaf of the AON domain has the POR root or an AON root, no software request, and asserts only with its root.
The checks fail the POR root if it asserts while the AON input is 1, and an AON root if it asserts on the Main power-on input or on a request for the Main domain.


### Software controlled resets

Testpoints: [`leaf_sw_rst`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_sw_rst) (V2, priority 2), [`sw_rst_lock`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_lock) (V2S, priority 2), [`sw_rst_ctrl`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_ctrl) (V2, priority 2), [`sw_rst_blocks`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_blocks) (V2, priority 2).

<a id="req_sw_01a"></a>

**REQ_SW_01a**

Once bit `i` of `SW_RST_CTRL_N` has been 0 for `SecMaxSyncDelay` rising edges of the leaf clock of software leaf `i`, that leaf shall be asserted.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [`sw_rst` in rstmgr_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson)

Checked by: `leaf_sw_rst`: *software request asserts its leaf*, *software bit drives only its leaf*, *request changes only on register clock*; `leaf_release`: *leaf clock equals leaf table clock*; `leaf_assert`: *leaf drives its own output bit*.
The check requires the leaf asserted once the request has stayed asserted for `SecMaxSyncDelay` leaf clock edges, so a leaf that ignores or delays its request fails it.
Wiring checks make the request bit `i` at 0 and the clock the leaf clock.
The leaf run assumes contract C1.

<a id="req_sw_01b"></a>

**REQ_SW_01b**

Once software leaf `i` is asserted while bit `i` of `SW_RST_CTRL_N` is 0, it shall stay asserted while the bit stays 0.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)

Checked by: `leaf_sw_rst`: *leaf held while software request holds*, *software bit drives only its leaf*, *request changes only on register clock*.
The check requires a leaf that is asserted while its request is asserted to stay asserted until the request releases.
A leaf that releases while the bit is still 0 fails it.
The leaf run assumes contract C1, which _request changes only on register clock_ proves.

<a id="req_sw_02"></a>

**REQ_SW_02**

When bit `i` of `SW_RST_CTRL_N` returns to 1 while the root of software leaf `i` is released, that leaf shall release within `SecMaxSyncDelay` rising edges of its leaf clock.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)

Checked by: `leaf_sw_rst`: *software leaf releases within sync delay*, *software bit drives only its leaf*, *request changes only on register clock*; `leaf_release`: *leaf clock equals leaf table clock*; `leaf_assert`: *leaf parent equals leaf table root*.
The check counts leaf clock edges after the request releases, with the root released, and requires the leaf released after `SecMaxSyncDelay` of them.
A leaf asserted longer fails it.
The leaf run assumes contract C1, which _request changes only on register clock_ proves.

<a id="req_sw_03"></a>

**REQ_SW_03**

Bit `i` of `SW_RST_CTRL_N` shall assert no leaf reset other than software leaf `i`.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [`sw_rst_cg` in rstmgr_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson)

Checked by: `leaf_sw_rst`: *software bit drives only its leaf*; `leaf_assert`: *leaf assertion needs root or request*.
The wiring check gives bit `i` to one leaf only, and the leaf check lets a leaf assert only with its own root or its own request.
A bit that also asserts another leaf fails one of the two.

<a id="req_sw_04a"></a>

**REQ_SW_04a**

The leaves under software control shall be the `NumSwResets` leaves that the reset list marks `sw: true` (the leaf table).

Sources: [`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson); [`param_list` NumSwResets in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: `leaf_sw_rst`: *software bit drives only its leaf*.
The check compares the software request of every leaf with the leaf table: the ten marked leaves take a bit, and every other leaf takes none.
A design that gives a bit to another leaf, or none to a marked leaf, fails it.

<a id="req_sw_04b"></a>

**REQ_SW_04b**

Bit `i` of `SW_RST_CTRL_N` shall control the `i`-th leaf that the reset list marks `sw: true`, in the list's order (the leaf table).

Sources: [`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson); [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)

Checked by: `leaf_sw_rst`: *software bit drives only its leaf*.
The check ties bit `i` to the `i`-th marked leaf in the order of the leaf table.
Two bits that are swapped fail it.

<a id="req_sw_05"></a>

**REQ_SW_05**

A software write to bit `i` of `SW_RST_CTRL_N` shall leave the bit unchanged while bit `i` of `SW_RST_REGWEN` is 0.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_lock`: *locked software bit keeps its value*, *locked bit keeps value after upset* (waits on a specification question).
The check compares the held bit before and after each write while its lock bit is 0.
A locked bit that takes the write fails it.
The check under an upset waits until the specification settles whether a lock bit must resist one upset.

<a id="req_sw_06"></a>

**REQ_SW_06**

A software write to bit `i` of `SW_RST_CTRL_N` shall set the bit to the written value while bit `i` of `SW_RST_REGWEN` is 1.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen)

Checked by: `sw_rst_ctrl`: *unlocked software bit takes written value*.
The check compares the held bit with the bit that the testbench's copy of the write carries.
A bit that keeps its old value, or takes another bit of the write, fails it.

<a id="req_sw_07a"></a>

**REQ_SW_07a**

A software write of 0 to bit `i` of `SW_RST_REGWEN` shall clear the bit.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_lock`: *write of 0 clears lock bit*.
The check requires the lock bit to be 0 after each write that carries 0 in it.
A lock that software cannot close fails it.

<a id="req_sw_07b"></a>

**REQ_SW_07b**

A software write of 1 to bit `i` of `SW_RST_REGWEN` shall leave the bit unchanged.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_lock`: *lock bit changes only by clearing*.
The check allows the lock bit to change only on a write of 0 to it.
A write of 1 that reopens a closed lock fails it.

<a id="req_sw_08"></a>

**REQ_SW_08**

Bit `i` of `SW_RST_REGWEN` shall lock no bit of `SW_RST_CTRL_N` other than bit `i`.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_ctrl`: *unlocked software bit takes written value*.
The check holds for bit `i` whatever the other lock bits hold.
A lock bit that also locks another bit of `SW_RST_CTRL_N` makes that bit refuse a write and fails it.

<a id="req_sw_09"></a>

**REQ_SW_09**

After the reset manager's own reset, every bit of `SW_RST_CTRL_N` shall be 1.

Sources: [`SW_RST_CTRL_N.VAL`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Register Reinitialization](../../../../../util/reggen/README.md#register-reinitialization)

Checked by: `sw_rst_ctrl`: *software bit equals 1 after reset*.
The check compares each bit with 1 in the first step after the reset.
A bit that resets to 0 holds its leaf in reset and fails it.

<a id="req_sw_10"></a>

**REQ_SW_10**

After the reset manager's own reset, every bit of `SW_RST_REGWEN` shall be 1.

Sources: [`SW_RST_REGWEN.EN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Register Reinitialization](../../../../../util/reggen/README.md#register-reinitialization)

Checked by: `sw_rst_lock`: *lock bit equals 1 after reset*.
The check compares each lock bit with 1 in the first step after the reset.
A lock that starts closed fails it.

<a id="req_sw_11a"></a>

**REQ_SW_11a**

No hardware event other than the reset manager's own reset shall change `SW_RST_CTRL_N`.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Type RW](../../../../../util/reggen/README.md#type-rw)

Checked by: `sw_rst_ctrl`: *software bit changes only on write*.
The check allows a change only at an edge that takes a software write or under the reset manager's own reset.
A bit that a root, a leaf or a request on `pwr` changes fails it.

<a id="req_sw_11b"></a>

**REQ_SW_11b**

No hardware event other than the reset manager's own reset shall change `SW_RST_REGWEN`.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Type RW](../../../../../util/reggen/README.md#type-rw)

Checked by: `sw_rst_lock`: *lock bit changes only by clearing*.
The check allows a change only at an edge that takes a software write of 0 or under the reset manager's own reset.
A lock bit that hardware sets or clears fails it.

<a id="req_sw_12a"></a>

**REQ_SW_12a**

A block that the top makes software resettable shall have no configuration register lockdown.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
No port of the reset manager shows the registers of a block behind a software leaf.
The owners of the top check the block behind each of the ten software leaves for configuration register lockdown.

<a id="req_sw_12b"></a>

**REQ_SW_12b**

A block that the top makes software resettable shall not operate on secret data (keys), unless a software reset makes that data unusable until an initialization routine runs.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The owners of the top check the block behind each of the ten software leaves for secret data.
Where a block operates on keys, they check that a software reset makes them unusable until an initialization routine runs.

<a id="req_sw_12c"></a>

**REQ_SW_12c**

A block that the top makes software resettable shall not alter software's perception of time or its general control flow, as a timer or an interrupt aggregator can.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The owners of the top check that no block behind the ten software leaves can alter software's perception of time or its general control flow, as a timer or an interrupt aggregator can.

<a id="req_sw_12d"></a>

**REQ_SW_12d**

A block that the top makes software resettable shall contain no sensor function for security.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The owners of the top check that no block behind the ten software leaves contains a sensor function for security.

<a id="req_sw_12e"></a>

**REQ_SW_12e**

A block that the top makes software resettable shall not control life cycle or a related function.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The owners of the top check that no block behind the ten software leaves controls life cycle or a related function.

<a id="req_sw_13"></a>

**REQ_SW_13**

When bit `i` of `SW_RST_CTRL_N` returns to 1, software leaf `i` shall release no earlier than the first rising edge of its leaf clock after the write.

Sources: [Details and rationale for asynchronous active low reset strategy](../../../../../doc/contributing/hw/comportability/README.md#details-and-rationale-for-asynchronous-active-low-reset-strategy)

Checked by: `leaf_sw_rst`: *software release waits for clock edge*, *software bit drives only its leaf*, *request changes only on register clock*; `leaf_release`: *leaf clock equals leaf table clock*.
The check allows a release only at a rising leaf clock edge in a step after the request released.
A leaf that releases in the step of the write, or with no edge of its clock, fails it.
The leaf run assumes contract C1, which _request changes only on register clock_ proves.


### Summary of reset requests

Testpoints: [`reset_requests`](../../../data/rstmgr_env_fpv_testplan.hjson#reset_requests) (V2, priority 2).

<a id="req_sum_01"></a>

**REQ_SUM_01**

A hardware reset request or a directed software system reset request shall assert the life cycle, system and software controlled leaves in all power domains.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)

Checked by: `root_assert`: *life cycle request asserts its root*, *system request asserts system root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *life cycle root is reported* (waits on a specification question), *system root is reported* (waits on a specification question).
For these requests the power manager raises the life cycle and system requests of every power domain.
The checks then require every life cycle and system root to assert, each software leaf to be asserted while its life cycle root is, and every other leaf while its root is.
The requirement stays open until the specification settles what the reset manager reports to the power manager, since the rule that the power manager holds a request until the root asserts is its premise.

<a id="req_sum_02"></a>

**REQ_SUM_02**

When the power manager reports a non-debug-module reset request on `pwr` and raises the life cycle and system requests of every power domain, every life cycle, system and software leaf of every power domain shall assert.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree)

Checked by: `root_assert`: *life cycle request asserts its root*, *system request asserts system root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The checks give the same result as for [`REQ_SUM_01`](#req_sum_01).
The requirement stays open until the specification settles which tree a non-debug-module reset request asserts.

<a id="req_sum_03a"></a>

**REQ_SUM_03a**

When the power manager reports a non-debug-module reset request on `pwr` and raises the life cycle requests of every power domain without a system request, every life cycle and software leaf of every power domain shall assert.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree)

Checked by: `root_assert`: *life cycle request asserts its root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The checks require every life cycle root to assert, each software leaf to be asserted while its life cycle root is, and each life cycle leaf while its root is.
The requirement stays open until the specification settles which tree a non-debug-module reset request asserts.

<a id="req_sum_03b"></a>

**REQ_SUM_03b**

When the power manager reports a non-debug-module reset request on `pwr` and raises the life cycle requests of every power domain without a system request, no system leaf shall assert while the power-on reset of its power domain stays released.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree)

Checked by: `root_assert`: *unrequested system root stays released*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
With no system request and the power-on reset of its domain released, the first check fails a system root that asserts.
A system leaf has no software request and asserts only with its root.
The requirement stays open until the specification settles which tree a non-debug-module reset request asserts, and, in the Main domain, until the specification settles when the Main power-on input releases its domain.

<a id="req_sum_04a"></a>

**REQ_SUM_04a**

A low power entry that powers the Main domain down shall assert the life cycle, system and software leaves of the Main domain.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)

Checked by: `root_assert`: *life cycle request asserts its root*, *system request asserts system root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *life cycle root is reported* (waits on a specification question), *system root is reported* (waits on a specification question).
Such a low power entry raises both requests of the Main domain.
The checks then require both roots of the Main domain to assert, each software leaf to be asserted while its life cycle root is, and every other leaf of Main while its root is.
The requirement stays open until the specification settles what the reset manager reports to the power manager, since the rule that the power manager holds a request until the root asserts is its premise.

<a id="req_sum_04b"></a>

**REQ_SUM_04b**

A low power entry that powers the Main domain down shall not assert any leaf reset of the AON domain while the power-on reset of the AON domain stays released.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)

Checked by: `por_assert`: *only AON input asserts POR root*; `root_assert`: *unrequested life cycle root stays released*, *unrequested system root stays released*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
Such a low power entry raises no request of the AON domain.
The checks keep the POR root released while the AON input is 1, and both AON roots released.
An AON leaf asserts only with its root.


## Scan mode

This group is security-relevant ([Groups](#groups)).

*Conditions*

* The inputs `scanmode_i` and `scan_rst_ni`; countermeasure `SCAN.INTERSIG.MUBI` ([`countermeasures` SCAN.INTERSIG.MUBI in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).
* The keys `scan` and `scan_reset` of the register description give the reset manager these inputs ([Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)).

Testpoints: [`scan_mubi`](../../../data/rstmgr_env_fpv_testplan.hjson#scan_mubi) (V2S, priority 2), [`scan_reset`](../../../data/rstmgr_env_fpv_testplan.hjson#scan_reset) (V2, priority 2).

<a id="req_scan_01"></a>

**REQ_SCAN_01**

The reset manager shall treat every value of `scanmode_i` other than MuBi4True as scan mode off.

Sources: [`countermeasures` SCAN.INTERSIG.MUBI in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [`sec_cm_scan_intersig_mubi` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson)

Checked by: `scan_mubi`: *scan reset needs MuBi4True to assert*, *scan reset needs MuBi4True to hold*, *requested leaf asserts or alert sent* (waits on a specification question).
The checks hold at each of the 15 values other than MuBi4True, with `scan_rst_ni` free.
A design that takes a value one bit away from MuBi4True as scan mode on lets the scan reset assert a leaf without a cause, and fails the first check.
The check under a stuck scan select waits until the specification settles whether a stuck scan select of a root is within the scan countermeasure.

<a id="req_scan_02"></a>

**REQ_SCAN_02**

While scan mode is on and `scan_rst_ni` is 0, every leaf reset shall be asserted. (*RTL*)

Sources: RTL.
No specification states this rule.
Related documentation: [`countermeasures` SCAN.INTERSIG.MUBI in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)

Checked by: `scan_reset`: *scan reset asserts every leaf*.
The check reads every leaf bit of `resets` in every step of a scan reset, with every root and every clock free.
A leaf that the scan reset misses, or reaches only on a clock edge, fails it.


## Registers and bus

This group is security-relevant ([Groups](#groups)).

*Conditions*

* These requirements apply while scan mode is off.
* The alerts `fatal_fault` and `fatal_cnsty_fault` ([`alert_list` in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)) and the bits of `ERR_CODE` that cause them.
* An *illegal request* has an undefined opcode ([Usage of Opcode, Size and Mask](../../../../ip/tlul/README.md#usage-of-opcode-size-and-mask)) or a wrong combination of `a_addr[1:0]`, `a_size` and `a_mask` ([Explicit Error Cases](../../../../ip/tlul/README.md#explicit-error-cases)).
* A request is also illegal when its address maps no register once the address bits that the block does not decode are dropped ([Error responses](../../../../../util/reggen/README.md#error-responses)).
* A write is also illegal when it is narrower than its register, or when it is narrower than 32 bits and not aligned to a word ([Error responses](../../../../../util/reggen/README.md#error-responses)).
* A write whose `instr_type` is True is also illegal.
  The shared testplan `tl_device_access_types_wo_intg_testplan.hjson` lists this case.
* A *failed request* is a request whose command integrity code or data integrity code does not match ([Usage of User Bits](../../../../ip/tlul/README.md#usage-of-user-bits)).
* No requirement says whether a request that is not illegal, and whose `a_mask` leaves out a byte lane that its address and size make active, receives an error: [Usage of Opcode, Size and Mask](../../../../ip/tlul/README.md#usage-of-opcode-size-and-mask) let the device choose.

Testpoints: [`error_alert`](../../../data/rstmgr_env_fpv_testplan.hjson#error_alert) (V2S, priority 2).

<a id="req_alert_05"></a>

**REQ_ALERT_05**

Apart from its answers to the alert handler's pings, the reset manager shall send `fatal_fault` only while `ERR_CODE.REG_INTG_ERR` or `ERR_CODE.FSM_ERR` is 1, or as the alert event of an alert test write.

Sources: [`alert_list` fatal_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Ping Testing](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#ping-testing)

Checked by: `error_alert`: *no fatal fault alert without cause*.
The check allows a handshake of `fatal_fault` only while one of the two bits is 1, or for one ping or alert test write not yet answered.
A sender that starts an alert with both bits at 0 and no such cause fails it.

<a id="req_alert_06"></a>

**REQ_ALERT_06**

Apart from its answers to the alert handler's pings, the reset manager shall send `fatal_cnsty_fault` only while `ERR_CODE.RESET_CONSISTENCY_ERR` is 1, or as the alert event of an alert test write.

Sources: [`alert_list` fatal_cnsty_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Ping Testing](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#ping-testing)

Checked by: `error_alert`: *no consistency alert without cause*.
The check allows a handshake of `fatal_cnsty_fault` only while the bit is 1, or for one ping or alert test write not yet answered.
A sender that starts an alert with the bit at 0 and no such cause fails it.
