# Reset Manager FPV requirements

These requirements establish the expected behavior of the Earl Grey reset manager for formal verification. They describe the reset trees and their leaf outputs, software reset control, shadow resets, consistency checks, reset indications, fatal alerts and scan mode.

The [FPV plan](README.md#how-the-plan-fits-together) defines the verification approach. Its testplan groups related requirements into testpoints and specifies the planned checks. The [HJSON requirements file](../../../data/rstmgr_env_fpv_requirements.hjson) contains the same statements and verification explanations for tools to read.

Requirements based on the specification have kind `spec`. A *Specification gap* mark identifies a proposed rule that the specification does not state; the corresponding HJSON kind is `spec silent`. Related documents explain the context but do not establish that rule. An *Unspecified timing* mark identifies a missing latency definition within an otherwise specified requirement. The descriptions below explain which checks are planned and which await clarification.

The requirements cover the primary partition in Main and the secondary partition in AON. The current register description and top configuration define their interfaces and placement. The [merged partitioning change](https://github.com/lowRISC/opentitan/pull/32376) supplies the designer's stated deep-sleep and retention behavior where the theory of operation still describes a unified block. Requirements that use that design description cite it explicitly.

## Requirements by stage

| Stage | Requirements |
|---|---|
| V1 | 18 |
| V2 | 35 |
| V2S | 22 |

Each requirement targets the stage of its testpoint. Within a stage, priority 1 checks are scheduled first. The [sign-off criteria](README.md#sign-off-criteria-per-stage) define when that stage can close.

## Requirements by feature

| Feature | Requirements | Testpoints |
|---|---|---|
| [Reset topology](#reset-topology) | 2 | `module_cascade` |
| [Leaf reset safeguards](#leaf-reset-safeguards) | 18 | `leaf_shadow`, `cnsty_fault`, `cnsty_no_false`, `error_alert`, `cnsty_fsm`, `rst_en`, `split_power` |
| [Reset trees](#reset-trees) | 51 | `por_assert`, `por_release`, `por_main`, `root_assert`, `root_release`, `root_report`, `leaf_assert`, `leaf_release`, `power_domains`, `leaf_sw_rst`, `sw_rst_lock`, `sw_rst_ctrl`, `sw_rst_blocks`, `reset_requests` |
| [Scan mode](#scan-mode) | 2 | `scan_mubi`, `scan_reset` |
| [Registers and bus](#registers-and-bus) | 2 | `error_alert` |
| **Total** | **75** | |

The security checks address reset consistency, shadow reset independence, software reset locks, scan control and fatal alert causes. Their scope and countermeasures are described with the affected requirements.

## Terms

| Term | Meaning |
|---|---|
| Leaf reset, leaf output | One generated leaf reset in one power domain, including a shadow copy when configured. Its destination is a field of `resets` or `resets_secondary`; the two outputs have different shapes ([Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson); [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)). A signal routed through both outputs still denotes one leaf instance. |
| Leaf clock | The clock assigned to the leaf by the top reset list ([top_earlgrey.hjson `resets.nodes`](../../../data/top_earlgrey.hjson)). A requirement that counts edges of a leaf clock after an event counts only the edges after that event; an edge at the same time as the event does not count. |
| POR root | The AON-domain `por_aon` root after power-on filtering and stretching. It is generated in the secondary partition and observed on `resets_secondary_o.rst_por_aon_n[DomainAonSel]`. It also supplies the power manager's slow reset ([Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson); [Earl Grey reset and clock connections](../../../data/top_earlgrey.hjson)). |
| Life cycle root, system root | The root of `rst_lc_n` or of `rst_sys_n` ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)) in one power domain; `lc_src` and `sys_src` in the reset list ([top_earlgrey.hjson `resets.nodes`](../../../data/top_earlgrey.hjson)). |
| Root of a leaf | The root that the reset list names as the leaf's parent ([top_earlgrey.hjson `resets.nodes`](../../../data/top_earlgrey.hjson)), in the leaf's power domain. |
| Power-on inputs | The two bits of `por_n` ([Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals): "There is one root reset signal for each core power domain."): the AON power-on input and the Main power-on input. The AON bit is interpreted as the `aon_pok` of [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree). |
| Power-on reset of a domain | The domain's `por_aon` bit at `resets_secondary`, generated in the secondary partition. The AON bit is the POR root. The Main bit is asserted while the POR root is asserted or the Main power-on input is 0. Its release latency after the Main input rises is not specified ([Clocking and Reset](../../design/README.md#clocking-and-reset); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)). |
| POR leaf, life cycle leaf, system leaf | A leaf reset whose root in the leaf table is POR, life cycle or system, and that has no software bit. The shadow leaves are life cycle leaves. |
| Software leaf `i`, leaf under software control | The leaf reset controlled by software bit `i`, in the power domain listed in the leaf table. Its root is the life cycle root; this document classifies it as a software leaf rather than a life cycle leaf. For example, bit 1 controls the Main-domain `spi_host0` leaf. |
| Check timeout | The interval allowed between a leaf reset assertion and the corresponding root or software request assertion: "A timeout period corresponding to the maximum synchronization delay is used to cover both waits." ([Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)). No specification gives its value, unit or clock. |
| Assertion without cause | A leaf reset assertion preceded by more than the check timeout with the leaf, root and software request released, and followed by more than the check timeout with the root and software request still released. |
| AON clock | The ungated 200 kHz clock on the secondary partition's `clk_aon_i`. The primary partition receives a gated copy on its own `clk_aon_i`, which may stop during deep sleep; the two ports are not independent clock sources ([Reset-manager partition and clock definitions](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Earl Grey reset and clock connections](../../../data/top_earlgrey.hjson)). |
| Bus clock and POR clock | The primary partition's `clk_i`, `clk_por_i` and `clk_io_div4_i`, all connected to the same io_div4 clock in Earl Grey. The primary partition forwards them to the secondary partition. They are synchronous copies of one source, not independent clocks; they may stop during deep sleep after reset sequencing ([Earl Grey reset and clock connections](../../../data/top_earlgrey.hjson); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)). |
| Life cycle request, system request | The power manager's request on `pwr` for the life cycle or system tree of one power domain ([Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals): "Power manager can request for specific domains of the lc/sys reset tree to assert."). |
| Software request of a leaf | The reset request asserted when the leaf's bit of `SW_RST_CTRL_N` is 0 ([`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)). |
| Shadowed leaf | A leaf that the reset list marks `shadowed: true`: `lc` and `lc_io_div4` (key `shadowed` of the reset manager configuration of the top). Each has a shadow leaf in each of its power domains. |
| MuBi4True, MuBi4False | The values 6 and 9 of a 4-bit multibit boolean ([prim_mubi_pkg.sv](../../../../ip/prim/rtl/prim_mubi_pkg.sv)). They come from the shared primitive package that both ends of a port use; no specification gives them. |
| Primary reset | The primary partition's `rst_ni`, connected to the Main-domain `lc_io_div4` leaf. It resets the software reset registers, the primary leaf consistency checks and the alert senders ([Earl Grey reset and clock connections](../../../data/top_earlgrey.hjson); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)). |
| Secondary state reset | The AON-domain `lc_io_div4` leaf, used inside the secondary partition to reset its leaf consistency checks and retained `ERR_CODE` state. It is distinct from the primary reset and from the unused `rst_aon_ni` interface reset ([Reset-manager partition and clock definitions](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Secondary state-reset wiring](../../../ip_autogen/rstmgr/rtl/rstmgr_part_secondary.sv); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)). |
| Scan mode on | `scanmode_i` is MuBi4True. |
| Scan select of a root | The control that selects `scan_rst_ni` instead of a root reset after scan-mode decoding. Each root has its own select. |
| Reset request | A life cycle request or a system request of the power manager on `pwr`. |
| Software write | A write request on `tl` that is neither an illegal request nor a failed request, and whose `a_mask` selects every byte lane made active by its address and size. Writes blocked by register locks still meet this definition. Requirements that name a software write do not apply to other writes. |
| Alert event | One full handshake of an alert on its differential pair ([Differential Alert Signaling](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#differential-alert-signaling): "Alerts are encoded differentially and signaled using a full handshake"). A fatal alert repeats it until reset ([Alerts per Module](../../../../../doc/contributing/hw/comportability/README.md#alerts-per-module)). |
| Illegal request, failed request | A request with an illegal opcode, address, size, mask or write type, or a request with an incorrect integrity code, respectively. The Registers and bus section gives the full definitions. |
| Leaf table | The Earl Grey leaf reset instances and their roots, clocks, power domains, generating partitions and software control bits. The top reset list and generated reset-manager configuration define these connections ([Earl Grey reset and clock connections](../../../data/top_earlgrey.hjson); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)). |
| `NumSwResets` | The number of software-controlled leaf resets, marked `sw: true` in the reset list. Earl Grey has 10 ([rstmgr.hjson `param_list` NumSwResets](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [top_earlgrey.hjson `resets.nodes`](../../../data/top_earlgrey.hjson)). |
| `PorStretchCount` | The count of the power-on stretcher: the number of consecutive cycles of the AON clock for which the AON power-on input must stay 1 before the POR root releases. The value is 32 ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree): "The count by default is 32."). |
| Filter stages | The stages of the filter that the AON power-on input passes through before the stretcher counts. The filter acts as a synchronizer, and its default is 3 stages ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree): "The filter acts as a synchronizer and is by default 3 stages."). The stretcher counts only while every stage is 1 ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)). |
| `SecMaxSyncDelay` | The maximum synchronization delay used in parent/child reset checks, measured in rising edges of the leaf clock ([rstmgr.hjson `param_list` SecMaxSyncDelay](../../../ip_autogen/rstmgr/data/rstmgr.hjson)). The value is 2 ([Hardware Interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md#hardware-interfaces)), and the top sets no other value. |
| `IndicationDelay` | The number of rising edges of an indication clock within which the reset-active indication becomes MuBi4False after its indicated reset releases. The specification does not define its value ([Integration Considerations](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#integration-considerations): "the skew between reset / clock state changes and the indication signals is bounded."). |
| Hardware reset request | A hardware-originated reset request, listed as "HW reset Request" in the reset summary, such as an `aon_timer` reset request or an `alert_handler` escalation request ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). |
| Directed software system reset request | A system reset requested through the `RESET_REQ` register, listed as "Directed SW system reset request" in the reset summary ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). |
| Non-debug-module reset request | A request from `rv_dm`, listed as "Ndm reset request" in the reset summary ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). The reset manager has no input from `rv_dm`: it sees the request only through the requests that the power manager raises on `pwr`. |
| Low power entry | Deep-sleep entry initiated by a wait-for-interrupt instruction, listed as "SW low power entry" in the reset summary ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)). |
| Contract C1 | A software request changes only on a rising edge of the primary bus clock or while the primary reset is asserted. The leaf software-reset proof assumes this rule; the top-level request-timing check must prove it. |
| `SecCheck` | The parameter that enables reset consistency checks when 1 and disables them when 0. Its Earl Grey value is 1 ([SecCheck parameter](../../../ip_autogen/rstmgr/data/rstmgr.hjson)). |
| Step | One tick of the proof's fast reference clock. A step need not contain a design-clock edge. Clock inputs may vary only within the relationships defined by the clock assumptions; coupled clocks are not independent inputs. |
| `ErrBound` | Eight rising edges of the applicable bus clock, chosen for each planned interval from an invalid state to its FSM error, from a local error to its retained status bit, and from a newly set status bit to the first alert handshake when the primary partition is operating and no handshake is in progress. Alert restart from an already retained bit is checked for eventual progress without this deadline. This is a verification bound, not a specified design latency. |
| Indicated reset | One of the 27 generated leaf resets or the two domain power-on roots in `por_aon`. These 29 resets each have a reset-active indication exported through the primary partition's `rst_en` interface. A routed reset copy is not another indicated reset ([Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)). |
| Indication clock | The clock used by an indicated reset's reset-active indication: its assigned leaf clock for a generated leaf, or the secondary AON clock for either domain's `por_aon` root ([Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)). |

