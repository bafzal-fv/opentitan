# Reset Manager FPV plan

This plan defines the proposed formal verification environment for the Earl Grey reset manager.
It organizes the checks around the reset chain, from the power-on inputs and power manager requests to the leaf reset outputs.
The [requirements](requirements.md) establish the expected behavior at the block's ports and selected internal signals, and the [testplan](../../../data/rstmgr_env_fpv_testplan.hjson) assigns each requirement to planned checks and assertions.
The sections below define the [scope](#scope), [testbench architecture](#testbench-architecture) and proof strategy.

## The reset manager in Earl Grey
The reset manager generates power-on, life cycle and system root resets from the power-on inputs and the power manager's requests.
Each leaf reset derives from one of these roots and synchronizes its release to the clock of the receiving blocks.
Earl Grey's reset list assigns each leaf its root, clock and power domains; selected leaves also support software control through `SW_RST_CTRL_N`.
The [design specification](../../../ip_autogen/rstmgr/README.md) describes the reset generation logic.

The reset manager has two cooperating partitions, defined in the [register description](../../../ip_autogen/rstmgr/data/rstmgr.hjson).
The secondary partition is in the always-on (AON) power domain and generates every reset root and the AON leaf resets.
The primary partition is in Main and contains the other leaf resets, software register interface, alert senders and crash-dump storage.
Main powers down in deep sleep; the secondary partition retains the reset and error state needed across that interval.
The partition signals carry reset roots, clocks, error events and retained register values between the two modules.

The block's interfaces support the following functions:

* The **analog sensor top** supplies one power-on input per power domain.
  The reset manager filters and stretches the always-on input before releasing any reset.
* The **power manager** requests the life cycle and system resets per power domain.
  The reset manager reports the assertion of each root reset to the power manager.
* **Every block of the chip** receives its leaf resets from the reset manager.
* The **alert handler** receives a reset-active indication for each leaf and each domain power-on root, which prevents false ping failures from blocks held in reset.
  The specification also requires a consistency check for each leaf reset ([Reset Consistency Checks](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#reset-consistency-checks)), and the reset manager sends a fatal alert when a leaf reset asserts without a cause.
  The checks on the four leaf resets of `lc_io_div4` wait on a specification question: whether a fault on one of them must raise the consistency error.
* **Software** can read the recorded reset cause and the stored crash dumps from the alert handler and Ibex core wrapper.

![The reset manager and its neighbors, drawn for Earl Grey: the signals it exchanges with each, and the FPV boundary at its ports](rstmgr_fpv_system.svg)

The verification boundary contains both reset-manager partitions; the testbench models their neighbors without instantiating those neighbors' RTL.
The partition connection is internal to the boundary and remains connected in ordinary whole-block tasks.
Leaf resets span `resets_o` on the primary partition and `resets_secondary_o` on the secondary partition.
The requirements name these distinct interfaces `resets` and `resets_secondary`.
Other interface names omit port suffixes `_i` and `_o`: `pwr` for `pwr_i` and `pwr_o`, `por_n` for `por_n_i`, and `tl` for `tl_i` and `tl_o`.
Inputs marked free in the table may change at any time, subject to the stated constraints and assumptions.

| Neighbor | Inputs of the reset manager | Outputs of the reset manager | In the environment |
|---|---|---|---|
| Analog sensor top | `por_n_i` | - | The power-on inputs are free, glitches included. |
| Power manager | `pwr_i` | `pwr_o`, `sw_rst_req_o` | The requests are free, except for the rules in [Assumptions](#assumptions). The environment checks the reported root reset states. |
| Every block of the chip | - | Primary `resets_o`, secondary `resets_secondary_o` | The environment checks each generated leaf and any copy routed to the other partition. |
| Alert handler | `alert_rx_i`, `alert_dump_i` | `alert_tx_o`, `rst_en_o` | The environment assumes that the alert handler follows the alert protocol ([Assumptions](#assumptions)). It checks the fatal alerts and the reset-active indications. The crash dump input is free. |
| Ibex core wrapper | `cpu_dump_i` | - | The crash dump input is free. |
| Debug module | - | - | The debug module has no port on the reset manager. Its non-debug-module reset request reaches the reset manager through the power manager. |
| TL-UL host | `tl_i` | `tl_o` | The environment assumes that the host follows the TL-UL handshake. Requests remain free except for the held-request tasks in [Constraints](#constraints). |
| DFT | `scanmode_i`, `scan_rst_ni` | - | The scan reset is free. Scan mode is on only in the Scan mode proof ([Constraints](#constraints)). |
| Clock manager and analog sensor top | Primary clocks and secondary `clk_aon_i` | - | `clk_i` and `clk_por_i` share one clock. The secondary AON clock runs continuously; the primary AON input is its gated Main-domain copy. Other clocks follow the task's progress conditions ([Assumptions](#assumptions)). |
| The reset manager itself | Primary `rst_ni`, `rst_por_ni`; secondary `rst_aon_ni` | - | The connected tasks use Earl Grey's reset feedback. The secondary state uses its internal AON life cycle leaf, not `rst_aon_ni`. Unit tasks name any freed reset explicitly ([Proofs](#proofs)). |

## How the plan fits together
Each testpoint verifies related requirements through named checks.
For example, the software reset control testpoint checks both register writes and the reset values shown below.

| Step | Example |
|---|---|
| Specification | [`SW_RST_CTRL_N.VAL`](../../../ip_autogen/rstmgr/doc/registers.md#sw_rst_ctrl_n); [Register Reinitialization](../../../../../util/reggen/README.md#register-reinitialization) |
| Requirement | [REQ_SW_09](requirements.md#req_sw_09): the software reset bits return to 1 after the primary partition resets. |
| Testpoint | [`sw_rst_ctrl`](../../../data/rstmgr_env_fpv_testplan.hjson#sw_rst_ctrl) checks the software reset bits' reset values, unlocked writes and permitted causes of change. Its requirements are [REQ_SW_06](requirements.md#req_sw_06), [REQ_SW_08](requirements.md#req_sw_08), [REQ_SW_09](requirements.md#req_sw_09), [REQ_SW_11a](requirements.md#req_sw_11a). |
| Checker | The reset wiring checker implements the assertions for `sw_rst_ctrl`. |
| Check | *software bit equals 1 after reset*, one of the 3 checks of `sw_rst_ctrl` (*unlocked software bit takes written value*, *software bit equals 1 after reset*, *software bit changes only on write*) |
| Planned assertion | `assert_SwRstCtrl_SoftwareBitEquals1AfterReset` |
| Why the check proves the requirement | Each bit is compared with 1 in the first step after reset. A bit that resets to 0 would hold its leaf in reset and fail the check. |

The [feature checkers](#feature-checkers) implement these assertions in modules grouped by function.
The [proof tasks](#proofs) select the checker assertions, design boundary and environment needed for each run.

### Sources
Each requirement cites the document section, register or configuration entry that defines its behavior.
A *Specification gap* annotation identifies behavior that the cited documents do not settle.
An *Unspecified timing* annotation marks a requirement whose behavior is specified but whose timing remains unresolved.

| Source | Documents | What the plan takes from them |
|---|---|---|
| The reset manager specification | [theory of operation](../../../ip_autogen/rstmgr/doc/theory_of_operation.md), [interfaces](../../../ip_autogen/rstmgr/doc/interfaces.md), [registers](../../../ip_autogen/rstmgr/doc/registers.md), [register description](../../../ip_autogen/rstmgr/data/rstmgr.hjson) | Functional behavior and register access policies |
| The reset manager verification sources | [DV description](../../../ip_autogen/rstmgr/dv/README.md), [testplan](../../../ip_autogen/rstmgr/data/rstmgr_testplan.hjson), [countermeasure testplan](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson) | Behavior specified only in a testpoint |
| The top | [top description](../../../data/top_earlgrey.hjson), [reset manager configuration](../../../ip_autogen/rstmgr/data/top_earlgrey_rstmgr.ipconfig.hjson), [design doc](../../design/README.md) | The reset list: the root, the clock, the power domains and the software bit of each leaf reset |
| The neighbors | [power manager theory of operation](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md), [alert handler theory of operation](../../../ip_autogen/alert_handler/doc/theory_of_operation.md) | Power manager requests and alert handler protocol |
| OpenTitan's shared documents and package | [comportability specification](../../../../../doc/contributing/hw/comportability/README.md), [register tool](../../../../../util/reggen/README.md), [TL-UL specification](../../../../ip/tlul/README.md), [multi-bit values](../../../../ip/prim/rtl/prim_mubi_pkg.sv) | Reset and alert conventions, register access types and multi-bit encodings |

The [merged partitioning design description](https://github.com/lowRISC/opentitan/pull/32376) defines the deep-sleep retention changes.
The updated register description and top configuration define partition interfaces and placement.
These sources take precedence over the theory of operation where it still describes a unified block or always-on crash-dump storage.

### Check kinds
| Kind | What it says |
|---|---|
| `forward` | The specified cause produces the required response within its deadline, if one is defined. |
| `backward` | A response occurs only when a permitted cause has occurred. |
| `both` | The output equals its expected value at every step, which covers both directions. |
| `legal` | The output remains within its allowed set of values. |
| `stable` | The value remains unchanged unless a permitted update occurs. |
| `structure` | A query checks the elaborated design's connections or output lists, without an assertion. |
| `waits on a specification question` | The specification does not yet say what the assertion must require. |

Checks that wait on a specification question are named in the testplan but cannot be implemented until the expected behavior is resolved.
Their testpoint descriptions state the missing specification detail.
Where a testpoint has no direct check, it identifies the checks or design review used to verify each requirement.
Forward checks without a specified deadline require an eventual response under the clock fairness conditions in [Assumptions](#assumptions).

## Scope
### Features

| Feature | Checked by |
|---|---|
| The power-on reset: the filter, the stretch and the release | The power-on reset checker |
| The life cycle and system resets | The root reset checker |
| The leaf resets: assertion with the root, release on the leaf clock and software controlled resets | The leaf reset checker |
| The 29 reset-active indications: 27 leaves and two power-on roots | The leaf and power-on reset checkers, with exported-field checks in the reset wiring checker |
| The reset consistency checks, retained error bits, fatal alerts and alert restart after primary reset | The consistency error checker |
| Retention of error state across Main power-down and preservation of AON reset outputs | The consistency error checker and reset wiring checker in the Split power proof |
| The root, the clock, the power domains and the software bit of every leaf reset, the shadow resets, and the reports of the root resets to the power manager | The reset wiring checker |
| The scan reset and the scan mode input | The reset wiring checker |
| The locks of the software reset registers | The reset wiring checker and [TL-UL ABVIP](#tl-ul-abvip) |
| The TL-UL protocol on the register bus | The TL-UL ABVIP |

[Testbench architecture](#testbench-architecture) describes each of these parts.

### Security countermeasures
The following countermeasures are defined in the register description and covered by OpenTitan's [`rstmgr_sec_cm_testplan.hjson`](../../../ip_autogen/rstmgr/data/rstmgr_sec_cm_testplan.hjson).
Their FPV testpoints target stage V2S ([Sign-off criteria per stage](#sign-off-criteria-per-stage)).

| Countermeasure | What it is | Testpoints |
|---|---|---|
| `LEAF.RST.BKGN_CHK` | A check on each leaf reset. It raises an error when the leaf reset asserts while neither its root nor its software request is asserted. | `cnsty_fault`, `cnsty_no_false`, `error_alert` |
| `LEAF.FSM.SPARSE` | Each consistency check uses a sparsely encoded state machine and raises an error for an invalid state. | `cnsty_fsm`, `error_alert` |
| `LEAF.RST.SHADOW` | A block with shadowed registers receives a second leaf reset for its shadow copies, so that one fault on a reset line does not reset both copies. | `leaf_shadow` |
| `SW_RST.CONFIG.REGWEN` | Each software reset bit has a lock bit. Once software clears the lock bit, the reset bit keeps its value. | `sw_rst_lock` |
| `SCAN.INTERSIG.MUBI` | The scan mode input carries a multi-bit code. The reset manager takes every value other than True as scan mode off. | `scan_mubi` |

The plan has no testpoint for `BUS.INTEGRITY` and `DUMP_CTRL.CONFIG.REGWEN` ([Out of scope](#out-of-scope)).

### Out of scope

* **The reset cause record and the crash dumps.**
  The reset manager records the cause of each reset in `RESET_INFO`, and it stores the crash dumps of the alert handler and of the processor.
  Verification of these records is outside the reset-tree and countermeasure scope of this plan, which has no check on `RESET_INFO`, `RESET_REQ`, `ALERT_INFO` and `CPU_INFO`, or on their control registers.
* **The other registers, bus integrity and the alert test.**
  The checks observe the two software reset registers and `ERR_CODE`; bus requests remain free subject to the protocol assumptions.
  The access policies of other registers, responses to requests with incorrect integrity codes, and alerts triggered by `ALERT_TEST` writes are outside scope.
  The backward alert checks still accept an alert-test write as a permitted cause.
* **Metastability in the synchronizers.**
  In a proof, a synchronizer flop always samples a clean 0 or 1.
  The proofs therefore do not show what the consistency checks do when a synchronizer takes one more or one fewer clock edge than in the proof.
* **Analog power loss and the physical isolation implementation.**
  Digital proofs cannot model an unpowered transistor or establish that the chip's isolation cells are placed correctly.
  The Split power proof checks the reset manager under an explicit isolation and clock-stopping model; its result is conditional on that boundary contract.
* **The answers to the alert handler's pings.**
  The shared alert sender answers the pings.
  The plan checks that the reset manager sends each fatal alert, and it does not check the ping answers.

## Testbench architecture
The proposed formal top instantiates `rstmgr_part_primary` and `rstmgr_part_secondary` with Earl Grey's parameters and connects both directions of `intraip` communication.
The verification environment, `rstmgr_fpv_env`, observes both instances through bound checker modules without modifying their RTL.
It contains the feature checkers and TL-UL ABVIP, including the plan's assertions, assumptions and covers.
It observes the combined external interface and the following internal signals:

* the secondary partition's life cycle and system root resets, which the checks compare with `pwr_i` (the power-on roots are observed at `resets_secondary_o.rst_por_aon_n`);
* the parent reset of each leaf reset, which is the input that its root drives, and the clock and the software request of each leaf reset;
* the error outputs of each consistency check;
* the primary values of `SW_RST_CTRL_N` and `SW_RST_REGWEN`, the secondary error records that supply `ERR_CODE`, and the primary alert requests.

![The proposed environment observes both reset-manager partitions, their connected interface and the checks on reset generation, retained state and software control](rstmgr_fpv_tb.svg)

### TL-UL ABVIP
The environment connects `tlul_abvip`, the shared TL-UL assertion-based verification IP, to the register bus.
It provides protocol checks and a transaction monitor:

* **Protocol rules.**
  The ABVIP assumes that the host follows the TL-UL handshake on `tl_i`.
  The opcode, the size, the address and the data are free ([Assumptions](#assumptions)).
  It asserts that the reset manager follows the TL-UL rules on `tl_o`.
  These device rules run in the Top wiring proof ([Proofs](#proofs)).
* **Bus monitor.**
  The monitor tracks each accepted request through its response and reports writes to the register checkers with their address, data and byte mask.
  It determines whether a request qualifies as a software write from the opcode, size, mask and integrity codes, independently of the reset manager's response.

The software reset and lock checks use these writes to maintain independent reference values for `SW_RST_CTRL_N` and `SW_RST_REGWEN`.
The reference values and bus monitor reset with the primary partition.
The reference error records reset with the secondary state reset and therefore survive a primary reset.

### Feature checkers
| Checker | What it checks | Testpoints it proves | Its assertions are repeated per |
|---|---|---|---|
| Power-on reset checker | Asynchronous assertion, release after the stretch interval, and both power-on roots' reset-active indications | `por_assert`, `por_release`, `por_main`, root checks of `rst_en` | Power domain |
| Root reset checker | Life cycle and system root responses to power manager requests and the power-on root | `root_assert`, `root_release` | Tree and power domain |
| Leaf reset checker | Leaf responses to parent and software resets, and the corresponding reset-active indication | `leaf_assert`, `leaf_release`, `leaf_sw_rst`, `rst_en` | Leaf reset |
| Consistency error checker | Detection of unexplained leaf assertions and invalid checker states; absence of false errors; retained error bits and primary alert delivery | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm`, `error_alert`, `split_power` | Leaf reset or error bit, as named by the check |
| Reset wiring checker | Leaf root, clock, domain and software-bit connections against the top's reset list; shadow resets, software reset locks, root reports and scan reset | `module_cascade`, `root_report`, `sw_rst_ctrl`, `sw_rst_lock`, `leaf_shadow`, `scan_reset`, `scan_mubi`, `split_power`, and the wiring checks of `leaf_assert`, `leaf_release`, `leaf_sw_rst` and `rst_en` | Leaf reset |

Per-leaf assertions are proved separately so that failures identify the affected leaf.
The reset wiring checker operates on the connected pair, where it compares leaf connections, partition routing, registers and scan inputs.
It identifies a leaf by its reset-list name, power domain and shadow status; a routed copy is not a second generated leaf.
Each assertion uses its planned testplan name and cites its requirements and testpoint in a comment.

The testplan explains how `power_domains` and `reset_requests` are verified by composition of other checks; neither adds assertions.
The requirements in `sw_rst_blocks` concern the suitability of blocks for software reset and are verified by review of the top-level design.

### Fault injection
Fault-injection tasks verify responses to events that legal inputs cannot produce, such as an unexplained leaf reset assertion or an invalid consistency-check state.
The task frees the relevant internal signal so the formal tool can drive arbitrary values ([Abstractions](#abstractions)).

| Freed signal | What the check requires | Testpoints |
|---|---|---|
| The output of one leaf reset | The leaf's consistency check reports the injected reset fault. | `cnsty_fault` |
| The error outputs of the consistency checks | The secondary error record sets and remains set until its own reset. The powered primary sends the corresponding fatal alert. | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm`, `error_alert` |
| The output of one shadow leaf reset | The leaf reset that it shadows does not assert. A fault on the shadowed leaf reset does not assert its shadow leaf reset either. | `leaf_shadow` |
| The state of one consistency check | An invalid state raises the FSM error and sets `ERR_CODE.FSM_ERR`. | `cnsty_fsm` |

For `split_power`, an error source first sets a real secondary record; the source is then released before the primary resets or powers down.
The proof never forces the retained record itself, because that would bypass the state whose retention it checks.
The register-integrity error can seed its record for this retention test without bringing integrity-code detection into scope.

### Reference value sources
Expected values come from the top configuration and specification sources below, rather than from the logic being checked.
This keeps a wrong RTL connection or value from being reproduced in the reference model.

| Reference value | Where the environment takes it from |
|---|---|
| The root, the clock and the software bit of each leaf reset | The reset list of the top description, `top_earlgrey.hjson` |
| The power domains of each leaf reset, and which leaf resets are shadowed | The reset manager configuration of the top, `top_earlgrey_rstmgr.ipconfig.hjson` |
| Register offsets and field positions | The register description, `rstmgr.hjson` |
| The stretch count, the delay of the synchronizers and the number of software leaf resets | The parameters that the requirements name: [Terms](requirements.md#terms) gives each value and the line of the specification that states it |
| The True and False values of a multi-bit signal | The shared package `prim_mubi_pkg`, which both ends of each signal use |

Requirements marked *Specification gap* retain a proposed interpretation for review; they do not establish an expected value from the RTL.
The environment also uses the RTL port type definitions to connect its signals.

## Verification strategy
The proof tasks separate reset generation, leaf behavior and whole-block connections.
The unit proofs free selected signals to include every value their connected source can produce.
The Split power proof instead uses a conditional model of the external power boundary.
Each task states the assumptions and constraints that limit its result.
Each assumption cites its basis or records that the specification does not define the rule.

### Proofs
A reset travels through the power-on root, the life cycle or system root, and a leaf reset.
The secondary partition generates the roots; the leaf may be in either partition.
The Power-on root and Root control proofs retain both partitions, with checks on the corresponding roots.
Only the Root control proof frees the two power-on roots to separate its checks from the filter and stretcher.
The Leaf proof uses one leaf reset with its parent reset free.
A free parent includes every sequence that the real parent can produce; the Top wiring proof checks its actual connection.

Connected-pair tasks start with the power-on inputs asserted long enough to initialize the design.
They connect the primary `rst_ni` and `rst_por_ni` to the Main `lc_io_div4` and `por_io_div4` outputs, as Earl Grey does.
The secondary state reset remains connected to its AON `lc_io_div4` output.
After initialization the power-on inputs and power-manager requests may change again, subject to each task's stated conditions.
The assertions distinguish resets that cancel a response obligation from resets across which state must survive.

![The proposed proofs along the reset chain, with free parent resets between proof units and a contract from the Top wiring proof to the software reset checks of the Leaf proof](rstmgr_fpv_proofs.svg)

| Proof | Checker | Testpoints | Design part and setup |
|---|---|---|---|
| Power-on root | Power-on reset checker | `por_assert`, `por_release`, `por_main`, root checks of `rst_en` | The connected pair, with checks on both secondary power-on roots and their indications; the secondary AON clock runs continuously. |
| Root control | Root reset checker | `root_assert`, `root_release` | The connected pair with the two power-on roots freed. Requests remain free; progress checks require the shared bus/POR clock to run. |
| Leaf | Leaf reset checker | `leaf_assert`, `leaf_release`, `leaf_sw_rst`, `rst_en` | One leaf with its consistency check, repeated for each generated leaf. Its parent and owning partition's checker reset are free. The leaf and checker clocks preserve any equality required by the top configuration. Software requests follow the contract below only in `leaf_sw_rst`. |
| Consistency | Consistency error checker | `cnsty_fault`, `cnsty_no_false`, `cnsty_fsm` | One leaf reset with its consistency check, once per checked leaf output; each task uses the cut points named by its check, or no cut point for the held- and free-request checks of `cnsty_no_false` ([Fault injection](#fault-injection)) |
| Top wiring | Reset wiring checker, consistency error checker | `module_cascade`, `root_report`, `sw_rst_ctrl`, `sw_rst_lock`, `leaf_shadow`, `error_alert`, and the wiring checks of `leaf_assert`, `leaf_release`, `leaf_sw_rst`, `rst_en`, `cnsty_fault` and `cnsty_no_false`, plus error-record checks from `cnsty_fsm` | The connected pair with Main powered, normal reset feedback and the specified clock relationships. Scan mode stays off. Fault tasks free only the signal named by their check. The TL-UL ABVIP checks the primary device interface. |
| Split power | Consistency error checker, reset wiring checker | `split_power`, alert restart from `error_alert`, and post-wake reset values from `sw_rst_ctrl` and `sw_rst_lock` | Both partitions with the external power-boundary model below. Retained secondary records stay real; the proof observes AON resets during Main power-down and checks primary behavior after wake. |
| Scan mode | Reset wiring checker | `scan_reset`, `scan_mubi` | The connected pair with Main powered; scan controls enter the secondary partition and pass to the primary through the real interface. Scan mode takes every value. |
| The design's own assertions | None: the assertions written in the RTL | - | Both partitions, with the same clock and reset connections. Results remain separate from the plan's checker assertions. |

Only the `leaf_sw_rst` checks of the Leaf proof assume that a software request changes at a rising edge of `clk_i` or while the primary partition reset is asserted.
The other Leaf checks leave the request free.
This rule is a contract: the Top wiring proof checks it at each leaf's software request input, and the `leaf_sw_rst` checks assume it (assume-guarantee reasoning).

A leaf consistency-detection check requires its owning partition's checker reset to remain released over the response window.
The error-record checks use the secondary state reset, while alert transmission uses the primary reset.
A primary reset does not cancel an error-retention obligation.
After primary reset releases, a retained error must restart its alert without a new error pulse.

### Split power boundary
The power-boundary model follows the ordering in the [AST isolation interface](../../../ip/ast/doc/interfaces.md) and the partition interface described in [rstmgr_pkg.sv](../../../ip_autogen/rstmgr/rtl/rstmgr_pkg.sv).
Isolation is applied before Main powers down and is released only after Main power has returned and its modules have been reset.
During Main-off, the model holds `por_n_i[DomainMainSel]` low.
The primary `rst_ni` and `rst_por_ni` remain asserted through their normal Main-leaf feedback; the model does not substitute a clock-only pause for power loss.
The model clamps primary-to-secondary crossings to zero while isolated, including error events, software-update strobes, forwarded clocks and the routed Main reset used by AST.
Secondary state and its AON clock remain real and are never reset merely to model Main power loss.
The model preserves the gated relationship between the two AON clock inputs and the shared bus/POR/io_div4 clock relationship while their sources are available.

The retention checks set each error record before the transition, remove its injected cause, and compare the stored value throughout primary reset, isolation and wake.
They check bus readback and alert restart after the primary becomes operational again, including a retained register-integrity error.
The error-alert task also checks delivery and repetition with that record as the sole fatal-fault cause; integrity-code detection remains outside scope.
Separate zero-error runs check that a legal power cycle does not create a consistency or FSM error.
These runs keep software reset requests released and perform no software reset writes, so they do not assume an answer to the unresolved software hold-time question.
The AON reset checks keep AON power good and its root requests released while Main power cycles.
Primary outputs and reset-active indications are not observed as functional outputs while Main is off; AON-generated reset outputs remain observable.

These results depend on the specified isolation and power sequence.
They do not prove the physical isolation implementation, and they make no fault-detection progress claim while the forwarded checker clock is stopped.
Detection tasks require enough sampling edges to record the injected event before its clock stops or its checker resets.
The [secondary error-record implementation](../../../ip_autogen/rstmgr/rtl/rstmgr_part_secondary.sv) identifies the loss of an unsampled event when the clock stops.
The retention task begins after the record is set; it permits the forwarded clock to stop while the secondary state reset remains released.

### Abstractions
The abstractions are applied in the formal setup without editing the RTL.
The [proof tasks](#proofs) identify the signals freed in each run.

| Abstraction | Why the result holds for the design | What another check covers |
|---|---|---|
| Clock sources are sampled on one fast reference clock; tied ports share a source and gated copies retain their source edges. | The model permits relative timing between independent sources without introducing combinations that the top's wiring forbids. Flops sample rising edges of their own clocks. | All tasks use the connections in [Assumptions](#assumptions); progress assumptions apply only to the checks that need them. |
| The parent reset is free in the Root control and Leaf proofs. | The free input includes every sequence that the real parent reset can produce. | The preceding proof establishes parent reset behavior; Top wiring checks each leaf's parent connection. |
| Fault-injection tasks free a leaf or shadow output, consistency-check state, or consistency-check error outputs. | The free signal includes all values produced by the connected design. | The Leaf proof checks the leaf reset without a freed signal. |
| The Split power proof inserts the documented external isolation behavior between the partitions. | This models the digital boundary while Main is unavailable; it is conditional on the power-integration contract, not an overapproximation of arbitrary isolation faults. | The connected Top wiring proof checks the real interface while powered; physical isolation remains outside scope. |

### Constraints

* **Scan mode is on only in the Scan mode proof** (`scanmode_i`).
  In every other proof `scanmode_i` takes any value other than True, so scan mode stays off.
  While scan mode is on, the scan reset replaces the root resets.
  The proofs do not show the reset trees, the software controlled resets or the consistency checks while scan mode is on.
  In the Scan mode proof, only the check that the scan reset asserts every leaf applies during scan mode.
  The other leaf checks apply only before scan mode is first enabled; they make no claim after a scan episode while the post-scan behavior remains unspecified.
* **The synchronizers are ideal.**
  A synchronizer flop samples a clean 0 or 1 at every clock edge.
  The proofs do not show the effect of metastability ([Out of scope](#out-of-scope)).
* **No signal integrity error on the alert lines.**
  The environment keeps each signal pair of the alert handler complementary ([Assumptions](#assumptions)).
  The alert sender's response to a non-complementary pair is outside scope.
* **Held-request runs keep each software request asserted until primary reset** (`SW_RST_CTRL_N`).
  This restriction applies to the held-request checks in `cnsty_no_false` and the corresponding fault-injection tasks in `cnsty_fault`.
  After each primary reset releases, software leaves a bit at 1, or clears it once and leaves it cleared until the next primary reset.
  In a leaf proof without registers, the software request stays released or asserts once and stays asserted; it is free while primary reset is asserted.
  The restriction applies to software writes rather than the register value, so the proof still permits primary reset during a software reset.
  The specification does not define how long software must hold a software reset bit at a value.
  The unrestricted-write checks await clarification; for software-controlled leaves, the held-request result also depends on that answer.
  These tasks do not verify the response to repeated software reset changes between primary resets.

### Assumptions
The environment applies the following assumptions to the reset manager's neighbors.
Inputs remain free except for these rules and the task-specific constraints above.

* **The power manager holds each request until its root is reported asserted** (`pwr_i`, `pwr_o`).
  The `root_report` checks establish the connection between each response field and its root.
  The hold-until-response rule is a composition premise; it is not assumed by the root-response checks themselves.
  The `root_assert` forward checks allow either root assertion or withdrawal of the request, so they do not assume the handshake.
  The hold rule is instead needed when composing those checks to verify a requirement that the requested reset occurs.
* **The secondary always-on clock never stops** (`clk_aon_i` on the secondary partition).
  This clock advances the power-on filter and stretch count ([POR Reset Tree](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#por-reset-tree)).
  The primary partition receives a gated copy for Main, as defined by the [power manager's Main-domain AON clock enable](../../../ip_autogen/pwrmgr/data/pwrmgr.hjson).
* **The bus, POR and io_div4 clock ports share one source.**
  The [reset manager register description](../../../ip_autogen/rstmgr/data/rstmgr.hjson) requires `clk_i` and `clk_por_i` to be the same clock.
  Earl Grey also connects `clk_io_div4_i` to that source ([primary partition connections](../../../rtl/autogen/earlgrey_pd_main.sv)).
  The secondary receives the forwarded versions through the real partition interface.
* **The alert handler follows the alert protocol** (`alert_rx_i`).
  Its signal pairs remain complementary and follow the four-phase handshake defined by [Differential Alert Signaling](../../../ip_autogen/alert_handler/doc/theory_of_operation.md#differential-alert-signaling).
  This assumption isolates sender behavior from protocol errors introduced by the receiver.
* **The bus host holds each request until the reset manager accepts it** (`tl_i`).
  The host follows the TL-UL handshake so that device checks are not affected by host protocol violations.
  Requests otherwise remain free, including the timing and order of software reset writes, except in the held-request tasks described under [Constraints](#constraints).

Other clock sources may stop when the relevant task does not require progress.
Each reset liveness check requires the clocks needed for its response to keep running.
Power-on release needs the secondary AON clock, life cycle and system root release needs the shared bus/POR clock, and leaf release needs its leaf clock.
No specification says that a clock restarts after it stops.
Checks of asynchronous assertion from a power-on input or a leaf's parent reset need no clock edge.
Software reset assertion depends on the leaf clock and the synchronization delay.
The unbounded checks that a fatal alert repeats require Main powered, primary reset released, `clk_i` running and the alert handler completing each handshake.

The `reset_requests` testpoint composes checks that leave the power manager requests free.
Its interpretation of each reset category additionally relies on the power manager raising the requests specified in the reset [Summary](../../../ip_autogen/rstmgr/doc/theory_of_operation.md#summary); this premise is not applied as an assumption in those proofs.
The reset manager has no life cycle or debug input with which to determine the category independently.
The power manager handles one reset category at a time ([Reset Recording](../../../ip_autogen/pwrmgr/doc/theory_of_operation.md#reset-recording)).

The checker proofs do not use the assumptions that are written in the design.

### Vacuity and covers
Each proof task runs its covers before its assertions to check that assertion triggers and required operating scenarios remain reachable:

* **Precondition covers**, one per assertion, establish reachability of its trigger.
* **Witness covers**, one per assumption, constraint and assumed contract, check that the affected legal scenarios remain reachable.

Clock covers require each source to toggle, each stoppable source to stop, and a leaf reset to assert while its leaf clock is stopped.
Split-power covers reach isolation, Main off and wake with a retained error, then complete an alert handshake after primary reset releases.
They also reach a power cycle with no prior error and a primary reset while the secondary state reset remains released.
A requirement does not close while one of its covers is unreached ([Sign-off criteria per stage](#sign-off-criteria-per-stage)).

### Sign-off criteria per stage
The plan follows OpenTitan's [verification stages for FPV](../../../../../doc/project_governance/development_stages.md).
A requirement closes when its checks are proven, their covers are reached, and every contract that its proof assumes is proven ([Proofs](#proofs)).
Each constraint of its proof must be lifted, or recorded with what it leaves unchecked ([Constraints](#constraints)).
Each requirement targets its testpoint's stage, but remains open if a required check is scheduled later, such as the `leaf_shadow` wiring check.
Requirements that depend on an unanswered specification question also remain open until the behavior is resolved and the corresponding checks are proved.

| Stage | OpenTitan's main criteria | In this plan |
|---|---|---|
| V1 | The testplan is reviewed, the assertions are bound, and the main functional path is proven. | `por_assert`, `por_release`, `root_assert`, `root_release`, `leaf_assert` and `leaf_release`: the path from the power-on input and the power manager's requests to the leaf resets, which is the reset manager's main functional path. |
| V2 | Every assertion is written, the assumptions are reviewed, 90 % of the assertions are proven, and coverage is at least 90 % for code and 75 % for cone of influence. | Every other functional testpoint, and the device rules of the TL-UL ABVIP. |
| V2S | The checks of the security countermeasures pass. | Consistency checks, retained error state across Main power cycles, shadow resets, software reset locks and scan mode. Consistency fault-detection checks remain blocked until their detection time is specified. |
| V3 | Every assertion is proven, and code and cone-of-influence coverage are 100 %. | Every testpoint. |

## Building and running tests
The proposed [dvsim](https://github.com/lowRISC/dvsim) entry is `rstmgr_env_fpv`.
Implementation will add it to Earl Grey's formal configuration, `hw/top_earlgrey/formal/top_earlgrey_fpv_ip_cfgs.hjson`, together with the environment code and the tasks in [Proofs](#proofs).
The environment and its dvsim entry remain to be implemented.
Each planned assertion name includes its testpoint so that results can be mapped back to the testplan.

## Requirements
The 75 requirements are provided as a [requirements page](requirements.md) and in [`rstmgr_env_fpv_requirements.hjson`](../../../data/rstmgr_env_fpv_requirements.hjson).
Of these, 74 have specification support, including 3 with unspecified timing.
The remaining requirement, Main power-on reset release, is marked *Specification gap* because its release timing is not specified.

The software-leaf response to the system root ([REQ_TOP_02](requirements.md#req_top_02)) has no deciding check until its specification conflict is resolved.
It calls for assertion when the system root alone asserts, but [REQ_LEAF_04](requirements.md#req_leaf_04) forbids that response because every software leaf is assigned to the life cycle root.
Other unresolved cases, including missing timing bounds, remain identified with their affected checks in the testplan.
The `sw_rst_blocks` requirements use top-level design review rather than formal checks and are therefore listed separately in the testplan.

## Testplan
The [testplan](../../../data/rstmgr_env_fpv_testplan.hjson) lists the checks and the planned assertions of every testpoint.