### Leaf resets of Earl Grey

The [top reset list](../../../data/top_earlgrey.hjson) defines the roots, clocks and software control.
The [reset manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson) defines power domains and shadowing.
Each requirement applies only to the power domains listed for its leaf.
Each shadowed leaf also has a separate shadow leaf in each listed domain.

| Leaf | Root | Leaf clock | Power domain (generating partition) | Software bit |
|---|---|---|---|---|
| `por` | POR | main | Main (primary) | none |
| `por_io` | POR | io | Main (primary) | none |
| `por_io_div4` | POR | io_div4 | Aon (secondary), Main (primary) | none |
| `por_usb` | POR | usb | Main (primary) | none |
| `lc`, shadowed | life cycle | main | Main (primary) | none |
| `lc_aon` | life cycle | aon | Main (primary), Aon (secondary) | none |
| `lc_io` | life cycle | io | Main (primary) | none |
| `lc_io_div4`, shadowed | life cycle | io_div4 | Main (primary), Aon (secondary) | none |
| `lc_usb` | life cycle | usb | Main (primary) | none |
| `sys` | system | main | Main (primary) | none |
| `sys_io_div4` | system | io_div4 | Aon (secondary) | none |
| `spi_device` | life cycle | io_div4 | Main (primary) | 0 |
| `spi_host0` | life cycle | io | Main (primary) | 1 |
| `spi_host1` | life cycle | io | Main (primary) | 2 |
| `usb` | life cycle | usb | Main (primary) | 3 |
| `usb_aon` | life cycle | aon | Main (primary) | 4 |
| `i2c0` | life cycle | io_div4 | Main (primary) | 5 |
| `i2c1` | life cycle | io_div4 | Main (primary) | 6 |
| `i2c2` | life cycle | io_div4 | Main (primary) | 7 |
| `i3c0` | life cycle | io | Main (primary) | 8 |
| `i3c1` | life cycle | io | Main (primary) | 9 |

The table contains 27 generated leaf instances, including 3 shadow leaves. The two `por_aon` roots are additional reset outputs, generated in the secondary partition. The Main `lc_io_div4` leaf is generated in the primary partition and also routed through `resets_secondary` to the analog sensor top; its shadow remains a primary output. The routing does not change the leaf's Main-domain root. The 27 generated leaves and two domain power-on roots have 29 reset-active indications, all exported by the primary partition.

## Reset topology

The topology requirements describe the reset-tree cascade ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)). The cascade from the POR tree is in the requirements of the POR reset tree.

These requirements apply while scan mode is off. A reset is asserted when its value is 0.

The specification gives conflicting descriptions of the root of a software leaf. The cascade list ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)) gives a module reset two parents, the life cycle tree and the system tree. The description of the module reset ([Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)) and the reset list give a software leaf only the life cycle root.

The requirement on the system root follows [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology), so its check waits on whether a software leaf follows the system root as well as the life cycle root.

Testpoints: [`module_cascade`](../../../data/rstmgr_env_fpv_testplan.hjson#module_cascade) (V2, priority 2).

<a id="req_top_01"></a>

**REQ_TOP_01**

Every leaf under software control shall be asserted while the life cycle root of its power domain is asserted.

Sources: [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)

Checked by: `module_cascade`: *software leaf follows life cycle root*.
The check requires each software-controlled leaf to remain asserted whenever its domain's life cycle root is asserted, regardless of software writes or leaf clock edges. It detects both a delayed assertion and an incorrect software override of the root reset.

<a id="req_top_02"></a>

**REQ_TOP_02**

Every leaf under software control shall be asserted while the system root of its power domain is asserted.

Sources: [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology)

Checked by: `module_cascade`: *software leaf follows system root* (waits on a specification question).
When only the system root is asserted, this requirement requires the software-controlled leaves to assert. The configured life cycle parent and `REQ_LEAF_04` prohibit assertion caused by the system root alone. Until the specification resolves that conflict, this check is deferred and _leaf parent equals leaf table root_ excludes this combination for software-controlled leaves.

## Leaf reset safeguards

The shadow reset requirements apply to the leaves marked as shadowed in the leaf table and verify countermeasure `LEAF.RST.SHADOW` ([rstmgr.hjson `countermeasures` LEAF.RST.SHADOW](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).

These requirements apply while scan mode is off. A reset is asserted when its value is 0.

The primary partition is in Main and the secondary partition is in AON. Each leaf consistency checker uses the state reset of its generating partition; the leaf reset itself follows its configured root and software request. Error records use the secondary state reset; alert senders use the primary reset ([Reset-manager partition and clock definitions](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)).

A response through a checker or the error record requires its clock to run and its reset to remain released through the response interval. Alert and exported reset-indication checks observe the primary outputs only while the primary partition is powered. Retained error-state checks continue across primary reset and deep sleep.

The reset consistency requirements apply while `SecCheck` is 1. This condition does not apply to shadow resets or reset-active indications.

A delay measured in leaf clock edges assumes that the leaf clock runs. An assertion or release without a specified cycle count is required once the clocks it needs have run long enough.

The per-leaf consistency checks implement countermeasure `LEAF.RST.BKGN_CHK` ([rstmgr.hjson `countermeasures` LEAF.RST.BKGN_CHK](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).

Each consistency checker uses a sparse state encoding for countermeasure `LEAF.FSM.SPARSE` ([rstmgr.hjson `countermeasures` LEAF.FSM.SPARSE](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).

The reset-active indications report all 29 indicated resets to the alert handler: 27 generated leaves and the two domain power-on roots.

The specification says that every leaf reset has a consistency check ([Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)). The checks on the four leaf resets of `lc_io_div4` wait on whether a fault on one of them must raise the consistency error.

### Shadow resets

Testpoints: [`leaf_shadow`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_shadow) (V2S, priority 2).

<a id="req_shd_01"></a>

**REQ_SHD_01**

For every shadowed leaf, the reset manager shall drive a separate shadow leaf reset in each power domain of that leaf, with the same root and leaf clock as the leaf.

Sources: [Shadow Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#shadow-resets); [`countermeasures` LEAF.RST.SHADOW in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `leaf_shadow`: *shadow leaf wired as shadowed leaf*, *shadow fault leaves shadowed leaf released*, *shadowed fault leaves shadow leaf released*.
The wiring check compares all three shadow leaves with their configured life cycle root, leaf clock, domain, generating partition and output field. Earl Grey has one Main-domain `lc` shadow and AON/Main `lc_io_div4` shadows. Wiring alone does not establish independence: an output that copies its shadowed leaf must fail the separate fault-independence check.

<a id="req_shd_02a"></a>

**REQ_SHD_02a**

An assertion of a shadow leaf reset that its root did not cause shall not assert the leaf reset that it shadows.

Sources: [Shadow Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#shadow-resets); [`sec_cm_leaf_rst_shadow` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson)

Checked by: `leaf_shadow`: *shadow fault leaves shadowed leaf released*.
The proof frees the shadow leaf output so it can assert while the root remains released. The shadowed leaf must remain released in that case. Faults in logic shared by both leaves are excluded because the fault location covered by the countermeasure remains unspecified.

<a id="req_shd_02b"></a>

**REQ_SHD_02b**

An assertion of a shadowed leaf reset that its root did not cause shall not assert its shadow leaf reset.

Sources: [Shadow Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#shadow-resets)

Checked by: `leaf_shadow`: *shadowed fault leaves shadow leaf released*.
The proof frees the shadowed leaf output so it can assert while the root remains released. The shadow leaf must remain released in that case. Faults in logic shared by both leaves are excluded because the fault location covered by the countermeasure remains unspecified.

### Reset consistency checks

Testpoints: [`cnsty_fault`](../../../data/rstmgr_env_fpv_testplan.hjson#cnsty_fault) (V2S, priority 1), [`cnsty_no_false`](../../../data/rstmgr_env_fpv_testplan.hjson#cnsty_no_false) (V2S, priority 1), [`error_alert`](../../../data/rstmgr_env_fpv_testplan.hjson#error_alert) (V2S, priority 2), [`cnsty_fsm`](../../../data/rstmgr_env_fpv_testplan.hjson#cnsty_fsm) (V2S, priority 2).

<a id="req_cns_01"></a>

**REQ_CNS_01**

When a leaf reset asserts without cause, as the Terms define it, the reset manager shall set `ERR_CODE.RESET_CONSISTENCY_ERR`.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks); [`ERR_CODE.RESET_CONSISTENCY_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code)

Checked by: `cnsty_fault`: *assertion without cause gives consistency error* (waits on a specification question), *consistency error sets consistency error bit*, *every leaf output has its check* (waits on a specification question), *life cycle div4 leaves checked* (waits on a specification question), *fault after software resets detected* (waits on a specification question).
The error propagation check requires a consistency error to set `ERR_CODE.RESET_CONSISTENCY_ERR`. The detection checks remain blocked by the unspecified check timeout. Checking the four life cycle io_div4 outputs also requires a decision on whether faults on those outputs must raise the error. Detection after software resets additionally depends on when a stored software request must cease to count as a cause. Error propagation covers error sources from both partitions and observes their shared retained record in the secondary partition.

<a id="req_cns_02"></a>

**REQ_CNS_02**

The reset manager shall not set `ERR_CODE.RESET_CONSISTENCY_ERR` while every leaf reset is asserted whenever its root is asserted, and every assertion of every leaf reset follows its root or its software request.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)

Checked by: `cnsty_no_false`: *no consistency error from held requests*, *no consistency error from free requests* (waits on a specification question), *no consistency error bit without error*, *no consistency error for following leaf*, *checks watch their own leaf's causes*, *software writes give no consistency error* (waits on a specification question), *no consistency error from long holds*; `split_power`: *isolation adds no consistency or FSM error*.
For a leaf without a software reset bit, the per-leaf check requires no consistency error during a reset sequence, and the register check prevents the error bit from being set without an error. For a software-controlled leaf, verification depends on the permitted timing of software writes. Checks that constrain the request hold time do not establish the unrestricted requirement. The unrestricted-write check also awaits clarification of whether software may raise a fatal alert after locking the alert test. The split-power check additionally requires modeled isolation entry, exit and wake-up to leave a clear record unchanged when no corresponding fault occurs.

<a id="req_cns_03"></a>

**REQ_CNS_03**

While `ERR_CODE.RESET_CONSISTENCY_ERR` is 1 and the primary partition is powered with its reset released, the reset manager shall send the fatal alert `fatal_cnsty_fault`.

Sources: [`alert_list` fatal_cnsty_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [`sec_cm_leaf_rst_bkgn_chk` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `error_alert`: *consistency error bit sends its alert*, *consistency alert repeats within handshake pause* (waits on a specification question); `error_alert`: *retained error restarts its alert*.
The forward check requires a `fatal_cnsty_fault` handshake to start within `ErrBound` bus-clock edges after `ERR_CODE.RESET_CONSISTENCY_ERR` rises while the primary is operating and no handshake is in progress. A separate restart check requires eventual alert delivery after primary-reset release with the bit already set in the secondary partition; it does not apply a new deadline to that wake-up response. Repetition requires a running primary clock and a receiver that completes handshakes. The bounded repetition check still awaits a definition of handshake completion.

<a id="req_cns_04"></a>

**REQ_CNS_04**

Once `ERR_CODE.RESET_CONSISTENCY_ERR` is 1, it shall stay 1 until the secondary state reset asserts.

Sources: [Alert Hardware Implementation](../../../../../doc/contributing/hw/comportability/README.md#alert-hardware-implementation); [`ERR_CODE`](../../../ip_autogen/rstmgr/doc/registers.md#err_code); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `error_alert`: *consistency error bit is sticky*.
The check observes the retained `ERR_CODE.RESET_CONSISTENCY_ERR` state in the secondary partition and requires it to remain set at every proof step while the secondary state reset is released. A primary reset, a software write or deassertion of the originating error must not clear the record. The split-power check extends this observation across Main power-down and wake-up.

<a id="req_cns_05"></a>

**REQ_CNS_05**

When the state of a leaf reset's check takes a value that is not one of its valid states, the reset manager shall set `ERR_CODE.FSM_ERR`.

Sources: [`countermeasures` LEAF.FSM.SPARSE in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [`ERR_CODE.FSM_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code); [`sec_cm_leaf_fsm_sparse` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson)

Checked by: `cnsty_fsm`: *invalid check state gives FSM error* (waits on a specification question), *FSM error sets FSM error bit*.
The state-fault check frees the consistency checker's state and requires an FSM error for every invalid value held for at least one rising edge of `clk_i`. That check awaits the definition of the valid state encodings. The separate propagation check requires the FSM error to set `ERR_CODE.FSM_ERR`. Error propagation covers error sources from both partitions and observes their shared retained record in the secondary partition.

<a id="req_cns_06"></a>

**REQ_CNS_06**

While `ERR_CODE.FSM_ERR` is 1 and the primary partition is powered with its reset released, the reset manager shall send the fatal alert `fatal_fault`.

Sources: [`alert_list` fatal_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `error_alert`: *FSM error bit sends its alert*, *FSM alert repeats within handshake pause* (waits on a specification question); `error_alert`: *retained error restarts its alert*.
The forward check requires a `fatal_fault` handshake to start within `ErrBound` bus-clock edges after `ERR_CODE.FSM_ERR` rises while the primary is operating and no handshake is in progress. A separate restart check requires eventual alert delivery after primary-reset release with the bit already set in the secondary partition; it does not apply a new deadline to that wake-up response. Repetition requires a running primary clock and a receiver that completes handshakes. The bounded repetition check still awaits a definition of handshake completion.

<a id="req_cns_07"></a>

**REQ_CNS_07**

Once `ERR_CODE.FSM_ERR` is 1, it shall stay 1 until the secondary state reset asserts.

Sources: [Alert Hardware Implementation](../../../../../doc/contributing/hw/comportability/README.md#alert-hardware-implementation); [`ERR_CODE`](../../../ip_autogen/rstmgr/doc/registers.md#err_code); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `error_alert`: *FSM error bit is sticky*.
The check observes the retained `ERR_CODE.FSM_ERR` state in the secondary partition and requires it to remain set at every proof step while the secondary state reset is released. A primary reset, a software write or deassertion of the originating error must not clear the record. The split-power check extends this observation across Main power-down and wake-up.

<a id="req_cns_08"></a>

**REQ_CNS_08**

Once the reset manager sends a fatal alert because a bit of `ERR_CODE` is 1, it shall keep sending that alert while the primary partition remains powered and its reset remains released.

Sources: [Alerts per Module](../../../../../doc/contributing/hw/comportability/README.md#alerts-per-module); [Alert Hardware Implementation](../../../../../doc/contributing/hw/comportability/README.md#alert-hardware-implementation); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `error_alert`: *consistency error bit is sticky*, *consistency alert repeats within handshake pause* (waits on a specification question), *FSM error bit is sticky*, *FSM alert repeats within handshake pause* (waits on a specification question), *consistency error bit sends its alert*, *FSM error bit sends its alert*; `error_alert`: *integrity error record sends and repeats its alert*, `error_alert`: *retained error restarts its alert*.
Each fatal sender must repeat handshakes until the primary reset asserts or its power is removed. The error record has a different lifetime: it remains set until the secondary state reset asserts. The checks seed all three error causes separately, including `ERR_CODE.REG_INTG_ERR` through its error-source input; they do not verify integrity-code detection. After the primary wakes and leaves reset, the restart check requires each retained cause to resume alerting without a new error pulse. Repetition assumes a running primary clock and a receiver that completes handshakes; its pause bound remains unspecified.

<a id="req_cns_09"></a>

**REQ_CNS_09**

The reset manager shall not set `ERR_CODE.FSM_ERR` while the state of every leaf reset's check stays one of its valid states.

Sources: [`ERR_CODE.FSM_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code); [`countermeasures` LEAF.FSM.SPARSE in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)

Checked by: `cnsty_fsm`: *no FSM error from valid states* (waits on a specification question), *no FSM error without state fault*, *no FSM error bit without error*; `split_power`: *isolation adds no consistency or FSM error*.
With no injected state fault, _no FSM error without state fault_ requires no FSM error. A separate check allows an error only after an invalid state value when the state is free; that check awaits the definition of valid state encodings. The register check prevents `ERR_CODE.FSM_ERR` from being set without an FSM error. The split-power check additionally requires modeled isolation entry, exit and wake-up to leave a clear record unchanged when no corresponding fault occurs.

<a id="req_cns_10"></a>

**REQ_CNS_10**

When the root of a leaf reset asserts and the leaf reset stays released for longer than the check timeout, the reset manager shall set `ERR_CODE.RESET_CONSISTENCY_ERR`.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks); [`ERR_CODE.RESET_CONSISTENCY_ERR`](../../../ip_autogen/rstmgr/doc/registers.md#err_code)

Checked by: `cnsty_fault`: *unfollowed root gives consistency error* (waits on a specification question), *consistency error sets consistency error bit*, *every leaf output has its check* (waits on a specification question), *life cycle div4 leaves checked* (waits on a specification question).
The fault-injection check holds a leaf output released after its root asserts and requires a consistency error. A separate check requires that error to set `ERR_CODE.RESET_CONSISTENCY_ERR`. Detection and per-output connectivity checks await the check timeout. The four life cycle io_div4 outputs also require clarification of whether faults on them must raise the error. Error propagation covers error sources from both partitions and observes their shared retained record in the secondary partition.

### Reset indications for the alert handler

Testpoints: [`rst_en`](../../../data/rstmgr_env_fpv_testplan.hjson#rst_en) (V2, priority 2).

<a id="req_ind_01"></a>

**REQ_IND_01**

For each indicated reset, its reset-active indication shall be MuBi4True in every cycle in which that reset is asserted.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `rst_en`: *indication equals MuBi4True while reset asserted*, *reset drives its own indication field*.
The indication must equal MuBi4True whenever its corresponding reset is asserted, including assertions without a clock edge. The check covers all 29 indications at the powered primary output, including the two power-on roots generated in the secondary partition. The wiring check confirms the identity of each reset and the routing of secondary indications through the partition crossing.

<a id="req_ind_02a"></a>

**REQ_IND_02a**

After an indicated reset releases, its reset-active indication shall become MuBi4False within `IndicationDelay` rising edges of its indication clock.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler); [Integration Considerations](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#integration-considerations); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `rst_en`: *indication turns MuBi4False after reset release* (waits on a specification question), *reset drives its own indication field*.
The timing check counts rising edges of the indication clock after reset release and requires MuBi4False within `IndicationDelay` edges. Generated leaves use their assigned leaf clock; both power-on roots use the secondary AON clock. The latency remains unresolved until `IndicationDelay` is specified. The wiring check covers all 29 primary output fields and their sources, but does not establish the missing deadline.

<a id="req_ind_02b"></a>

**REQ_IND_02b**

While an indicated reset stays released, its reset-active indication shall stay MuBi4False once it has become MuBi4False.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `rst_en`: *indication stays MuBi4False while reset released*, *reset drives its own indication field*.
Once an indication becomes MuBi4False, the check requires it to remain MuBi4False until its indicated reset asserts again. This applies to all 27 leaf indications and both domain power-on indications, observed at the primary output while Main is powered. The wiring check verifies each field's source, including the secondary-to-primary crossing.

<a id="req_ind_03"></a>

**REQ_IND_03**

The reset-active indication of each indicated reset shall be MuBi4True or MuBi4False in every cycle.

Sources: [Reset Indications for Alert Handler](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-indications-for-alert-handler); [prim_mubi_pkg.sv](../../../../ip/prim/rtl/prim_mubi_pkg.sv); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `rst_en`: *indication is MuBi4True or MuBi4False*, *reset drives its own indication field*.
Every one of the 29 reset-active indications must have a valid MuBi4True or MuBi4False encoding while the primary output is observable, including the interval before `IndicationDelay` expires. The wiring check maps each field to its indicated reset. An intermediate invalid encoding violates this requirement even if the indication later reaches the correct value.

### State retained across deep sleep

Testpoints: [`split_power`](../../../data/rstmgr_env_fpv_testplan.hjson#split_power) (V2S, priority 1).

<a id="req_split_01"></a>

**REQ_SPLIT_01**

A reset of the primary partition, including a deep-sleep power-down, shall not clear any set bit of `ERR_CODE` while the secondary state reset remains released.

Sources: [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376); [`ERR_CODE`](../../../ip_autogen/rstmgr/doc/registers.md#err_code)

Checked by: `split_power`: *error record survives primary reset*, *error record survives deep sleep*.
The checks first set each error-record bit through its corresponding error input, then assert only the primary reset or exercise Main power-down, isolation and wake-up. They observe the secondary state throughout and compare the register readback after wake-up. No new error is needed to retain a set bit. This checks retention of `REG_INTG_ERR` as well as the two leaf-error bits; detection of a bus-integrity fault remains outside scope.

## Reset trees

The reset-tree requirements apply to both power-on inputs and every leaf reset.

These requirements apply while scan mode is off, for each leaf and power domain listed in the leaf table. A reset is asserted when its value is 0.

POR leaves now exist in both power domains. A Main-domain POR leaf can assert when the Main power-on input falls, even if the AON input remains 1. The leaf table identifies the required domain and generating partition ([Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)).

Leaf-output checks observe the generating partition while it is powered. The split-power checks separately model Main power-down, isolation and wake-up; they continue to observe the retained secondary state and AON leaf outputs.

A delay measured in leaf clock edges assumes that the leaf clock runs. An assertion or release without a specified cycle count is required once the clocks it needs have run long enough.

The software reset index `i` ranges from 0 to `NumSwResets` - 1.

The specification gives conflicting descriptions of which tree a non-debug-module reset request asserts outside the states PROD and PROD_END. The table of reset requests ([Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)) gives the life cycle tree, and the note below it ([Reset Information](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-information)) gives the system tree.

The requirements on a non-debug-module reset request follow [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary), so their checks wait on which tree such a request asserts.

The specification gives conflicting descriptions of which blocks software can reset. [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets) and [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology) name `spi_device`, `usbdev`, `spi_host` and `i2c`, and the reset list also marks `i3c0` and `i3c1` ([top_earlgrey.hjson `resets.nodes`](../../../data/top_earlgrey.hjson)).

The requirements follow the reset list, because the specification says that the system decides how many leaf resets there are ([Output Leaf Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#output-leaf-resets)).

### POR reset tree

Testpoints: [`por_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#por_assert) (V1, priority 1), [`por_release`](../../../data/rstmgr_env_fpv_testplan.hjson#por_release) (V1, priority 1), [`por_main`](../../../data/rstmgr_env_fpv_testplan.hjson#por_main) (V2, priority 2).

<a id="req_por_01"></a>

**REQ_POR_01**

While the AON power-on input is 0, every leaf reset in every power domain shall be asserted, without waiting for a clock edge.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Clocking and Reset](../../design/README.md#clocking-and-reset)

Checked by: `por_assert`: *AON input 0 asserts POR root*; `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The checks require the POR root, the Main domain's power-on reset and both roots in each domain to be asserted whenever the AON power-on input is 0, without waiting for a clock edge. The leaf checks then require each leaf to be asserted with its root. Together, these checks detect an omitted reset or a clock-dependent assertion anywhere along the reset path.

<a id="req_por_02"></a>

**REQ_POR_02**

No leaf reset shall release before the AON power-on input has been 1 for `PorStretchCount` consecutive cycles of the AON clock.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [`reset_stretcher` in rstmgr_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson)

Checked by: `por_release`: *POR root holds for stretch count*, *POR release counts the filter stages* (waits on a specification question); `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The stretch check prohibits POR root release before `PorStretchCount` consecutive AON clock edges have elapsed since the input last returned to 1. Downstream roots and leaves must remain asserted while their parents are asserted. Whether the earliest release must also include the filter stages remains a specification question.

<a id="req_por_03a"></a>

**REQ_POR_03a**

A 0 of any length on the AON power-on input, at any time, shall assert every leaf reset again.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Clocking and Reset](../../design/README.md#clocking-and-reset)

Checked by: `por_assert`: *AON input 0 asserts POR root*, *POR leaves assert despite stuck select* (waits on a specification question); `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The checks require every root to reassert even when the AON input is 0 for less than one AON clock period. Filtering out that interval would violate the requirement. Fault injection at a root's scan select remains blocked by the question of whether the scan countermeasure covers a stuck select.

<a id="req_por_03b"></a>

**REQ_POR_03b**

After a 0 of any length on the AON power-on input, no leaf reset shall release before the input has stayed 1 for `PorStretchCount` consecutive cycles of the AON clock after that 0.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)

Checked by: `por_release`: *POR root holds for stretch count*, *POR release counts the filter stages* (waits on a specification question); `por_main`: *Main power-on reset follows POR root*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The stretch interval restarts after every interval with the AON input at 0, including one entirely between AON clock edges. A design that continues counting through that interval could release early and fail the check. Whether the release bound must also include the filter stages remains unspecified.

<a id="req_por_04"></a>

**REQ_POR_04**

Once the AON power-on input stays 1, a POR leaf shall release provided the power-on input of its own domain also stays 1.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `por_release`: *POR root eventually releases*; `leaf_release`: *leaf releases within the sync delay*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*; `por_main`: *Main power-on reset eventually releases*.
With the AON input held at 1 and the secondary AON clock running, the POR root must eventually release. A Main-domain POR leaf additionally depends on the Main power-on reset releasing; the release rule after the Main input rises remains unresolved under `REQ_POR_06`. Once the domain root releases, the leaf must release within `SecMaxSyncDelay` rising edges of its own clock. The AON-root and leaf results alone do not close the Main power-on release gap.

<a id="req_por_05"></a>

**REQ_POR_05**

While the Main power-on input is 0, every leaf reset of the Main domain shall be asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Clocking and Reset](../../design/README.md#clocking-and-reset)

Checked by: `por_main`: *Main input 0 asserts power-on reset*; `root_assert`: *power-on reset asserts both roots*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
Whenever the Main power-on input is 0, the checks require the Main domain's power-on reset and both of its roots to be asserted. Every Main-domain leaf has one of those roots and must remain asserted with it.

<a id="req_por_06"></a>

**REQ_POR_06**

Once the Main power-on input stays 1 and the POR root has released, the Main power-on input shall no longer hold any leaf reset of the Main domain asserted. (*Specification gap*)

Basis: proposed behavior; the specification does not state this rule.
Related documentation: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `por_main`: *Main power-on reset eventually releases*, *Main power-on reset releases after input* (waits on a specification question).
When the Main input remains 1 throughout the run, the first check requires the Main domain's power-on reset to release after the POR root. This excludes a domain that remains in reset indefinitely. The separate case in which the Main input returns from 0 to 1 awaits a specified release rule.

<a id="req_por_07"></a>

**REQ_POR_07**

A POR leaf shall not assert while the AON power-on input and the power-on input of its own domain both stay 1.

Sources: [POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree); [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `por_assert`: *only AON input asserts POR root*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `por_main`: *only inputs assert Main power-on reset*.
The root check excludes a new AON POR-root assertion while the AON input stays 1. For Main-domain POR leaves, the Main power-on reset may also assert when the Main input falls. The Main-root check permits only these power-on causes, and the leaf checks require the configured domain root. Power-manager life cycle and system requests must not assert a POR leaf.

### Life cycle reset tree

Testpoints: [`root_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#root_assert) (V1, priority 1), [`root_release`](../../../data/rstmgr_env_fpv_testplan.hjson#root_release) (V1, priority 1), [`root_report`](../../../data/rstmgr_env_fpv_testplan.hjson#root_report) (V2, priority 2).

<a id="req_lc_01a"></a>

**REQ_LC_01a**

Once the power manager raises the life cycle request of a power domain, every life cycle leaf of that domain shall assert. (*Unspecified timing*: the delay from the request to the assertion of the leaves)

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Life Cycle Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#life-cycle-reset-tree).
No specification states the delay from the request to the assertion of the leaves.

Checked by: `root_assert`: *life cycle request asserts its root*, *requested leaves assert despite stuck select* (waits on a specification question); `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *life cycle root is reported*.
With the domain's life cycle request held asserted and the io_div4 clock inputs running, the root check requires its life cycle root to assert. Each life cycle leaf must be asserted with that root. Fault injection at a stuck scan select awaits clarification of the scan countermeasure's scope.

<a id="req_lc_01b"></a>

**REQ_LC_01b**

While the power manager keeps the life cycle request of a power domain raised, every life cycle leaf of that domain shall stay asserted once it has asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)

Checked by: `root_assert`: *life cycle root holds while requested*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
Once asserted, the life cycle root must remain asserted while its domain's request remains raised. Each life cycle leaf must remain asserted with that root, so neither a premature root release nor a premature leaf release is permitted.

<a id="req_lc_02"></a>

**REQ_LC_02**

A life cycle leaf of a power domain shall not assert while the power-on reset of that domain stays released, unless the power manager has raised the life cycle request of that domain since the leaf last released.

Sources: [Life Cycle Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#life-cycle-reset-tree)

Checked by: `root_assert`: *unrequested life cycle root stays released*, *root upset asserts no leaf* (waits on a specification question); `por_main`: *only inputs assert Main power-on reset*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The root check prohibits life cycle-root assertion while the domain's power-on reset is released and no life cycle request has occurred since the root last released. Each life cycle leaf may assert only with its root. Fault injection at a root awaits clarification of whether the consistency countermeasure covers that fault.

<a id="req_lc_03"></a>

**REQ_LC_03**

When the power manager clears the life cycle request of a power domain and keeps it cleared, while the power-on reset of that domain stays released, every life cycle leaf of that domain shall release.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Fast Clock Domain FSM](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md#fast-clock-domain-fsm)

Checked by: `root_release`: *life cycle root eventually releases*; `leaf_release`: *leaf releases within the sync delay*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*.
With the request held cleared, the domain's power-on reset released and the io_div4 clock inputs running, the life cycle root must eventually release. Its leaves have no software requests, so each must then release within `SecMaxSyncDelay` rising edges of its own clock.

<a id="req_lc_04"></a>

**REQ_LC_04**

The reset manager shall report to the power manager on `pwr`, for each power domain, whether the life cycle root of that domain is asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Fast Clock Domain FSM](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md#fast-clock-domain-fsm); [Reset-manager DV checks](../../../ip_autogen/rstmgr/dv/README.md); [Power-manager reset response type](../../../ip_autogen/pwrmgr/rtl/pwrmgr_pkg.sv)

Checked by: `root_report`: *life cycle root is reported*.
The interface wiring check compares every domain bit of the life cycle root report with the corresponding root in the secondary partition. The DV description identifies these root-source outputs, and the power-manager interface type defines their fields. This is a check of the reported signal identity; it does not impose an additional clocked reporting latency.

### System reset tree

Testpoints: [`root_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#root_assert) (V1, priority 1), [`root_release`](../../../data/rstmgr_env_fpv_testplan.hjson#root_release) (V1, priority 1), [`root_report`](../../../data/rstmgr_env_fpv_testplan.hjson#root_report) (V2, priority 2).

<a id="req_sys_01a"></a>

**REQ_SYS_01a**

Once the power manager raises the system request of a power domain, every system leaf of that domain shall assert. (*Unspecified timing*: the delay from the request to the assertion of the leaves)

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals).
No specification states the delay from the request to the assertion of the leaves.

Checked by: `root_assert`: *system request asserts system root*, *requested leaves assert despite stuck select* (waits on a specification question); `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *system root is reported*.
With the domain's system request held asserted and the io_div4 clock inputs running, the root check requires its system root to assert. Each system leaf must be asserted with that root. Fault injection at a stuck scan select awaits clarification of the scan countermeasure's scope.

<a id="req_sys_01b"></a>

**REQ_SYS_01b**

While the power manager keeps the system request of a power domain raised, every system leaf of that domain shall stay asserted once it has asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)

Checked by: `root_assert`: *system root holds while requested*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
Once asserted, the system root must remain asserted while its domain's request remains raised. Each system leaf must remain asserted with that root, so neither a premature root release nor a premature leaf release is permitted.

<a id="req_sys_02"></a>

**REQ_SYS_02**

A system leaf of a power domain shall not assert while the power-on reset of that domain stays released, unless the power manager has raised the system request of that domain since the leaf last released.

Sources: [Reset Topology](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-topology); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree); [Life Cycle Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#life-cycle-reset-tree)

Checked by: `root_assert`: *unrequested system root stays released*, *root upset asserts no leaf* (waits on a specification question); `por_main`: *only inputs assert Main power-on reset*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The root check prohibits system-root assertion while the domain's power-on reset is released and no system request has occurred since the root last released. Each system leaf may assert only with its root. Fault injection at a root awaits clarification of whether the consistency countermeasure covers that fault.

<a id="req_sys_03"></a>

**REQ_SYS_03**

When the power manager clears the system request of a power domain and keeps it cleared, while the power-on reset of that domain stays released, every system leaf of that domain shall release.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals)

Checked by: `root_release`: *system root eventually releases*; `leaf_release`: *leaf releases within the sync delay*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*.
With the request held cleared, the domain's power-on reset released and the io_div4 clock inputs running, the system root must eventually release. Its leaves have no software requests, so each must then release within `SecMaxSyncDelay` rising edges of its own clock.

<a id="req_sys_04"></a>

**REQ_SYS_04**

The reset manager shall report to the power manager on `pwr`, for each power domain, whether the system root of that domain is asserted.

Sources: [Inter-Module Signals](../../../ip_autogen/rstmgr/doc/interfaces.md#inter-module-signals); [Reset-manager DV checks](../../../ip_autogen/rstmgr/dv/README.md); [Power-manager reset response type](../../../ip_autogen/pwrmgr/rtl/pwrmgr_pkg.sv)

Checked by: `root_report`: *system root is reported*.
The interface wiring check compares every domain bit of the system root report with the corresponding root in the secondary partition. The DV description identifies these root-source outputs, and the power-manager interface type defines their fields. This is a check of the reported signal identity; it does not impose an additional clocked reporting latency.

### Output leaf resets

Testpoints: [`leaf_assert`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_assert) (V1, priority 1), [`leaf_release`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_release) (V1, priority 1).

<a id="req_leaf_01"></a>

**REQ_LEAF_01**

A leaf reset shall be asserted while its root is asserted in the leaf's power domain, without waiting for an edge of its leaf clock.

Sources: [Output Leaf Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#output-leaf-resets); [Details and rationale for asynchronous active low reset strategy](../../../../../doc/contributing/hw/comportability/README.md#details-and-rationale-for-asynchronous-active-low-reset-strategy); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The leaf check requires the output to be asserted whenever its parent input is asserted, including steps without a leaf-clock edge. Wiring checks compare the parent with the configured root, domain and generating partition, and the output with its field in `resets` or `resets_secondary`. The same checks apply to shadow leaves. Routing a leaf through both partition outputs does not create a second generator.

<a id="req_leaf_02"></a>

**REQ_LEAF_02**

A leaf reset shall release no earlier than the first rising edge of its leaf clock after its root releases.

Sources: [Details and rationale for asynchronous active low reset strategy](../../../../../doc/contributing/hw/comportability/README.md#details-and-rationale-for-asynchronous-active-low-reset-strategy)

Checked by: `leaf_release`: *leaf release waits for clock edge*, *leaf clock equals leaf table clock*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The release check permits deassertion only on a rising leaf clock edge after the step in which the root releases. It rejects both simultaneous root and leaf release and release without a leaf clock edge. Wiring checks confirm that the observed clock is the configured leaf clock.

<a id="req_leaf_03"></a>

**REQ_LEAF_03**

A leaf reset shall release within `SecMaxSyncDelay` rising edges of its leaf clock after its root releases, while its software request, if it has one, stays released.

Sources: [Output Leaf Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#output-leaf-resets); [Hardware Interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md#hardware-interfaces)

Checked by: `leaf_release`: *leaf releases within the sync delay*, *leaf clock equals leaf table clock*; `leaf_assert`: *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The check counts rising leaf clock edges after the root and software request have both released. The leaf must be released by the end of `SecMaxSyncDelay` edges; remaining asserted beyond that bound violates the requirement.

<a id="req_leaf_04"></a>

**REQ_LEAF_04**

A leaf reset shall not assert while its root stays released and its software request, if it has one, has stayed released for at least `SecMaxSyncDelay` rising edges of its leaf clock.

Sources: [Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)

Checked by: `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `leaf_shadow`: *shadow leaf wired as shadowed leaf*.
The leaf may assert only while its parent input is asserted or a software request is recent. A recent request is asserted now, or has been released for fewer than `SecMaxSyncDelay` rising leaf clock edges. The wiring check excludes software-controlled leaves when only the system root is asserted, pending resolution of whether that root must reset them.

### Power domains and reset trees

Testpoints: [`power_domains`](../../../data/rstmgr_env_fpv_testplan.hjson#power_domains) (V2, priority 2).

<a id="req_pd_01"></a>

**REQ_PD_01**

While the power manager raises both the life cycle and the system requests of the Main domain, every life cycle, system and software-controlled leaf reset of the Main domain shall be asserted. (*Unspecified timing*: the delay from the requests to the assertion of the leaves)

Sources: [Power Domains and Reset Trees](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#power-domains-and-reset-trees).; [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)
No specification states the delay from the requests to the assertion of the leaves.

Checked by: `root_assert`: *life cycle request asserts its root*, *life cycle root holds while requested*, *system request asserts system root*, *system root holds while requested*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The root checks assert the Main life cycle and system roots in response to their requests, and the leaf checks propagate those roots to the configured Main leaves, including software-controlled leaves. Main-domain POR leaves are excluded because these requests do not assert their power-on parent; they assert when a power-on input falls.

<a id="req_pd_02"></a>

**REQ_PD_02**

A reset of the Main domain alone shall not assert any leaf reset of the AON domain.
A reset of the Main domain alone is the Main power-on input at 0, or requests on `pwr` for the Main domain only.

Sources: [Power Domains and Reset Trees](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#power-domains-and-reset-trees); [Clocking and Reset](../../design/README.md#clocking-and-reset); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `por_assert`: *only AON input asserts POR root*; `root_assert`: *unrequested life cycle root stays released*, *unrequested system root stays released*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `split_power`: *Main power cycle leaves AON resets released*.
Every AON leaf is generated in the secondary partition from an AON-domain root and has no software request. The root checks exclude AON assertions caused solely by the Main power-on input or a request for Main. The split-power task observes these AON outputs during Main power-down and wake-up, with AON roots released and the documented isolation model applied.

### Software controlled resets

Testpoints: [`leaf_sw_rst`](../../../data/rstmgr_env_fpv_testplan.hjson#leaf_sw_rst) (V2, priority 2), [`sw_rst_lock`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_lock) (V2S, priority 2), [`sw_rst_ctrl`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_ctrl) (V2, priority 2), [`sw_rst_blocks`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_blocks) (V2, priority 2).

<a id="req_sw_01a"></a>

**REQ_SW_01a**

Once bit `i` of `SW_RST_CTRL_N` has been 0 for `SecMaxSyncDelay` rising edges of the leaf clock of software leaf `i`, that leaf shall be asserted.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [`sw_rst` in rstmgr_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson)

Checked by: `leaf_sw_rst`: *software request asserts its leaf*, *software bit drives only its leaf*, *request changes only on register clock*; `leaf_release`: *leaf clock equals leaf table clock*; `leaf_assert`: *leaf drives its own output bit*.
The leaf check requires assertion once the software request has remained asserted for `SecMaxSyncDelay` rising leaf clock edges. Wiring checks confirm the request's connection to bit `i` of `SW_RST_CTRL_N` and the configured leaf clock. The leaf proof assumes the software-request timing contract C1, which the top-level _request changes only on register clock_ check must prove.

<a id="req_sw_01b"></a>

**REQ_SW_01b**

Once software leaf `i` is asserted while bit `i` of `SW_RST_CTRL_N` is 0, it shall stay asserted while the bit stays 0.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)

Checked by: `leaf_sw_rst`: *leaf held while software request holds*, *software bit drives only its leaf*, *request changes only on register clock*.
Once both the leaf and its software request are asserted, the leaf must remain asserted until the request releases. The leaf proof assumes the software-request timing contract C1, which _request changes only on register clock_ must prove at the top level.

<a id="req_sw_02"></a>

**REQ_SW_02**

When bit `i` of `SW_RST_CTRL_N` returns to 1 while the root of software leaf `i` is released, that leaf shall release within `SecMaxSyncDelay` rising edges of its leaf clock.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)

Checked by: `leaf_sw_rst`: *software leaf releases within sync delay*, *software bit drives only its leaf*, *request changes only on register clock*; `leaf_release`: *leaf clock equals leaf table clock*; `leaf_assert`: *leaf parent equals leaf table root*.
With the root released, the check counts rising leaf clock edges after the software request releases. The leaf must release within `SecMaxSyncDelay` edges. The leaf proof assumes the software-request timing contract C1, which _request changes only on register clock_ must prove at the top level.

<a id="req_sw_03"></a>

**REQ_SW_03**

Bit `i` of `SW_RST_CTRL_N` shall assert no leaf reset other than software leaf `i`.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [`sw_rst_cg` in rstmgr_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson)

Checked by: `leaf_sw_rst`: *software bit drives only its leaf*; `leaf_assert`: *leaf assertion needs root or request*.
The wiring check requires bit `i` to control only its assigned leaf, and the leaf check allows assertion only from that leaf's own root or software request. An unintended reset of another leaf violates at least one of these checks.

<a id="req_sw_04a"></a>

**REQ_SW_04a**

The leaves under software control shall be the `NumSwResets` leaves that the reset list marks `sw: true` (the leaf table).

Sources: [`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson); [`param_list` NumSwResets in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: `leaf_sw_rst`: *software bit drives only its leaf*.
The wiring check compares every leaf's software-request connection with the leaf table. Each of the ten software-controlled leaves must receive its assigned bit; all other leaves must have no software request. A missing or unexpected connection violates the check.

<a id="req_sw_04b"></a>

**REQ_SW_04b**

Bit `i` of `SW_RST_CTRL_N` shall control the `i`-th leaf that the reset list marks `sw: true`, in the list's order (the leaf table).

Sources: [`resets.nodes` in top_earlgrey.hjson](../../../data/top_earlgrey.hjson); [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n)

Checked by: `leaf_sw_rst`: *software bit drives only its leaf*.
The wiring check compares the connection of bit `i` with the `i`-th software-controlled leaf in reset-list order. Swapping two software reset bits therefore violates the check.

<a id="req_sw_05"></a>

**REQ_SW_05**

A software write to bit `i` of `SW_RST_CTRL_N` shall leave the bit unchanged while bit `i` of `SW_RST_REGWEN` is 0.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_lock`: *locked software bit keeps its value*, *locked bit keeps value after upset* (waits on a specification question).
While a lock bit is 0, the corresponding control bit must retain its value across every software write. A separate fault-injection check awaits clarification of whether the lock must resist a single upset.

<a id="req_sw_06"></a>

**REQ_SW_06**

A software write to bit `i` of `SW_RST_CTRL_N` shall set the bit to the written value while bit `i` of `SW_RST_REGWEN` is 1.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen)

Checked by: `sw_rst_ctrl`: *unlocked software bit takes written value*.
The check compares the stored control bit with the corresponding write-data bit recorded by the testbench. An unlocked bit that retains its old value or captures a different bit violates the check.

<a id="req_sw_07a"></a>

**REQ_SW_07a**

A software write of 0 to bit `i` of `SW_RST_REGWEN` shall clear the bit.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_lock`: *write of 0 clears lock bit*.
After a software write with 0 in the selected position, the corresponding lock bit must be 0. This checks that software can disable further writes to the control bit.

<a id="req_sw_07b"></a>

**REQ_SW_07b**

A software write of 1 to bit `i` of `SW_RST_REGWEN` shall leave the bit unchanged.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_lock`: *lock bit changes only by clearing*.
A software write of 1 must leave the lock bit unchanged. In particular, it must not set a cleared lock bit and re-enable writes to the control bit.

<a id="req_sw_08"></a>

**REQ_SW_08**

Bit `i` of `SW_RST_REGWEN` shall lock no bit of `SW_RST_CTRL_N` other than bit `i`.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)

Checked by: `sw_rst_ctrl`: *unlocked software bit takes written value*.
The write check for bit `i` applies regardless of the values of the other lock bits. If clearing another lock bit incorrectly prevents this write, the control bit will differ from the expected write value.

<a id="req_sw_09"></a>

**REQ_SW_09**

After the primary reset, every bit of `SW_RST_CTRL_N` shall be 1.

Sources: [`SW_RST_CTRL_N.VAL`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Register Reinitialization](../../../../../util/reggen/README.md#register-reinitialization); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `sw_rst_ctrl`: *software bit equals 1 after reset*.
The check compares every control bit with 1 in the first step after the primary reset. A bit that instead resets to 0 would request a software reset of its leaf and violate the check. The same reset value is required after a deep-sleep power-down; software must reprogram any non-default control value after wake-up.

<a id="req_sw_10"></a>

**REQ_SW_10**

After the primary reset, every bit of `SW_RST_REGWEN` shall be 1.

Sources: [`SW_RST_REGWEN.EN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Register Reinitialization](../../../../../util/reggen/README.md#register-reinitialization); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `sw_rst_lock`: *lock bit equals 1 after reset*.
The check compares every lock bit with 1 in the first step after the primary reset. A cleared bit would incorrectly prevent software from writing the corresponding control bit. The same reset value is required after a deep-sleep power-down; a lock set before sleep is not retained in the primary partition.

<a id="req_sw_11a"></a>

**REQ_SW_11a**

No hardware event other than the primary reset shall change `SW_RST_CTRL_N`.

Sources: [`SW_RST_CTRL_N`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Type RW](../../../../../util/reggen/README.md#type-rw); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `sw_rst_ctrl`: *software bit changes only on write*.
While the primary partition is powered and its reset is released, a control bit may change only at an edge that accepts a software write. A root or power-manager request can change it only by asserting the primary reset; it must not update the register directly.

<a id="req_sw_11b"></a>

**REQ_SW_11b**

No hardware event other than the primary reset shall change `SW_RST_REGWEN`.

Sources: [`SW_RST_REGWEN`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_regwen); [Type RW](../../../../../util/reggen/README.md#type-rw); [Reset-manager partitioning and deep-sleep behavior](https://github.com/lowRISC/opentitan/pull/32376)

Checked by: `sw_rst_lock`: *lock bit changes only by clearing*.
While the primary partition is powered and its reset is released, a lock bit may change only at an edge that accepts a software write of 0. The primary reset restores the bit to 1, including after deep sleep.

<a id="req_sw_12a"></a>

**REQ_SW_12a**

A block that the top makes software resettable shall have no configuration register lockdown.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The reset manager's ports do not expose the configuration registers of the blocks it resets. The top-level owners must therefore review each of the ten software-resettable blocks for configuration register lockdown.

<a id="req_sw_12b"></a>

**REQ_SW_12b**

A block that the top makes software resettable shall not operate on secret data (keys), unless a software reset makes that data unusable until an initialization routine runs.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The top-level owners must review each of the ten software-resettable blocks for secret data. If a block operates on keys, the review must establish that software reset makes those keys unusable until an initialization routine runs.

<a id="req_sw_12c"></a>

**REQ_SW_12c**

A block that the top makes software resettable shall not alter software's perception of time or its general control flow, as a timer or an interrupt aggregator can.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The top-level owners must review each of the ten software-resettable blocks to establish that none can alter software's perception of time or its general control flow, as a timer or interrupt aggregator can.

<a id="req_sw_12d"></a>

**REQ_SW_12d**

A block that the top makes software resettable shall contain no sensor function for security.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The top-level owners must review each of the ten software-resettable blocks to establish that none contains a security sensor function.

<a id="req_sw_12e"></a>

**REQ_SW_12e**

A block that the top makes software resettable shall not control life cycle or a related function.

Sources: [Software Controlled Resets](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#software-controlled-resets)

Checked by: Reviews of the top.
The top-level owners must review each of the ten software-resettable blocks to establish that none controls life cycle or a related function.

<a id="req_sw_13"></a>

**REQ_SW_13**

When bit `i` of `SW_RST_CTRL_N` returns to 1, software leaf `i` shall release no earlier than the first rising edge of its leaf clock after the write.

Sources: [Details and rationale for asynchronous active low reset strategy](../../../../../doc/contributing/hw/comportability/README.md#details-and-rationale-for-asynchronous-active-low-reset-strategy)

Checked by: `leaf_sw_rst`: *software release waits for clock edge*, *software bit drives only its leaf*, *request changes only on register clock*; `leaf_release`: *leaf clock equals leaf table clock*.
The release check permits deassertion only at a rising leaf clock edge in a step after the software request releases. It rejects release in the write's step or without a leaf clock edge. The leaf proof assumes timing contract C1, which _request changes only on register clock_ must prove at the top level.

### Summary of reset requests

Testpoints: [`reset_requests`](../../../data/rstmgr_env_fpv_testplan.hjson#reset_requests) (V2, priority 2).

<a id="req_sum_01"></a>

**REQ_SUM_01**

A hardware reset request or a directed software system reset request shall assert the life cycle, system and software controlled leaves in all power domains.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)

Checked by: `root_assert`: *life cycle request asserts its root*, *system request asserts system root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *life cycle root is reported*, *system root is reported*.
For these reset types, the power-manager premise requires life cycle and system requests for every power domain. The root checks then require both trees to assert, and the leaf checks require each leaf to follow its configured root. Completion remains blocked by the unspecified reset report: the premise requires the power manager to hold its request until the corresponding root is reported asserted.

<a id="req_sum_02"></a>

**REQ_SUM_02**

When the power manager reports a non-debug-module reset request on `pwr` and raises the life cycle and system requests of every power domain, every life cycle, system and software leaf of every power domain shall assert.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree)

Checked by: `root_assert`: *life cycle request asserts its root*, *system request asserts system root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
With both requests raised in every power domain, the root checks require the life cycle and system roots to assert. The leaf checks then require all life cycle, system and software-controlled leaves to assert with their roots. The requirement remains open pending clarification of which reset tree a non-debug-module request must assert.

<a id="req_sum_03a"></a>

**REQ_SUM_03a**

When the power manager reports a non-debug-module reset request on `pwr` and raises the life cycle requests of every power domain without a system request, every life cycle and software leaf of every power domain shall assert.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree)

Checked by: `root_assert`: *life cycle request asserts its root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
The root checks require each requested life cycle root to assert. The leaf checks then require its life cycle and software-controlled leaves to assert. The requirement remains open pending clarification of which reset tree a non-debug-module request must assert.

<a id="req_sum_03b"></a>

**REQ_SUM_03b**

When the power manager reports a non-debug-module reset request on `pwr` and raises the life cycle requests of every power domain without a system request, no system leaf shall assert while the power-on reset of its power domain stays released.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [System Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#system-reset-tree)

Checked by: `root_assert`: *unrequested system root stays released*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*.
With no system request and the domain's power-on reset released, the root check prohibits system-root assertion. System leaves have no software request and may assert only with their roots. Completion awaits clarification of the tree selected by a non-debug-module request and, for Main, the power-on reset release rule.

<a id="req_sum_04a"></a>

**REQ_SUM_04a**

A low power entry that powers the Main domain down shall assert the life cycle, system and software leaves of the Main domain.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary)

Checked by: `root_assert`: *life cycle request asserts its root*, *system request asserts system root*; `module_cascade`: *software leaf follows life cycle root*; `leaf_assert`: *leaf asserted while root asserted*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `root_report`: *life cycle root is reported*, *system root is reported*.
The power-manager premise requires both Main-domain reset requests during deep-sleep entry. Root and leaf checks then require all Main-domain leaves to assert with their roots. Completion remains blocked by the unspecified reset report: the premise requires the power manager to hold its request until the corresponding root is reported asserted.

<a id="req_sum_04b"></a>

**REQ_SUM_04b**

A low power entry that powers the Main domain down shall not assert any leaf reset of the AON domain while the power-on reset of the AON domain stays released.

Sources: [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); [Earl Grey reset-manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson)

Checked by: `por_assert`: *only AON input asserts POR root*; `root_assert`: *unrequested life cycle root stays released*, *unrequested system root stays released*; `leaf_assert`: *leaf assertion needs root or request*, *leaf parent equals leaf table root*, *leaf drives its own output bit*; `split_power`: *Main power cycle leaves AON resets released*.
The power-manager premise requires no AON-domain request during low-power entry. With the AON power-on reset released, the AON roots and their secondary-partition leaf outputs must remain released. The split-power task exercises this condition while Main powers down, its crossings are isolated, and it later wakes.

## Scan mode

The scan requirements apply to `scanmode_i` and `scan_rst_ni` and address countermeasure `SCAN.INTERSIG.MUBI` ([rstmgr.hjson `countermeasures` SCAN.INTERSIG.MUBI](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).

The keys `scan` and `scan_reset` of the register description give the reset manager these inputs ([Configuration and Register Definition File Format](../../../../../util/reggen/README.md#configuration-and-register-definition-file-format)).

The scan inputs enter the secondary partition and reach the primary partition through `intraip_s2p`. Scan checks cover both output structures with both partitions powered ([Reset-manager partition and clock definitions](../../../ip_autogen/rstmgr/data/rstmgr.hjson)).

Testpoints: [`scan_mubi`](../../../data/rstmgr_env_fpv_testplan.hjson#scan_mubi) (V2S, priority 2), [`scan_reset`](../../../data/rstmgr_env_fpv_testplan.hjson#scan_reset) (V2, priority 2).

<a id="req_scan_01"></a>

**REQ_SCAN_01**

The reset manager shall treat every value of `scanmode_i` other than MuBi4True as scan mode off.

Sources: [`countermeasures` SCAN.INTERSIG.MUBI in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [`sec_cm_scan_intersig_mubi` in rstmgr_sec_cm_testplan.hjson](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson)

Checked by: `scan_mubi`: *scan reset needs MuBi4True to assert*, *scan reset needs MuBi4True to hold*, *requested leaf asserts or alert sent* (waits on a specification question).
The checks exercise all 15 values other than MuBi4True with `scan_rst_ni` free. Treating any of those values as scan mode would allow an unsupported scan reset to assert a leaf. These checks apply only before the first scan-mode episode; behavior after leaving scan mode remains unspecified. Fault injection at a root's scan select awaits clarification of the scan countermeasure's scope.

<a id="req_scan_02"></a>

**REQ_SCAN_02**

While scan mode is on and `scan_rst_ni` is 0, every leaf reset shall be asserted.

Sources: [`countermeasures` SCAN.INTERSIG.MUBI in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Reset-manager DV checks](../../../ip_autogen/rstmgr/dv/README.md)

Checked by: `scan_reset`: *scan reset asserts every leaf*.
The DV description requires the scan reset, qualified by scan mode, to trigger every reset cascaded from the power-on inputs. The check observes all generated leaf outputs in both partitions with functional roots and clocks free and both partitions powered. It also covers the primary partition through the forwarded scan controls, so an omitted crossing or output cannot escape the assertion.

## Registers and bus

These requirements apply while scan mode is off.

The fatal-alert requirements restrict `fatal_fault` and `fatal_cnsty_fault` ([`alert_list` in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson)) to the causes recorded in `ERR_CODE`, alert test writes and ping responses.

An *illegal request* has an undefined opcode ([Usage of Opcode, Size and Mask](../../../../ip/tlul/README.md#usage-of-opcode-size-and-mask)) or a wrong combination of `a_addr[1:0]`, `a_size` and `a_mask` ([Explicit Error Cases](../../../../ip/tlul/README.md#explicit-error-cases)).

An address is illegal if it selects no register after ignoring address bits that the block does not decode ([Error responses](../../../../../util/reggen/README.md#error-responses)).

A write is also illegal when it is narrower than its register, or when it is narrower than 32 bits and not aligned to a word ([Error responses](../../../../../util/reggen/README.md#error-responses)).

A write whose `instr_type` is True is also illegal. The shared testplan `tl_device_access_types_wo_intg_testplan.hjson` lists this case.

A *failed request* is a request whose command integrity code or data integrity code does not match ([Usage of User Bits](../../../../ip/tlul/README.md#usage-of-user-bits)).

For an otherwise legal request whose `a_mask` omits an active byte lane, the error response is unspecified: [Usage of Opcode, Size and Mask](../../../../ip/tlul/README.md#usage-of-opcode-size-and-mask) allows the device to choose.

Testpoints: [`error_alert`](../../../data/rstmgr_env_fpv_testplan.hjson#error_alert) (V2S, priority 2).

<a id="req_alert_05"></a>

**REQ_ALERT_05**

Apart from its answers to the alert handler's pings, the reset manager shall send `fatal_fault` only while `ERR_CODE.REG_INTG_ERR` or `ERR_CODE.FSM_ERR` is 1, or as the alert event of an alert test write.

Sources: [`alert_list` fatal_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Ping Testing](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#ping-testing)

Checked by: `error_alert`: *no fatal fault alert without cause*.
The check permits a new `fatal_fault` handshake only when `ERR_CODE.REG_INTG_ERR` or `ERR_CODE.FSM_ERR` is 1, or when a ping or alert test write has not yet started its permitted handshake. A handshake without one of these causes violates the requirement.

<a id="req_alert_06"></a>

**REQ_ALERT_06**

Apart from its answers to the alert handler's pings, the reset manager shall send `fatal_cnsty_fault` only while `ERR_CODE.RESET_CONSISTENCY_ERR` is 1, or as the alert event of an alert test write.

Sources: [`alert_list` fatal_cnsty_fault in rstmgr.hjson](../../../ip_autogen/rstmgr/data/rstmgr.hjson); [Ping Testing](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#ping-testing)

Checked by: `error_alert`: *no consistency alert without cause*.
The check permits a new `fatal_cnsty_fault` handshake only when `ERR_CODE.RESET_CONSISTENCY_ERR` is 1, or when a ping or alert test write has not yet started its permitted handshake. A handshake without one of these causes violates the requirement.
