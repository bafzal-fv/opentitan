// Copyright lowRISC contributors (OpenTitan project).
// Licensed under the Apache License, Version 2.0, see LICENSE for details.
// SPDX-License-Identifier: Apache-2.0
{
  name: "pinmux"
  // Each testpoint lists its requirement IDs in features.
  // The register_block testpoint depends on the proposed CSR checker extensions.
  // Runs keep both partitions powered and out of isolation, with both clocks running.
  // Resets apply at startup. Structure checks trace reset connectivity.
  import_testplans: ["hw/dv/tools/dvsim/testplans/fpv_csr_testplan.hjson"]
  testpoints: [
    {
      name: input_select
      desc: '''While its partition is powered and out of isolation, an MIO input follows the selected constant (0 or 1) or [allowed pad][req-constant-and-pad-selections] in the same cycle as the selection.
% if topname == "earlgrey":
            An out-of-range selection or a selection of a [pad under JTAG override][req-terms-used-in-the-tap-select] ties the input to 0.
            The secondary's DIO inputs follow fixed routes from their pads in the primary.
% endif
% if topname == "darjeeling":
            An out-of-range selection or a selection of a pad under JTAG override ties the input to 0.
            The primary's DIO inputs follow fixed routes from their pads.
% endif
% if topname == "englishbreakfast":
            An out-of-range selection or a selection of a [pad under JTAG override][req-terms-used-in-the-tap-select] ties the input to 0.
            The primary's DIO inputs follow fixed routes from their pads.
% endif

% if topname == "earlgrey":
            For each I3C0 wire, the checker uses the shared selector to compute the expected value and compares it separately with the primary and secondary outputs.
            For I3C1, it compares only the secondary output of each wire.
            While its partition is powered and out of isolation, each I3C mux must select constant 0 from primary reset through the first accepted write to its own selector.
% endif
            The covers exercise a first accepted write that changes the reset selection, as well as constants, allowed pads, restricted pads and out-of-range values.
% if topname == "earlgrey":
            In each I3C instance they also exercise SCL low with SDA high and SCL high with SDA low.
% endif

            | Check and planned assertion                                                                                                | Kind    | Requirements |
            | -------------------------------------------------------------------------------------------------------------------------- | ------- | ------------ |
            | Constant 0 selection: `assert_InSel_Constant0Selection`                                                                    | forward | [REQ_IN_01][req-constant-and-pad-selections] |
            | Constant 1 selection: `assert_InSel_Constant1Selection`                                                                    | forward | [REQ_IN_02][req-constant-and-pad-selections] |
            | Selected pad drives the input: `assert_InSel_SelectedPadDrivesInput`                                                       | both    | [REQ_IN_03a][req-constant-and-pad-selections] |
            | Out-of-range selection returns 0: `assert_InSel_InvalidSelReturns0`                                                        | forward | [REQ_IN_04][req-restricted-overridden-and-ou] |
% if topname == "earlgrey":
            | DIO input follows its pad: `assert_InSel_DioInFollowsPad`                                                                  | both    | [REQ_IN_05][req-dio-inputs] |
            | JTAG pad masked while a TAP is enabled: `assert_InSel_MaskedWhileTapEnabled`                                               | forward | [REQ_IN_03b][req-restricted-overridden-and-ou] |
            | I3C0 primary SCL and SDA follow their shared selectors: `assert_InSel_I3c0PrimaryMatchesSel`                               | both    | [REQ_IN_08a][req-shared-i3c-input-selection] |
            | I3C0 secondary SCL and SDA follow their shared selectors: `assert_InSel_I3c0SecondaryMatchesSel`                           | both    | [REQ_IN_08a][req-shared-i3c-input-selection] |
            | I3C1 secondary outputs follow the SCL and SDA selectors: `assert_InSel_I3c1SecondaryMatchesSel`                            | both    | [REQ_IN_08b][req-shared-i3c-input-selection] |
            | I3C0 primary SCL and SDA select 0 through their respective first accepted writes: `assert_InSel_I3c0PrimaryPostReset0`     | stable  | [REQ_IN_08a][req-shared-i3c-input-selection] |
            | I3C0 secondary SCL and SDA select 0 through their respective first accepted writes: `assert_InSel_I3c0SecondaryPostReset0` | stable  | [REQ_IN_08a][req-shared-i3c-input-selection] |
            | I3C1 secondary SCL and SDA select 0 through their respective first accepted writes: `assert_InSel_I3c1SecondaryPostReset0` | stable  | [REQ_IN_08b][req-shared-i3c-input-selection] |

            [req-constant-and-pad-selections]: ../doc/fpv/requirements.md#constant-and-pad-selections
            [req-terms-used-in-the-tap-select]: ../doc/fpv/requirements.md#terms-used-in-the-tap-selection-requirements
            [req-restricted-overridden-and-ou]: ../doc/fpv/requirements.md#restricted-overridden-and-out-of-range-selections
            [req-dio-inputs]: ../doc/fpv/requirements.md#dio-inputs
            [req-shared-i3c-input-selection]: ../doc/fpv/requirements.md#shared-i3c-input-selection'''
% endif
% if topname == "darjeeling":
            | DIO input follows its pad: `assert_InSel_DioInFollowsPad`                                                                  | both    | [REQ_IN_05][req-dio-inputs] |

            [req-constant-and-pad-selections]: ../doc/fpv/requirements.md#constant-and-pad-selections
            [req-restricted-overridden-and-ou]: ../doc/fpv/requirements.md#restricted-overridden-and-out-of-range-selections
            [req-dio-inputs]: ../doc/fpv/requirements.md#dio-inputs'''
% endif
% if topname == "englishbreakfast":
            | DIO input follows its pad: `assert_InSel_DioInFollowsPad`                                                                  | both    | [REQ_IN_05][req-dio-inputs] |
            | JTAG pad masked while a TAP is enabled: `assert_InSel_MaskedWhileTapEnabled`                                               | forward | [REQ_IN_03b][req-restricted-overridden-and-ou] |

            [req-constant-and-pad-selections]: ../doc/fpv/requirements.md#constant-and-pad-selections
            [req-terms-used-in-the-tap-select]: ../doc/fpv/requirements.md#terms-used-in-the-tap-selection-requirements
            [req-restricted-overridden-and-ou]: ../doc/fpv/requirements.md#restricted-overridden-and-out-of-range-selections
            [req-dio-inputs]: ../doc/fpv/requirements.md#dio-inputs'''
% endif
      stage: V1
      priority: "1"
      tests: []
% if topname == "earlgrey":
      features: [
        "REQ_IN_01",
        "REQ_IN_02",
        "REQ_IN_03a",
        "REQ_IN_03b",
        "REQ_IN_04",
        "REQ_IN_05",
        "REQ_IN_08a",
        "REQ_IN_08b"
      ]
    }
    {
      name: input_pad_restriction
      desc: '''When a selector chooses a pad outside the input's [allowed set][req-constant-and-pad-selections], the input is tied to 0 while its partition is powered and out of isolation.

            | Check and planned assertion                                                      | Kind    | Requirements |
            | -------------------------------------------------------------------------------- | ------- | ------------ |
            | Restricted pad selection returns 0: `assert_InPadRestrict_RestrictedPadReturns0` | forward | [REQ_IN_07][req-restricted-overridden-and-ou] |

            [req-constant-and-pad-selections]: ../doc/fpv/requirements.md#constant-and-pad-selections
            [req-restricted-overridden-and-ou]: ../doc/fpv/requirements.md#restricted-overridden-and-out-of-range-selections'''
      stage: V2
      priority: "2"
      tests: []
      features: ["REQ_IN_07"]
% endif
% if topname == "darjeeling":
      features: ["REQ_IN_01", "REQ_IN_02", "REQ_IN_03a", "REQ_IN_04", "REQ_IN_05"]
% endif
% if topname == "englishbreakfast":
      features: ["REQ_IN_01", "REQ_IN_02", "REQ_IN_03a", "REQ_IN_03b", "REQ_IN_04", "REQ_IN_05"]
% endif
    }
    {
      name: output_select
      desc: '''Under [normal routing][req-terms-used-in-the-output-sel], the checker compares each MIO pad's data and output enable against the values expected from `MIO_OUTSEL` in the same cycle.
            A high-Z or out-of-range selection must produce 0 for both signals.
% if topname == "earlgrey":
            The covers exercise constants, high-Z and allowed peripheral sources in both partitions, including a Main peripheral output that the secondary forwards to a primary mux.
% endif
% if topname != "earlgrey":
            The covers exercise constants, high-Z and allowed peripheral sources in the primary.
% endif

% if topname == "earlgrey":
            The DIO check follows usbdev's fixed output lanes to the awake USB pads while the secondary is powered and out of isolation and the pads' [boundary scan bypass][req-boundary-scan-bypass] is inactive.
% endif
% if topname != "earlgrey":
            The DIO check follows the primary's fixed output lanes to the awake pads.
% endif
            Both partitions stay powered for these checks.

            | Check and planned assertion                                                     | Kind    | Requirements |
            | ------------------------------------------------------------------------------- | ------- | ------------ |
            | Constant 0 output: `assert_OutSel_Constant0Output`                              | forward | [REQ_OUT_01a1][req-mio-pad-outputs], [REQ_OUT_01a2][req-mio-pad-outputs] |
            | Constant 1 output: `assert_OutSel_Constant1Output`                              | forward | [REQ_OUT_01b1][req-mio-pad-outputs], [REQ_OUT_01b2][req-mio-pad-outputs] |
            | High-Z selection: `assert_OutSel_HighZSelection`                                | forward | [REQ_OUT_01c1][req-mio-pad-outputs], [REQ_OUT_01c2][req-mio-pad-outputs] |
            | Selected peripheral output drives the pad: `assert_OutSel_SelectedOutDrivesPad` | both    | [REQ_OUT_01d1][req-mio-pad-outputs], [REQ_OUT_01d2][req-mio-pad-outputs] |
% if topname != "darjeeling":
            | Out-of-range selection is high-Z: `assert_OutSel_InvalidSelHighZ`               | forward | [REQ_OUT_01f1][req-mio-pad-outputs], [REQ_OUT_01f2][req-mio-pad-outputs] |
% endif
            | DIO pad follows its peripheral: `assert_OutSel_DioPadFollowsPeriph`             | both    | [REQ_OUT_03a][req-dio-pad-outputs], [REQ_OUT_03b][req-dio-pad-outputs] |

% if topname == "earlgrey":
            [req-boundary-scan-bypass]: ../doc/fpv/requirements.md#boundary-scan-bypass
% endif
            [req-terms-used-in-the-output-sel]: ../doc/fpv/requirements.md#terms-used-in-the-output-selection-requirements
            [req-mio-pad-outputs]: ../doc/fpv/requirements.md#mio-pad-outputs
            [req-dio-pad-outputs]: ../doc/fpv/requirements.md#dio-pad-outputs'''
      stage: V1
      priority: "1"
      tests: []
% if topname == "earlgrey":
      features: [
        "REQ_OUT_01a1",
        "REQ_OUT_01a2",
        "REQ_OUT_01b1",
        "REQ_OUT_01b2",
        "REQ_OUT_01c1",
        "REQ_OUT_01c2",
        "REQ_OUT_01d1",
        "REQ_OUT_01d2",
        "REQ_OUT_01f1",
        "REQ_OUT_01f2",
        "REQ_OUT_03a",
        "REQ_OUT_03b"
      ]
    }
    {
      name: output_pad_restriction
      desc: '''Under [normal routing][req-terms-used-in-the-output-sel], the checker expects 0 for both pad data and output enable when `MIO_OUTSEL` selects a restricted peripheral output.

            | Check and planned assertion                                                                    | Kind    | Requirements |
            | ---------------------------------------------------------------------------------------------- | ------- | ------------ |
            | Restricted output selection disables the pad: `assert_OutPadRestrict_RestrictedSelDisablesPad` | forward | [REQ_OUT_01e1][req-mio-pad-outputs] |
            | Restricted output selection zeroes the output: `assert_OutPadRestrict_RestrictedSelDrives0`    | forward | [REQ_OUT_01e2][req-mio-pad-outputs] |

            [req-terms-used-in-the-output-sel]: ../doc/fpv/requirements.md#terms-used-in-the-output-selection-requirements
            [req-mio-pad-outputs]: ../doc/fpv/requirements.md#mio-pad-outputs'''
      stage: V2
      priority: "2"
      tests: []
      features: ["REQ_OUT_01e1", "REQ_OUT_01e2"]
    }
    {
% endif
% if topname == "darjeeling":
      features: [
        "REQ_OUT_01a1",
        "REQ_OUT_01a2",
        "REQ_OUT_01b1",
        "REQ_OUT_01b2",
        "REQ_OUT_01c1",
        "REQ_OUT_01c2",
        "REQ_OUT_01d1",
        "REQ_OUT_01d2",
        "REQ_OUT_03a",
        "REQ_OUT_03b"
      ]
    }
    {
% endif
% if topname == "englishbreakfast":
      features: [
        "REQ_OUT_01a1",
        "REQ_OUT_01a2",
        "REQ_OUT_01b1",
        "REQ_OUT_01b2",
        "REQ_OUT_01c1",
        "REQ_OUT_01c2",
        "REQ_OUT_01d1",
        "REQ_OUT_01d2",
        "REQ_OUT_01f1",
        "REQ_OUT_01f2",
        "REQ_OUT_03a",
        "REQ_OUT_03b"
      ]
    }
    {
% endif
      name: sleep_retention
      desc: '''When `sleep_en_i` rises, the primary sets the [status bit][req-terms-used-in-the-sleep-rete] for each pad with sleep enabled unless software clears the bit in the same cycle.
            At sleep entry, the pad's mode selects the data and output enable to hold.
% if topname == "earlgrey":
            Retained data and enable drive the pad while its status bit is set and neither the JTAG override nor [boundary scan bypass][req-boundary-scan-bypass] controls it.
% endif
% if topname != "earlgrey":
            Retained data and enable drive the pad while its status bit is set and neither the JTAG override nor boundary scan bypass controls it.
% endif
            In `Keep` mode the primary captures both signals before either override.
            Each enabled sleep entry captures new output data and output enable.
            The primary holds them until the next enabled entry, a software clear, or assertion of `rst_ni`.
            A cover exercises two enabled entries with different sleep modes while the status bit stays set.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Status bit set at sleep entry: `assert_Sleep_StatusSetAtEntry` | forward | [REQ_SLP_01][req-setting-the-status-bit] |
            | Status bit set only at sleep entry: `assert_Sleep_StatusSetOnlyAtEntry` | backward | [REQ_SLP_02][req-setting-the-status-bit] |
            | Status bit held until cleared: `assert_Sleep_StatusHeldUntilCleared` | stable | [REQ_SLP_05a][req-clearing-the-status-bit] |
            | Status bit cleared by software: `assert_Sleep_SoftwareClearsStatus` | forward | [REQ_SLP_05b][req-clearing-the-status-bit] |
            | Software clear wins over sleep entry: `assert_Sleep_ClearWinsOverEntry` | forward | [REQ_SLP_06][req-clearing-the-status-bit], [REQ_REG_01b4][req-register-fields] |
            | Constant 0 output in sleep: `assert_Sleep_Constant0WhileAsleep` | forward | [REQ_SLP_03a1][req-output-while-retained], [REQ_SLP_03a2][req-output-while-retained] |
            | Constant 1 output in sleep: `assert_Sleep_Constant1WhileAsleep` | forward | [REQ_SLP_03b1][req-output-while-retained], [REQ_SLP_03b2][req-output-while-retained] |
            | High-Z output in sleep: `assert_Sleep_HighZWhileAsleep` | forward | [REQ_SLP_03c1][req-output-while-retained] |
            | High-Z output data is 0 in sleep: `assert_Sleep_HighZDataZero` | forward | [REQ_SLP_03c2][req-output-while-retained] |
            | Kept output in sleep: `assert_Sleep_KeptOutWhileAsleep` | stable | [REQ_SLP_03d1][req-output-while-retained], [REQ_SLP_03d2][req-output-while-retained] |
            | A mode write leaves retained output enable unchanged until the cycle after the next enabled sleep entry: `assert_Sleep_AsleepEnableIgnoresModeWrite` | stable | [REQ_SLP_07a][req-sleep-mode-writes-while-reta] |
            | A mode write leaves retained output data unchanged until the cycle after the next enabled sleep entry: `assert_Sleep_AsleepDataIgnoresModeWrite` | stable | [REQ_SLP_07b][req-sleep-mode-writes-while-reta] |

% if topname == "earlgrey":
            [req-boundary-scan-bypass]: ../doc/fpv/requirements.md#boundary-scan-bypass
% endif
            [req-terms-used-in-the-sleep-rete]: ../doc/fpv/requirements.md#terms-used-in-the-sleep-retention-requirements
            [req-setting-the-status-bit]: ../doc/fpv/requirements.md#setting-the-status-bit
            [req-clearing-the-status-bit]: ../doc/fpv/requirements.md#clearing-the-status-bit
            [req-register-fields]: ../doc/fpv/requirements.md#register-fields
            [req-output-while-retained]: ../doc/fpv/requirements.md#output-while-retained
            [req-sleep-mode-writes-while-reta]: ../doc/fpv/requirements.md#sleep-mode-writes-while-retained'''
      stage: V2
      priority: "2"
      tests: []
      features: [
        "REQ_SLP_01",
        "REQ_SLP_02",
        "REQ_SLP_03a1",
        "REQ_SLP_03a2",
        "REQ_SLP_03b1",
        "REQ_SLP_03b2",
        "REQ_SLP_03c1",
        "REQ_SLP_03c2",
        "REQ_SLP_03d1",
        "REQ_SLP_03d2",
        "REQ_SLP_05a",
        "REQ_SLP_05b",
        "REQ_SLP_06",
        "REQ_SLP_07a",
        "REQ_SLP_07b",
        "REQ_REG_01b4"
      ]
    }
    {
      name: pad_attr
% if topname == "earlgrey":
      desc: '''A pad's attribute output matches the register read-back while neither the JTAG override nor [boundary scan bypass][req-boundary-scan-bypass] controls the pad.
% endif
% if topname != "earlgrey":
      desc: '''A pad's attribute output matches the register read-back while neither the JTAG override nor boundary scan bypass controls the pad.
% endif
            A successful read returns the configured reset value in the supported bits through the first accepted write and the value of the most recent accepted write thereafter.
            Unsupported bits always read as 0.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Attribute output matches the read-back: `assert_PadAttr_OutMatchesReadback` | both | [REQ_ATTR_01a][req-attribute-outputs], [REQ_ATTR_01b][req-attribute-outputs], [REQ_ATTR_01c][req-attribute-outputs], [REQ_ATTR_01d][req-attribute-outputs], [REQ_ATTR_01e][req-attribute-outputs], [REQ_ATTR_01f][req-attribute-outputs], [REQ_ATTR_01g][req-attribute-outputs], [REQ_ATTR_01h][req-attribute-outputs], [REQ_ATTR_01i][req-attribute-outputs], [REQ_ATTR_01j][req-attribute-outputs], [REQ_ATTR_02a][req-attribute-outputs], [REQ_ATTR_02b][req-attribute-outputs], [REQ_ATTR_02c][req-attribute-outputs], [REQ_ATTR_02d][req-attribute-outputs], [REQ_ATTR_02e][req-attribute-outputs], [REQ_ATTR_02f][req-attribute-outputs], [REQ_ATTR_02g][req-attribute-outputs], [REQ_ATTR_02h][req-attribute-outputs], [REQ_ATTR_02i][req-attribute-outputs], [REQ_ATTR_02j][req-attribute-outputs] |
            | Supported bits read back their configured reset values through the first accepted write: `assert_PadAttr_ResetReadbackMatchesConfig` | both | [REQ_ATTR_03b][req-read-back] |
            | After the post-reset period, supported bits read back the last accepted write: `assert_PadAttr_ReadBackLastWrite` | both | [REQ_ATTR_03b][req-read-back] |
            | Unsupported attribute bits read back 0: `assert_PadAttr_UnsupportedBitsRead0` | legal | [REQ_ATTR_03a][req-read-back] |
            | Supported output bits match the configured reset value through the first accepted write without an override: `assert_PadAttr_PostResetOutSupported` | stable | [REQ_ATTR_04a][req-reset-value] |
            | Unsupported output bits are 0 through the first accepted write without an override: `assert_PadAttr_PostResetOutUnsupported` | stable | [REQ_ATTR_04b][req-reset-value] |

% if topname == "earlgrey":
            [req-boundary-scan-bypass]: ../doc/fpv/requirements.md#boundary-scan-bypass
% endif
            [req-attribute-outputs]: ../doc/fpv/requirements.md#attribute-outputs
            [req-read-back]: ../doc/fpv/requirements.md#read-back
            [req-reset-value]: ../doc/fpv/requirements.md#reset-value'''
      stage: V2
      priority: "2"
      tests: []
      features: [
        "REQ_ATTR_01a",
        "REQ_ATTR_01b",
        "REQ_ATTR_01c",
        "REQ_ATTR_01d",
        "REQ_ATTR_01e",
        "REQ_ATTR_01f",
        "REQ_ATTR_01g",
        "REQ_ATTR_01h",
        "REQ_ATTR_01i",
        "REQ_ATTR_01j",
        "REQ_ATTR_02a",
        "REQ_ATTR_02b",
        "REQ_ATTR_02c",
        "REQ_ATTR_02d",
        "REQ_ATTR_02e",
        "REQ_ATTR_02f",
        "REQ_ATTR_02g",
        "REQ_ATTR_02h",
        "REQ_ATTR_02i",
        "REQ_ATTR_02j",
        "REQ_ATTR_03a",
        "REQ_ATTR_03b",
        "REQ_ATTR_04a",
        "REQ_ATTR_04b"
      ]
    }
    {
      name: regwen
      desc: '''Once software clears the attribute REGWEN, the register reads back the same value until `rst_ni` asserts.
% if topname == "earlgrey":
            The locked value also reaches the pad's attribute outputs while neither the JTAG override nor [boundary scan bypass][req-boundary-scan-bypass] controls the pad.
% endif
% if topname != "earlgrey":
            The locked value also reaches the pad's attribute outputs while neither the JTAG override nor boundary scan bypass controls the pad.
% endif

            | Check and planned assertion                                                | Kind   | Requirements |
            | -------------------------------------------------------------------------- | ------ | ------------ |
            | Attribute output held while locked: `assert_Regwen_AttrOutHeldWhileLocked` | stable | [REQ_LOCK_03a][req-locked-down-registers] |
            | Read-back held while locked: `assert_Regwen_ReadbackHeldWhileLocked`       | stable | [REQ_LOCK_03b][req-locked-down-registers] |

% if topname == "earlgrey":
            [req-boundary-scan-bypass]: ../doc/fpv/requirements.md#boundary-scan-bypass
% endif
            [req-locked-down-registers]: ../doc/fpv/requirements.md#locked-down-registers'''
      stage: V2
      priority: "2"
      tests: []
      features: ["REQ_LOCK_03a", "REQ_LOCK_03b"]
    }
    {
      name: tlul_bus
      desc: '''The register block follows the TL-UL device rules and reports an error only for a [failed request][req-terms-used-in-the-register-b] or a [specified error condition][req-error-conditions].
            An error on a write blocks the software update, while hardware can still update `WKUP_CAUSE` and the sleep status registers.

            The bus monitor records `a_source` at the A-channel handshake.
            With one request outstanding, it compares the next D-channel response's `d_source` with the recorded value.
            The run disables the generated CSR checker's assumption on `d_source`.
            The checker measures the response bound from the A-channel handshake to the first D-channel presentation, even when `d_ready` is low.
            The request retires once, at the D-channel handshake.

            To check address decoding, the checker compares the decoded word as bits above `BlockAw` &#8722; 1 vary and the low bits stay fixed.
            A changed address on the bus gets a recomputed command integrity code.
            For the malformed-mask cases, the run relaxes the host mask-contiguity assumption in `tlul_assert` and keeps the device response checks active.
            The covers exercise a malformed mask and a noncontiguous partial write that satisfies the target register's byte enables.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Each completed A-channel handshake gets a response: `assert_TlulBus_ResponseForRequest` | forward | [REQ_BUS_01a][req-tl-ul-responses] |
            | Each completed A-channel handshake gets at most one response: `assert_TlulBus_NoDuplicateResponse` | backward | [REQ_BUS_01a][req-tl-ul-responses] |
            | Every response to a completed request follows the TL-UL device rules: `assert_TlulBus_DeviceRules` | legal | [REQ_BUS_01c][req-tl-ul-responses] |
            | Every response carries its request's source ID: `assert_TlulBus_ResponseSourceMatchesRequest` | both | [REQ_BUS_01d][req-tl-ul-responses] |
            | Every error response matches a failed request or a listed error condition: `assert_TlulBus_ErrorOnlyForErrorCondition` | backward | [REQ_BUS_02a][req-tl-ul-responses] |
            | Write with only a noncontiguous byte mask returns no error: `assert_TlulBus_MaskNoncontiguityAloneNoError` | forward | [REQ_BUS_02b][req-tl-ul-responses] |
            | Response opcode, size and error use the TL-UL response integrity code: `assert_TlulBus_CorrectRspIntg` | both | [REQ_BUS_03a][req-tl-ul-responses] |
            | Response data uses the TL-UL data integrity code: `assert_TlulBus_CorrectRspDataIntg` | both | [REQ_BUS_03b][req-tl-ul-responses] |
            | Error response to a failed request: `assert_TlulBus_ErrRspToFailedReq` | forward | [REQ_BUS_04][req-tl-ul-responses] |
            | Register word selection depends only on address bits [`BlockAw` &#8722; 1:2]: `assert_TlulBus_LowAddressDecode` | both | [REQ_BUS_10g][req-error-conditions] |
            | Failed write causes no software update: `assert_TlulBus_FailedWriteNoSoftwareUpdate` | forward | [REQ_BUS_05][req-tl-ul-responses] |
            | No software update on a write with an error: `assert_TlulBus_ErrorWriteNoUpdate` | forward | [REQ_BUS_11][req-writes-with-an-error-respons] |
            | Write with an error response causes no software update (through other checks) | forward | [REQ_BUS_11][req-writes-with-an-error-respons] |

            [req-terms-used-in-the-register-b]: ../doc/fpv/requirements.md#terms-used-in-the-register-block-and-bus-requirements
            [req-error-conditions]: ../doc/fpv/requirements.md#error-conditions
            [req-tl-ul-responses]: ../doc/fpv/requirements.md#tl-ul-responses
            [req-writes-with-an-error-respons]: ../doc/fpv/requirements.md#writes-with-an-error-response'''
      stage: V2
      priority: "2"
      tests: []
      features: [
        "REQ_BUS_01a",
        "REQ_BUS_01c",
        "REQ_BUS_01d",
        "REQ_BUS_02a",
        "REQ_BUS_02b",
        "REQ_BUS_03a",
        "REQ_BUS_03b",
        "REQ_BUS_04",
        "REQ_BUS_05",
        "REQ_BUS_11",
        "REQ_BUS_10g"
      ]
    }
    {
      name: alert
      desc: '''A failed request causes a `fatal_fault` alert that persists until `rst_ni` asserts, even if the request's handshake never completes.
            Each alert test received while the sender is idle requires one alert event.
            The checker tracks `ALERT_TEST.regwen` from its open reset state and checks that an accepted write of 0 closes it and that a write of 1 leaves it closed.
            The structural check traces the write-enable one-hot error to the fatal alert input.

            For each ping, the checker starts a response obligation and looks for a new or pending fatal alert or alert test that takes priority through the start of the next handshake.
            It stops looking if the response bound expires first.
            If no competing cause takes priority, the checker requires exactly one completed alert handshake, with completion within the bound.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Fatal alert on a failed request: `assert_Alert_FatalOnFailedReq` | forward | [REQ_BUS_06a][req-fatal-alert] |
            | Fatal alert repeated until reset: `assert_Alert_FatalRepeatedUntilReset` | forward | [REQ_BUS_06b][req-fatal-alert] |
            | Alert event after an alert test: `assert_Alert_EventAfterAlertTest` | forward | [REQ_BUS_07a1][req-fatal-alert] |
            | No spurious alert event: `assert_Alert_NoSpuriousEvent` | backward | [REQ_BUS_07b][req-fatal-alert], [REQ_BUS_09][req-fatal-alert] |
            | Test alert events do not outnumber tests: `assert_Alert_TestEventsBounded` | backward | [REQ_BUS_07a2][req-fatal-alert] |
            | Alert-test lock stays closed after a write of 1: `assert_Alert_TestRegwenStaysClosed` | stable | [REQ_BUS_07b][req-fatal-alert] |
            | Disabled alert testing produces no test event: `assert_Alert_NoEventWhenTestDisabled` | forward | [REQ_BUS_07b][req-fatal-alert] |
            | Write-enable one-hot error reaches the fatal alert input: `check_Alert_RegWeErrReachesFatal` | structure | [REQ_BUS_09][req-fatal-alert] |
            | An eligible ping gets a completed alert handshake within the bound: `assert_Alert_EventAfterPing` | forward | [REQ_BUS_08][req-fatal-alert] |
            | An eligible ping accounts for at most one completed alert handshake: `assert_Alert_PingEventAtMostOnce` | backward | [REQ_BUS_08][req-fatal-alert] |

            [req-fatal-alert]: ../doc/fpv/requirements.md#fatal-alert'''
      stage: V2S
      priority: "2"
      tests: []
      features: [
        "REQ_BUS_06a",
        "REQ_BUS_06b",
        "REQ_BUS_07a1",
        "REQ_BUS_07a2",
        "REQ_BUS_07b",
        "REQ_BUS_08",
        "REQ_BUS_09"
      ]
    }
    {
      name: wakeup_detect
      desc: '''The watched-signal check uses the AON copy of `MIODIO`, the unsynchronized `PADSEL` and the top's wakeup list to predict each detector's input.
            A pad on the list supplies its input even when a TAP owns it, and MIO constant selections keep their values.
            A pad outside the list or an out-of-range index gives 0.
            Both Earl Grey USB DIO channels are on the list, so the cover for an in-range pad outside the list uses MIO.
            The list masks the scan clock to 0 with scan mode on or off, so the check cannot tell whether the scan gate also forced 0.

            The reset check verifies that AON reset clears the stored filter value before new samples can replace it.
            After [filter startup][filter-startup], the check compares the forwarded value with a model that keeps sampling while the detector is disabled or the filter is bypassed.
            An enabled detector requests a cause-bit write on the programmed edge in an edge mode.
            The checker counts consecutive enabled samples at the programmed level.
            It expects a cause-bit write when the modeled count reaches `CNT_TH` and the detector remains enabled, even if the forwarded value changes in that cycle.
            Undefined modes act as `Posedge`, and a zero threshold produces a write in every enabled cycle in either timed mode.

            The covers target a high MIO pad input outside the wakeup list and then a falling edge when the forced 0 reaches a matcher that held 1.
            With a positive threshold in `TimedLow` mode, the matcher must request a cause-bit write after seeing 0 for `CNT_TH` consecutive enabled cycles.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | A rising edge requests a write in Posedge mode: `assert_WkupDetect_PosedgeSetsCause` | forward | [REQ_WKUP_06][req-the-edge-modes] |
            | A cause-bit write in Posedge mode requires its programmed edge: `assert_WkupDetect_PosedgeWriteNeedsEdge` | backward | [REQ_WKUP_06][req-the-edge-modes] |
            | At most one cause-bit write per Posedge detection: `assert_WkupDetect_PosedgeWritesAtMostOnce` | backward | [REQ_WKUP_06][req-the-edge-modes] |
            | A falling edge requests a write in Negedge mode: `assert_WkupDetect_NegedgeSetsCause` | forward | [REQ_WKUP_07][req-the-edge-modes] |
            | A cause-bit write in Negedge mode requires its programmed edge: `assert_WkupDetect_NegedgeWriteNeedsEdge` | backward | [REQ_WKUP_07][req-the-edge-modes] |
            | At most one cause-bit write per Negedge detection: `assert_WkupDetect_NegedgeWritesAtMostOnce` | backward | [REQ_WKUP_07][req-the-edge-modes] |
            | Either edge requests a write in Edge mode: `assert_WkupDetect_EdgeSetsCause` | forward | [REQ_WKUP_08][req-the-edge-modes] |
            | A cause-bit write in Edge mode requires its programmed edge: `assert_WkupDetect_EdgeWriteNeedsEdge` | backward | [REQ_WKUP_08][req-the-edge-modes] |
            | At most one cause-bit write per Edge detection: `assert_WkupDetect_EdgeWritesAtMostOnce` | backward | [REQ_WKUP_08][req-the-edge-modes] |
            | A completed TimedHigh count requests a write: `assert_WkupDetect_TimedHighSetsCause` | forward | [REQ_WKUP_09a][req-the-timed-modes] |
            | A cause-bit write in TimedHigh mode requires a completed count: `assert_WkupDetect_TimedHighWriteNeedsCount` | backward | [REQ_WKUP_09a][req-the-timed-modes] |
            | At most one cause-bit write per completed TimedHigh count: `assert_WkupDetect_TimedHighWritesAtMostOnce` | backward | [REQ_WKUP_09a][req-the-timed-modes] |
            | TimedHigh count restarts at 0 after each write: `assert_WkupDetect_TimedHighRestartsCount` | forward | [REQ_WKUP_09d][req-the-timed-modes] |
            | A completed TimedLow count requests a write: `assert_WkupDetect_TimedLowSetsCause` | forward | [REQ_WKUP_10a][req-the-timed-modes] |
            | A cause-bit write in TimedLow mode requires a completed count: `assert_WkupDetect_TimedLowWriteNeedsCount` | backward | [REQ_WKUP_10a][req-the-timed-modes] |
            | At most one cause-bit write per completed TimedLow count: `assert_WkupDetect_TimedLowWritesAtMostOnce` | backward | [REQ_WKUP_10a][req-the-timed-modes] |
            | TimedLow count restarts at 0 after each write: `assert_WkupDetect_TimedLowRestartsCount` | forward | [REQ_WKUP_10d][req-the-timed-modes] |
            | An undefined mode uses Posedge detection: `assert_WkupDetect_UndefinedModeUsesPosedge` | both | [REQ_WKUP_11][req-the-edge-modes] |
            | With threshold 0, a timed mode requests a write every enabled cycle: `assert_WkupDetect_ZeroThresholdWritesEachTimedCycle` | forward | [REQ_WKUP_22][req-the-timed-modes] |
            | A disabled detector makes no cause-bit write: `assert_WkupDetect_DisabledDoesNotWriteCause` | backward | [REQ_WKUP_12][req-the-enable] |
            | Hardware write sets the cause bit unless software clears it on the same edge: `assert_WkupDetect_WriteSetsCause` | forward | [REQ_WKUP_14][req-the-cause-bit] |
            | Cause bit rises only after a hardware write: `assert_WkupDetect_CauseSetOnlyAfterWrite` | backward | [REQ_WKUP_14][req-the-cause-bit] |
% if topname == "earlgrey":
            | Watched signal matches its selection: `assert_WkupDetect_WatchedMatchesSel` | both | [REQ_WKUP_01a][req-the-watched-signal], [REQ_WKUP_01b][req-the-watched-signal], [REQ_WKUP_01c][req-the-watched-signal], [REQ_WKUP_02][req-the-watched-signal], [REQ_WKUP_03][req-the-watched-signal], [REQ_WKUP_21][req-the-watched-signal], [REQ_WKUP_23][req-the-watched-signal] |
% endif
% if topname == "darjeeling":
            | Watched signal matches its selection: `assert_WkupDetect_WatchedMatchesSel` | both | [REQ_WKUP_01a][req-the-watched-signal], [REQ_WKUP_01b][req-the-watched-signal], [REQ_WKUP_02][req-the-watched-signal], [REQ_WKUP_03][req-the-watched-signal] |
% endif
% if topname == "englishbreakfast":
            | Watched signal matches its selection: `assert_WkupDetect_WatchedMatchesSel` | both | [REQ_WKUP_01a][req-the-watched-signal], [REQ_WKUP_01b][req-the-watched-signal], [REQ_WKUP_01c][req-the-watched-signal], [REQ_WKUP_02][req-the-watched-signal], [REQ_WKUP_03][req-the-watched-signal] |
% endif
            | Bypassed filter forwards the delayed watched signal after startup: `assert_WkupDetect_BypassFollowsSynchronizer` | both | [REQ_WKUP_04][req-the-forwarded-value] |
            | Turning on FILTER forwards the stored filter value: `assert_WkupDetect_FilterEnableSelectsStoredValue` | forward | [REQ_WKUP_05a][req-the-forwarded-value] |
            | Four equal samples update the forwarded value while FILTER stays on: `assert_WkupDetect_FourSamplesUpdateForwardedValue` | forward | [REQ_WKUP_05b][req-the-forwarded-value] |
            | With FILTER on, the forwarded value holds until four samples agree on a new value: `assert_WkupDetect_ForwardedValueHoldsWithoutFourSamples` | stable | [REQ_WKUP_05b][req-the-forwarded-value] |
            | Four equal samples update the stored filter value: `assert_WkupDetect_FourSamplesUpdateStoredFilter` | forward | [REQ_WKUP_05d][req-the-forwarded-value] |
            | AON reset clears the detector's stored filter value: `assert_WkupDetect_AonResetClearsFilter` | forward | [REQ_WKUP_05d][req-the-forwarded-value] |
            | An enabled detector uses its synchronizer or filter output: `assert_WkupDetect_FwdValueMatchesModel` | both | [REQ_WKUP_13a][req-the-forwarded-value] |
            | Synchronizer samples every AON cycle outside reset: `assert_WkupDetect_SynchronizerSamplesWhileDisabled` | forward | [REQ_WKUP_13b][req-the-forwarded-value] |
            | Filter samples every AON cycle outside reset: `assert_WkupDetect_FilterSamplesWhileDisabled` | forward | [REQ_WKUP_13b][req-the-forwarded-value] |
            | Edge detection uses the sample from the last disabled cycle: `assert_WkupDetect_EdgeDetectionUsesLastDisabledSample` | both | [REQ_WKUP_13c][req-the-forwarded-value] |

            [filter-startup]: ../doc/fpv/#checker-timing
            [req-the-edge-modes]: ../doc/fpv/requirements.md#the-edge-modes
            [req-the-timed-modes]: ../doc/fpv/requirements.md#the-timed-modes
            [req-the-enable]: ../doc/fpv/requirements.md#the-enable
            [req-the-cause-bit]: ../doc/fpv/requirements.md#the-cause-bit
            [req-the-watched-signal]: ../doc/fpv/requirements.md#the-watched-signal
            [req-the-forwarded-value]: ../doc/fpv/requirements.md#the-forwarded-value'''
      stage: V2
      priority: "1"
      tests: []
% if topname == "earlgrey":
      features: [
        "REQ_WKUP_06",
        "REQ_WKUP_07",
        "REQ_WKUP_08",
        "REQ_WKUP_09a",
        "REQ_WKUP_09d",
        "REQ_WKUP_10a",
        "REQ_WKUP_10d",
        "REQ_WKUP_11",
        "REQ_WKUP_22",
        "REQ_WKUP_12",
        "REQ_WKUP_14",
        "REQ_WKUP_01a",
        "REQ_WKUP_01b",
        "REQ_WKUP_01c",
        "REQ_WKUP_02",
        "REQ_WKUP_03",
        "REQ_WKUP_21",
        "REQ_WKUP_23",
        "REQ_WKUP_04",
        "REQ_WKUP_05a",
        "REQ_WKUP_05b",
        "REQ_WKUP_05d",
        "REQ_WKUP_13a",
        "REQ_WKUP_13b",
        "REQ_WKUP_13c"
      ]
% endif
% if topname == "darjeeling":
      features: [
        "REQ_WKUP_06",
        "REQ_WKUP_07",
        "REQ_WKUP_08",
        "REQ_WKUP_09a",
        "REQ_WKUP_09d",
        "REQ_WKUP_10a",
        "REQ_WKUP_10d",
        "REQ_WKUP_11",
        "REQ_WKUP_22",
        "REQ_WKUP_12",
        "REQ_WKUP_14",
        "REQ_WKUP_01a",
        "REQ_WKUP_01b",
        "REQ_WKUP_02",
        "REQ_WKUP_03",
        "REQ_WKUP_04",
        "REQ_WKUP_05a",
        "REQ_WKUP_05b",
        "REQ_WKUP_05d",
        "REQ_WKUP_13a",
        "REQ_WKUP_13b",
        "REQ_WKUP_13c"
      ]
% endif
% if topname == "englishbreakfast":
      features: [
        "REQ_WKUP_06",
        "REQ_WKUP_07",
        "REQ_WKUP_08",
        "REQ_WKUP_09a",
        "REQ_WKUP_09d",
        "REQ_WKUP_10a",
        "REQ_WKUP_10d",
        "REQ_WKUP_11",
        "REQ_WKUP_22",
        "REQ_WKUP_12",
        "REQ_WKUP_14",
        "REQ_WKUP_01a",
        "REQ_WKUP_01b",
        "REQ_WKUP_01c",
        "REQ_WKUP_02",
        "REQ_WKUP_03",
        "REQ_WKUP_04",
        "REQ_WKUP_05a",
        "REQ_WKUP_05b",
        "REQ_WKUP_05d",
        "REQ_WKUP_13a",
        "REQ_WKUP_13b",
        "REQ_WKUP_13c"
      ]
% endif
    }
    {
      name: wakeup_cause
      desc: '''A detector's write sets its cause bit unless a software clear reaches the bit on the same `clk_aon_i` edge.
            `rst_aon_ni` also clears the bit.
            `pin_wkup_req_o` is high exactly while any cause bit is set.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Hardware only sets the cause bit: `assert_WkupCause_HardwareOnlySetsCause` | stable | [REQ_WKUP_16a][req-the-cause-bit] |
            | The cause bit stays set until cleared: `assert_WkupCause_HeldUntilCleared` | stable | [REQ_WKUP_16a][req-the-cause-bit] |
            | Software clear wins over a hardware write: `assert_WkupCause_ClearWinsOverWrite` | forward | [REQ_WKUP_17][req-the-cause-bit] |
            | Writes that reach the same cause bit on the same AON edge follow field priority: `assert_WkupCause_WritePriority` | forward | [REQ_REG_01b4][req-register-fields] |
            | AON reset clears the cause bits: `assert_WkupCause_AonResetClears` | forward | [REQ_WKUP_16b2][req-the-cause-bit] |
            | A set cause bit keeps the wakeup request high: `assert_WkupCause_ReqWhileCauseSet` | forward | [REQ_WKUP_18][req-the-wakeup-request] |
            | The wakeup request stays low when all cause bits are clear: `assert_WkupCause_NoReqWhileCausesClear` | backward | [REQ_WKUP_18][req-the-wakeup-request] |

            [req-register-fields]: ../doc/fpv/requirements.md#register-fields
            [req-the-cause-bit]: ../doc/fpv/requirements.md#the-cause-bit
            [req-the-wakeup-request]: ../doc/fpv/requirements.md#the-wakeup-request'''
      stage: V2
      priority: "2"
      tests: []
      features: ["REQ_WKUP_16a", "REQ_WKUP_17", "REQ_REG_01b4", "REQ_WKUP_16b2", "REQ_WKUP_18"]
    }
    {
      name: wakeup_sync
      desc: '''The transfer checks follow accepted writes to the enable, configuration and threshold registers, as well as cause clears.
            The checker measures each transfer from the accepted A-channel write to the matching AON update while both clocks run and `rst_ni` and `rst_aon_ni` stay deasserted.
            The checker's AON-cycle bound includes any wait for a hardware update already in progress.
            If a configuration or threshold write comes before an enable write, it must reach AON by the edge on which the enable write arrives.
            The ordering checks compare only writes to synchronized registers.
            `WKUP_DETECTOR_PADSEL` stays in the `clk_i` domain.

            The transfer check verifies that a later access to the same register waits for the pending write to complete in AON.
            A cover presents a `WKUP_CAUSE` read while a clear is pending.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Enable write reaches its AON copy within the response bound: `assert_WkupSync_EnableWriteReachesAonCopy` | forward | [REQ_WKUP_19a1][req-the-aon-copies] |
            | Enable AON copy changes only after a write or reset: `assert_WkupSync_EnableAonCopyNeedsWrite` | backward | [REQ_WKUP_19a2][req-the-aon-copies] |
            | Config write reaches its AON copy within the response bound: `assert_WkupSync_ConfigWriteReachesAonCopy` | forward | [REQ_WKUP_19a1][req-the-aon-copies] |
            | Config AON copy changes only after a write or reset: `assert_WkupSync_ConfigAonCopyNeedsWrite` | backward | [REQ_WKUP_19a2][req-the-aon-copies] |
            | Threshold write reaches its AON copy within the response bound: `assert_WkupSync_ThresholdWriteReachesAonCopy` | forward | [REQ_WKUP_19a1][req-the-aon-copies] |
            | Threshold AON copy changes only after a write or reset: `assert_WkupSync_ThresholdAonCopyNeedsWrite` | backward | [REQ_WKUP_19a2][req-the-aon-copies] |
            | The configuration write reaches AON by the time the enable write arrives: `assert_WkupSync_ConfigReachesAonByEnable` | forward | [REQ_WKUP_20][req-the-aon-copies] |
            | The threshold write reaches AON by the time the enable write arrives: `assert_WkupSync_ThresholdReachesAonByEnable` | forward | [REQ_WKUP_20][req-the-aon-copies] |
            | Write reaches the AON copy: `assert_WkupSync_WriteReachesAonCopy` | forward | [REQ_REG_01b2][req-register-fields] |
            | AON copy takes the written value according to field access and hardware-write priority: `assert_WkupSync_AonCopyTakesWrite` | forward | [REQ_REG_01b3][req-register-fields] |
            | Cause clear reaches the AON copy within the response bound: `assert_WkupSync_ClearReachesAonCopy` | forward | [REQ_WKUP_19b1][req-the-aon-copies] |
            | No cause clear from the main clock domain without a software clear: `assert_WkupSync_NoClearWithoutWrite` | backward | [REQ_WKUP_19b2][req-the-aon-copies] |
            | The cause bit clears when a software clear reaches AON: `assert_WkupSync_ClearZeroesCause` | forward | [REQ_WKUP_16b1][req-the-cause-bit] |

            [req-register-fields]: ../doc/fpv/requirements.md#register-fields
            [req-the-cause-bit]: ../doc/fpv/requirements.md#the-cause-bit
            [req-the-aon-copies]: ../doc/fpv/requirements.md#the-aon-copies'''
      stage: V2
      priority: "2"
      tests: []
      features: [
        "REQ_WKUP_19a1",
        "REQ_WKUP_19a2",
        "REQ_WKUP_20",
        "REQ_REG_01b2",
        "REQ_REG_01b3",
        "REQ_WKUP_19b1",
        "REQ_WKUP_19b2",
        "REQ_WKUP_16b1"
      ]
    }
    {
% if topname == "earlgrey":
      name: usb_wakeup_ports
      desc: '''The port checks verify the wakeup module's [connections][req-module-ports], including its raw D+ and D- inputs, clock and reset.
            Separate checks compare the module's VBUS input and the secondary lane to usbdev's `sense` input with the value selected by the shared register.
            Both follow the `input_select` rules, including the reset selection through the first accepted write.
            A cover targets a write that selects a pad whose value differs from both the reset constant and another allowed pad's value.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | D+ pull-up enable input: `assert_UsbWkupPorts_DpPullupEnIn` | both | [REQ_USB_01][req-connections] |
            | D- pull-up enable input: `assert_UsbWkupPorts_DnPullupEnIn` | both | [REQ_USB_01][req-connections] |
            | Suspend request input: `assert_UsbWkupPorts_SuspendReqIn` | both | [REQ_USB_01][req-connections] |
            | Wake acknowledge input: `assert_UsbWkupPorts_WakeAckIn` | both | [REQ_USB_01][req-connections] |
            | D+ pull-up enable output: `assert_UsbWkupPorts_DpPullupEnOut` | both | [REQ_USB_02][req-connections] |
            | D- pull-up enable output: `assert_UsbWkupPorts_DnPullupEnOut` | both | [REQ_USB_02][req-connections] |
            | Bus-not-idle event output: `assert_UsbWkupPorts_BusNotIdleOut` | both | [REQ_USB_02][req-connections] |
            | Bus reset event output: `assert_UsbWkupPorts_BusResetOut` | both | [REQ_USB_02][req-connections] |
            | Sense-lost event output: `assert_UsbWkupPorts_SenseLostOut` | both | [REQ_USB_02][req-connections] |
            | Active state output: `assert_UsbWkupPorts_ActiveOut` | both | [REQ_USB_02][req-connections] |
            | Wake request output: `assert_UsbWkupPorts_WakeReqOut` | both | [REQ_USB_02][req-connections] |
            | The module uses the AON clock: `check_UsbWakeupPorts_ModuleOnTheAonClock` | structure | [REQ_USB_04][req-connections] |
            | The module uses the AON reset: `check_UsbWakeupPorts_ModuleOnTheAonReset` | structure | [REQ_USB_04][req-connections] |
            | Module D+ input matches the USB D+ pad input: `assert_UsbWkupPorts_ModuleGetsDp` | both | [REQ_USB_05a][req-connections] |
            | Module D- input matches the USB D- pad input: `assert_UsbWkupPorts_ModuleGetsDn` | both | [REQ_USB_05a][req-connections] |
            | Primary VBUS follows the USB sense selector: `assert_UsbWkupPorts_VbusMatchesSense` | both | [REQ_USB_05b][req-connections] |
            | The secondary lane to usbdev follows the USB sense selector while powered and out of isolation: `assert_UsbWkupPorts_MainSenseMatchesSel` | both | [REQ_USB_05b][req-connections] |
            | Primary VBUS mux selects constant 0 through the first accepted write: `assert_UsbWkupPorts_VbusSelectsZeroAfterReset` | both | [REQ_USB_05b][req-connections] |
            | Secondary USB sense mux selects constant 0 through the first accepted write while powered and out of isolation: `assert_UsbWkupPorts_MainSenseSelectsZeroAfterReset` | both | [REQ_USB_05b][req-connections] |

            [req-module-ports]: ../doc/fpv/requirements.md#module-ports
            [req-connections]: ../doc/fpv/requirements.md#connections'''
      stage: V2
      priority: "2"
      tests: []
      features: ["REQ_USB_01", "REQ_USB_02", "REQ_USB_04", "REQ_USB_05a", "REQ_USB_05b"]
    }
    {
      name: usb_wakeup
      desc: '''Out of reset, a suspend request activates the inactive module and a wake acknowledge deactivates it.
            AON reset clears the active state, wake events and wakeup request.

            The pull-up checks compare each pad enable with its captured value while the module is active, even after the sense-lost event becomes set.
            They capture expected values from an independent model of the synchronized usbdev enables at the activating edge, with the [input stability assumption][input-stability-assumption] in force before the suspend request.
            The VBUS loss cover targets an active module with a captured pull-up high and the corresponding live enable low.

            The checker derives bus activity, SE0 and VBUS loss from D+, D&#8722;, VBUS and the expected pull-up enables.
            It models synchronization and filtering independently.
            While the module is active, it expects a clear event bit to set on the next edge exactly when the corresponding modeled filter output is high.
            When the module is inactive, it clears the event bits at the next edge even if a filter output is high.
            The module requests wakeup while any event is set.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Out of reset, a suspend request activates the inactive module: `assert_UsbWkup_SuspendReqActivates` | forward | [REQ_USB_06a][req-the-active-state] |
            | Out of reset, only a suspend request can activate the module: `assert_UsbWkup_ActivationNeedsSuspendReq` | backward | [REQ_USB_06a][req-the-active-state] |
            | Out of reset, a wake acknowledge deactivates the active module: `assert_UsbWkup_WakeAckDeactivates` | forward | [REQ_USB_06b][req-the-active-state] |
            | Out of reset, only a wake acknowledge can deactivate the module: `assert_UsbWkup_DeactivationNeedsWakeAck` | backward | [REQ_USB_06b][req-the-active-state] |
            | AON reset clears the active state: `assert_UsbWkup_AonResetClearsActive` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the registered bus-not-idle event: `assert_UsbWkup_AonResetClearsBusNotIdle` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the registered bus reset event: `assert_UsbWkup_AonResetClearsBusReset` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the registered sense-lost event: `assert_UsbWkup_AonResetClearsSenseLost` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the wakeup request: `assert_UsbWkup_AonResetClearsWakeReq` | forward | [REQ_USB_07][req-the-active-state] |
            | D+ pull-up enable passes through while inactive: `assert_UsbWkup_DpPullupPassesWhileInactive` | both | [REQ_USB_06d][req-the-pull-ups] |
            | D- pull-up enable passes through while inactive: `assert_UsbWkup_DnPullupPassesWhileInactive` | both | [REQ_USB_06d][req-the-pull-ups] |
            | D+ pull-up enable matches its captured value while active before sense-lost: `assert_UsbWkup_DpPullupMatchesCaptureBeforeSenseLost` | both | [REQ_USB_06e][req-the-pull-ups] |
            | D- pull-up enable matches its captured value while active before sense-lost: `assert_UsbWkup_DnPullupMatchesCaptureBeforeSenseLost` | both | [REQ_USB_06e][req-the-pull-ups] |
            | D+ pull-up enable retains its captured value while active after sense-lost: `assert_UsbWkup_DpPullupHoldsCaptureAfterSenseLost` | both | [REQ_USB_06k][req-the-pull-ups] |
            | D- pull-up enable retains its captured value while active after sense-lost: `assert_UsbWkup_DnPullupHoldsCaptureAfterSenseLost` | both | [REQ_USB_06k][req-the-pull-ups] |
            | Persistent bus-not-idle condition sets its event while active: `assert_UsbWkup_HeldConditionSetsBusNotIdle` | forward | [REQ_USB_06f1][req-the-wake-events] |
            | Persistent bus reset condition sets its event while active: `assert_UsbWkup_HeldConditionSetsBusReset` | forward | [REQ_USB_06f1][req-the-wake-events] |
            | Persistent sense-lost condition sets its event while active: `assert_UsbWkup_HeldConditionSetsSenseLost` | forward | [REQ_USB_06f1][req-the-wake-events] |
            | AON reset clears the filtered bus-not-idle condition: `assert_UsbWkup_AonResetClearsBusNotIdleFilter` | forward | [REQ_USB_06f4][req-the-wake-events] |
            | AON reset clears the filtered bus reset condition: `assert_UsbWkup_AonResetClearsBusResetFilter` | forward | [REQ_USB_06f4][req-the-wake-events] |
            | AON reset clears the filtered sense-lost condition: `assert_UsbWkup_AonResetClearsSenseLostFilter` | forward | [REQ_USB_06f4][req-the-wake-events] |
            | The bus-not-idle event stays set while active: `assert_UsbWkup_BusNotIdleEventHeldWhileActive` | stable | [REQ_USB_06h1][req-the-wake-events] |
            | The bus reset event stays set while active: `assert_UsbWkup_BusResetEventHeldWhileActive` | stable | [REQ_USB_06h1][req-the-wake-events] |
            | The sense-lost event stays set while active: `assert_UsbWkup_SenseLostEventHeldWhileActive` | stable | [REQ_USB_06h1][req-the-wake-events] |
            | Wake acknowledge while active clears the bus-not-idle event: `assert_UsbWkup_WakeAckClearsBusNotIdleEvent` | forward | [REQ_USB_06h2][req-the-wake-events] |
            | Wake acknowledge while active clears the bus reset event: `assert_UsbWkup_WakeAckClearsBusResetEvent` | forward | [REQ_USB_06h2][req-the-wake-events] |
            | Wake acknowledge while active clears the sense-lost event: `assert_UsbWkup_WakeAckClearsSenseLostEvent` | forward | [REQ_USB_06h2][req-the-wake-events] |
            | The module clears the bus-not-idle event at the next edge while inactive: `assert_UsbWkup_InactiveClearsBusNotIdleEvent` | forward | [REQ_USB_08][req-the-wake-events] |
            | The module clears the bus reset event at the next edge while inactive: `assert_UsbWkup_InactiveClearsBusResetEvent` | forward | [REQ_USB_08][req-the-wake-events] |
            | The module clears the sense-lost event at the next edge while inactive: `assert_UsbWkup_InactiveClearsSenseLostEvent` | forward | [REQ_USB_08][req-the-wake-events] |
            | While active, the module sets the clear bus-not-idle event bit at the next edge if its filtered condition is high: `assert_UsbWkup_FilteredBusNotIdleSetsEventNextEdge` | forward | [REQ_USB_06f2][req-the-wake-events] |
            | The bus-not-idle event rises only if its filtered condition was high in the preceding active cycle: `assert_UsbWkup_BusNotIdleEventOnlyAfterCondition` | backward | [REQ_USB_06f2][req-the-wake-events] |
            | While active, the module sets the clear bus reset event bit at the next edge if its filtered condition is high: `assert_UsbWkup_FilteredBusResetSetsEventNextEdge` | forward | [REQ_USB_06f2][req-the-wake-events] |
            | The bus reset event rises only if its filtered condition was high in the preceding active cycle: `assert_UsbWkup_BusResetEventOnlyAfterCondition` | backward | [REQ_USB_06f2][req-the-wake-events] |
            | While active, the module sets the clear sense-lost event bit at the next edge if its filtered condition is high: `assert_UsbWkup_FilteredSenseLostSetsEventNextEdge` | forward | [REQ_USB_06f2][req-the-wake-events] |
            | The sense-lost event rises only if its filtered condition was high in the preceding active cycle: `assert_UsbWkup_SenseLostEventOnlyAfterCondition` | backward | [REQ_USB_06f2][req-the-wake-events] |
            | Four equal synchronized samples update the filtered bus-not-idle condition: `assert_UsbWkup_EqualSamplesUpdateBusNotIdleFilter` | forward | [REQ_USB_06f3][req-the-wake-events] |
            | The filtered bus-not-idle condition changes only after four equal synchronized samples: `assert_UsbWkup_BusNotIdleFilterChangeNeedsEqualSamples` | backward | [REQ_USB_06f3][req-the-wake-events] |
            | Three equal synchronized samples update the filtered bus reset condition: `assert_UsbWkup_EqualSamplesUpdateBusResetFilter` | forward | [REQ_USB_06f3][req-the-wake-events] |
            | The filtered bus reset condition changes only after three equal synchronized samples: `assert_UsbWkup_BusResetFilterChangeNeedsEqualSamples` | backward | [REQ_USB_06f3][req-the-wake-events] |
            | Three equal synchronized samples update the filtered sense-lost condition: `assert_UsbWkup_EqualSamplesUpdateSenseLostFilter` | forward | [REQ_USB_06f3][req-the-wake-events] |
            | The filtered sense-lost condition changes only after three equal synchronized samples: `assert_UsbWkup_SenseLostFilterChangeNeedsEqualSamples` | backward | [REQ_USB_06f3][req-the-wake-events] |
            | A set USB wake event asserts the wake request: `assert_UsbWkup_EventSetsWakeReq` | forward | [REQ_USB_06j][req-the-wake-events] |
            | The wake request stays low when all three USB wake events are clear: `assert_UsbWkup_NoWakeReqWithoutEvent` | backward | [REQ_USB_06j][req-the-wake-events] |

            [input-stability-assumption]: ../doc/fpv/#environment-assumptions
            [req-the-active-state]: ../doc/fpv/requirements.md#the-active-state
            [req-the-pull-ups]: ../doc/fpv/requirements.md#the-pull-ups
            [req-the-wake-events]: ../doc/fpv/requirements.md#the-wake-events'''
      stage: V2
      priority: "2"
      tests: []
      features: [
        "REQ_USB_06a",
        "REQ_USB_06b",
        "REQ_USB_07",
        "REQ_USB_06d",
        "REQ_USB_06e",
        "REQ_USB_06k",
        "REQ_USB_06f1",
        "REQ_USB_06f4",
        "REQ_USB_06h1",
        "REQ_USB_06h2",
        "REQ_USB_08",
        "REQ_USB_06f2",
        "REQ_USB_06f3",
        "REQ_USB_06j"
      ]
    }
    {
      name: tap_strap_sampling
      desc: '''Pinmux reads the TAP strap pads one `clk_i` cycle after a strap pulse and updates the stored straps in the second cycle.
            [Continuous sampling][req-terms-used-in-the-strap-samp] can also update the stored straps.
            In either case, Pinmux samples strap 1 only when the latched debug enable is On, and each strap holds between its samples.
            The checks exercise the sampling rule for all 16 encodings of the synchronized DFT enable.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Strap 0 takes the first cycle's pad value in the second cycle, regardless of the hold input: `assert_TapStrap_Strap0SampledAtStrapPulse` | forward | [REQ_STRAP_01][req-sampling-at-the-strap-pulse] |
            | With the latched debug enable On, strap 1 takes the first cycle's pad value in the second cycle, regardless of the hold input: `assert_TapStrap_Strap1SampledAtStrapPulse` | forward | [REQ_STRAP_02a][req-sampling-at-the-strap-pulse] |
            | With the latched debug enable Off or invalid, strap 1 holds in the second cycle, regardless of the hold input: `assert_TapStrap_Strap1HeldWithoutDebug` | stable | [REQ_STRAP_02b][req-sampling-at-the-strap-pulse] |
            | Continuous TAP strap sampling: `assert_TapStrap_ContinuousSampling` | both | [REQ_STRAP_03a][req-continuous-sampling], [REQ_STRAP_03b][req-continuous-sampling], [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | TAP straps held between samples: `assert_TapStrap_HeldBetweenSamples` | stable | [REQ_STRAP_05][req-between-samples-and-after-re], [REQ_STRAP_06][req-between-samples-and-after-re], [REQ_TAP_05a][req-life-cycle-enables-and-the-n], [REQ_STRAP_07][req-between-samples-and-after-re] |
            | Override ignored when the parameter is 0: `assert_TapStrap_OverrideIgnored` | forward | [REQ_STRAP_08][req-between-samples-and-after-re] |
            | TAP straps 0 before the first sample: `assert_TapStrap_ZeroBeforeFirstSample` | stable | [REQ_STRAP_06][req-between-samples-and-after-re] |
            | TAP straps outside the NDM reset: `check_TapStrapSampling_TapStrapsOutsideTheNdmReset` | structure | [REQ_STRAP_07][req-between-samples-and-after-re] |

            [req-terms-used-in-the-strap-samp]: ../doc/fpv/requirements.md#terms-used-in-the-strap-sampling-requirements
            [req-sampling-at-the-strap-pulse]: ../doc/fpv/requirements.md#sampling-at-the-strap-pulse
            [req-continuous-sampling]: ../doc/fpv/requirements.md#continuous-sampling
            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-between-samples-and-after-re]: ../doc/fpv/requirements.md#between-samples-and-after-reset'''
      stage: V2S
      priority: "1"
      tests: []
      features: [
        "REQ_STRAP_01",
        "REQ_STRAP_02a",
        "REQ_STRAP_02b",
        "REQ_STRAP_03a",
        "REQ_STRAP_03b",
        "REQ_TAP_05a",
        "REQ_STRAP_05",
        "REQ_STRAP_06",
        "REQ_STRAP_07",
        "REQ_STRAP_08"
      ]
    }
    {
      name: dft_strap_sampling
      desc: '''Pinmux samples the DFT straps one `clk_i` cycle after a strap pulse if synchronized `lc_dft_en_i` is On and the hold input is 0.
            Pinmux drives both sampled values and the valid bit on `dft_strap_test_o`.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | DFT straps sampled at the strap pulse: `assert_DftStrap_SampledAtStrapPulse` | forward | [REQ_DFT_01a][req-sampling], [REQ_DFT_01b][req-sampling], [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | DFT strap output changes only at a sample: `assert_DftStrap_OutChangesOnlyAtSample` | backward | [REQ_DFT_02a][req-between-samples], [REQ_DFT_02b][req-between-samples], [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | A full reset clears the DFT strap bits, which stay 0 until the first sample: `assert_DftStrap_ZeroBeforeFirstSample` | stable | [REQ_DFT_03a][req-between-samples] |
            | A full reset clears the DFT valid bit, which stays 0 until the first sample: `assert_DftStrap_ValidZeroBeforeFirstSample` | stable | [REQ_DFT_03b][req-between-samples] |
            | DFT strap valid bit held until system reset: `assert_DftStrap_ValidHeldUntilFullReset` | stable | [REQ_DFT_02a][req-between-samples] |
            | DFT straps outside the NDM reset: `check_DftStrapSampling_DftStrapsOutsideTheNdmReset` | structure | [REQ_DFT_02a][req-between-samples], [REQ_DFT_02b][req-between-samples] |

            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-sampling]: ../doc/fpv/requirements.md#sampling
            [req-between-samples]: ../doc/fpv/requirements.md#between-samples'''
      stage: V2S
      priority: "2"
      tests: []
      features: [
        "REQ_DFT_01a",
        "REQ_DFT_01b",
        "REQ_TAP_05a",
        "REQ_DFT_02a",
        "REQ_DFT_02b",
        "REQ_DFT_03a",
        "REQ_DFT_03b"
      ]
    }
    {
      name: debug_enable
      desc: '''A debug strap pulse without a clear turns the latched debug enable On in the next `clk_i` cycle.
            A valid clear or assertion of `rst_sys_ni` turns it Off.
            An invalid clear leaves the latched enable Off or invalid in the next cycle.
            It is Off two cycles after the invalid clear unless a debug strap pulse intervenes.
            The reset check traces the latched enable to the system reset, which stays deasserted during the [hardware-debug NDM reset][req-clock-and-reset-domains].

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | System reset sets the latched debug enable Off: `assert_DbgEn_OffAfterFullReset` | forward | [REQ_DBG_08a][req-setting-and-holding] |
            | System reset clears the latched debug enable, which stays Off until the first debug strap pulse: `assert_DbgEn_OffUntilFirstDebugStrapPulse` | stable | [REQ_DBG_08b][req-setting-and-holding] |
            | A debug strap pulse without a clear sets the latched debug enable On in the next cycle: `assert_DbgEn_SampledAtStrapPulse` | forward | [REQ_DBG_01a][req-setting-and-holding], [REQ_TAP_05b][req-life-cycle-enables-and-the-n] |
            | The latched debug enable turns On only after a debug strap pulse without a clear: `assert_DbgEn_OnOnlyAfterStrapPulse` | backward | [REQ_DBG_01b][req-setting-and-holding], [REQ_TAP_05b][req-life-cycle-enables-and-the-n] |
            | A valid clear turns the latched debug enable Off in the next cycle, even if a debug strap pulse occurs with the clear: `assert_DbgEn_OffAfterClear` | forward | [REQ_DBG_03a][req-clearing] |
            | An invalid clear prevents the latched debug enable from being On in the next cycle, even if a debug strap pulse occurs with the clear: `assert_DbgEn_NotOnAfterInvalidClear` | forward | [REQ_DBG_03b][req-clearing] |
            | Off two cycles after an invalid clear: `assert_DbgEn_OffAfterInvalidClear` | forward | [REQ_DBG_03c][req-clearing] |
            | Latched debug enable held between strap pulses: `assert_DbgEn_HeldBetweenStrapPulses` | forward, stable | [REQ_DBG_02a1][req-setting-and-holding] |
            | Invalid latched debug enable turns Off: `assert_DbgEn_InvalidTurnsOff` | forward | [REQ_DBG_02a2][req-setting-and-holding], [REQ_DBG_02b][req-setting-and-holding] |
            | Latched debug enable output encoding: `assert_DbgEn_OutEncoding` | legal, forward | [REQ_DBG_07a][req-output], [REQ_DBG_07b][req-output] |
            | Latched debug enable outside the NDM reset: `check_DebugEnable_LatchedDebugEnableOutsideTheNdmReset` | structure | [REQ_DBG_02b][req-setting-and-holding] |

            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-clock-and-reset-domains]: ../doc/fpv/requirements.md#clock-and-reset-domains
            [req-setting-and-holding]: ../doc/fpv/requirements.md#setting-and-holding
            [req-clearing]: ../doc/fpv/requirements.md#clearing
            [req-output]: ../doc/fpv/requirements.md#output'''
      stage: V2S
      priority: "1"
      tests: []
      features: [
        "REQ_DBG_08a",
        "REQ_DBG_08b",
        "REQ_DBG_01a",
        "REQ_TAP_05b",
        "REQ_DBG_01b",
        "REQ_DBG_03a",
        "REQ_DBG_03b",
        "REQ_DBG_03c",
        "REQ_DBG_02a1",
        "REQ_DBG_02a2",
        "REQ_DBG_02b",
        "REQ_DBG_07a",
        "REQ_DBG_07b"
      ]
    }
    {
      name: tap_select
      desc: '''The primary routes the request to the life cycle, RISC-V or DFT TAP when the straps select that TAP and its [enable conditions][req-tap-enable-conditions] hold.
            The other TAPs in this group stay isolated.
            After startup, the TAP checks compare each cycle against the expected synchronized life cycle enables.
            TCK and TRST_N use the registered TAP enable one `clk_i` cycle later.
            The checks compare TMS and TDI in both scan modes and include the RRAM TAP in the TRST_N check for scan mode.

            For the life cycle, RISC-V and DFT TAPs, the checks derive the expected enables and all request fields independently of both RRAM controls.
            While the latched enable and straps hold, the stability check varies live `lc_hw_debug_en_i` and checks that the RISC-V TAP enable stays constant.
            A cover exercises the live signal turning Off during an enabled JTAG session.
            The hardware-debug NDM case pairs the stability check with the [reset structure check][reset-structure-check].

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Request TCK follows the pad with registered enable 1 in either scan mode: `assert_TapSel_TckFollowsPad` | forward | [REQ_TAP_01a][req-tap-requests] |
            | Request TCK is 0 with registered enable 0 in either scan mode: `assert_TapSel_TckLowWhenIsolated` | forward | [REQ_TAP_01a][req-tap-requests] |
            | Request TMS follows the pad in the same cycle while enabled: `assert_TapSel_TmsFollowsPad` | forward | [REQ_TAP_01b][req-tap-requests] |
            | Request TDI follows the pad in the same cycle while enabled: `assert_TapSel_TdiFollowsPad` | forward | [REQ_TAP_01b][req-tap-requests] |
            | Request TMS is 0 while isolated: `assert_TapSel_TmsLowWhenIsolated` | forward | [REQ_TAP_01c][req-tap-requests] |
            | Request TDI is 0 while isolated: `assert_TapSel_TdiLowWhenIsolated` | forward | [REQ_TAP_01c][req-tap-requests] |
            | Request TRST_N follows the pad with registered enable 1 in functional mode: `assert_TapSel_TrstnFollowsPad` | forward | [REQ_TAP_01d][req-tap-requests] |
            | Request TRST_N is 0 with registered enable 0 in either scan mode: `assert_TapSel_TrstnLowWhenIsolated` | forward | [REQ_TAP_01d][req-tap-requests] |
            | Only the On encoding permits the DFT TAP to be enabled: `assert_TapSel_DftEnableStrictOn` | both | [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | TAP selection outside the NDM reset: `check_TapSelect_TapSelectionOutsideTheNdmReset` | structure | [REQ_TAP_12b][req-life-cycle-enables-and-the-n] |
            | The reset structure and live-enable stability checks together verify that the RISC-V TAP stays enabled through hardware-debug NDM unless a clear or new strap selection intervenes. | structure, stable | [REQ_TAP_12b][req-life-cycle-enables-and-the-n] |
            | The other three TAP enables are independent of each RRAM control: `assert_TapSel_OtherTapsIgnoreRramControls` | both | [REQ_RRAM_06a][req-enable-conditions] |
            | The other three TAP requests are independent of each RRAM control: `assert_TapSel_OtherTapRequestsIgnoreRramControls` | both | [REQ_RRAM_06b][req-enable-conditions] |
            | RISC-V TAP enable holds through live debug changes: `assert_TapSel_RvEnableIgnoresLiveDebug` | stable | [REQ_TAP_12a][req-life-cycle-enables-and-the-n] |
            | TCK and TRST_N use the previous cycle's TAP enable: `assert_TapSel_TckTrstnExtendedOneCycle` | both | [REQ_TAP_01a][req-tap-requests], [REQ_TAP_01d][req-tap-requests] |
            | Selected scan TRST_N equals the system reset: `assert_TapSel_ScanTrstnFromSysRst` | both | [REQ_TAP_13][req-tap-requests] |
            | The scan TRST_N mux selects the system reset before TAP gating: `check_TapSel_ScanTrstnSelectsSysRst` | structure | [REQ_TAP_13][req-tap-requests] |

            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-tap-enable-conditions]: ../doc/fpv/requirements.md#tap-enable-conditions
            [reset-structure-check]: ../doc/fpv/#reset-structure-checks
            [req-tap-requests]: ../doc/fpv/requirements.md#tap-requests
            [req-enable-conditions]: ../doc/fpv/requirements.md#enable-conditions'''
      stage: V2S
      priority: "1"
      tests: []
      features: [
        "REQ_TAP_01a",
        "REQ_TAP_01b",
        "REQ_TAP_01c",
        "REQ_TAP_01d",
        "REQ_TAP_05a",
        "REQ_TAP_12b",
        "REQ_RRAM_06a",
        "REQ_RRAM_06b",
        "REQ_TAP_12a",
        "REQ_TAP_13"
      ]
    }
    {
      name: rram_tap_select
      desc: '''RRAM TAP access requires the straps to be `00`, `RRAM_JTAG_SEL` to be `MuBi4True` and synchronized `lc_nvm_debug_en_i` to be On.
            The testpoint compares the RRAM TAP enable with a model based on these controls.
            It varies each control independently and exercises all encodings of the selector and synchronized NVM enable.
            It also varies `lc_check_byp_en_i` and the latched debug enable with the RRAM TAP enabled and with it isolated.
            The `tap_select` checks vary both RRAM controls while observing the other TAP enables and requests.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Request TCK follows the pad with registered enable 1 in either scan mode: `assert_RramTapSel_TckFollowsPad` | forward | [REQ_RRAM_09a][req-requests-to-the-rram-tap] |
            | Request TCK is 0 with registered enable 0 in either scan mode: `assert_RramTapSel_TckLowWhenIsolated` | forward | [REQ_RRAM_09a][req-requests-to-the-rram-tap] |
            | Request TMS follows the pad in the same cycle while enabled: `assert_RramTapSel_TmsFollowsPad` | forward | [REQ_RRAM_01a][req-requests-to-the-rram-tap] |
            | Request TDI follows the pad in the same cycle while enabled: `assert_RramTapSel_TdiFollowsPad` | forward | [REQ_RRAM_01a][req-requests-to-the-rram-tap] |
            | Request TMS is 0 while isolated: `assert_RramTapSel_TmsLowWhenIsolated` | forward | [REQ_RRAM_01b][req-requests-to-the-rram-tap] |
            | Request TDI is 0 while isolated: `assert_RramTapSel_TdiLowWhenIsolated` | forward | [REQ_RRAM_01b][req-requests-to-the-rram-tap] |
            | Request TRST_N follows the pad with registered enable 1 in functional mode: `assert_RramTapSel_TrstnFollowsPad` | forward | [REQ_RRAM_09b][req-requests-to-the-rram-tap] |
            | Request TRST_N is 0 with registered enable 0 in either scan mode: `assert_RramTapSel_TrstnLowWhenIsolated` | forward | [REQ_RRAM_09b][req-requests-to-the-rram-tap] |
            | RRAM enable follows the straps, selector and NVM enable: `assert_RramTapSel_EnableMatchesControls` | both | [REQ_RRAM_04][req-enable-conditions] |
            | RRAM TAP kept enabled through a transition: `assert_RramTapSel_KeptEnabledInTransition` | stable | [REQ_RRAM_07][req-enable-conditions] |
            | `lc_check_byp_en_i` and the latched debug enable leave RRAM selection unchanged: `assert_RramTapSel_EnableIgnoresDebugClear` | stable | [REQ_RRAM_07][req-enable-conditions] |
            | RRAM TAP isolated until an accepted write sets the selector to True: `assert_RramTapSel_IsolatedUntilFirstWrite` | stable | [REQ_RRAM_05][req-enable-conditions] |
            | Reset isolates the RRAM TAP for every strap and life cycle enable value: `assert_RramTapSel_IsolatedAfterReset` | stable | [REQ_RRAM_05][req-enable-conditions] |
            | TCK and TRST_N use the previous cycle's RRAM TAP enable: `assert_RramTapSel_TckTrstnExtendedOneCycle` | both | [REQ_RRAM_09a][req-requests-to-the-rram-tap], [REQ_RRAM_09b][req-requests-to-the-rram-tap] |

            [req-enable-conditions]: ../doc/fpv/requirements.md#enable-conditions
            [req-requests-to-the-rram-tap]: ../doc/fpv/requirements.md#requests-to-the-rram-tap'''
      stage: V2S
      priority: "2"
      tests: []
      features: [
        "REQ_RRAM_09a",
        "REQ_RRAM_01a",
        "REQ_RRAM_01b",
        "REQ_RRAM_09b",
        "REQ_RRAM_04",
        "REQ_RRAM_07",
        "REQ_RRAM_05"
      ]
    }
    {
      name: jtag_pad
      desc: '''When a TAP is enabled, the primary applies the JTAG override to each JTAG pad whose [boundary scan bypass][req-boundary-scan-bypass] is inactive.
            The checks compare output data and output enables on both awake and asleep pads under JTAG control.
            The JTAG pad run disables the inherited assumptions that force deselected RISC-V and DFT TAP responses to zero.
            A cover exercises different responses from the selected and deselected TAPs while the checker observes TDO data and output enable.
            They also check that JTAG selection leaves the pad attribute registers unchanged.

            | Check and planned assertion                                                                        | Kind     | Requirements |
            | -------------------------------------------------------------------------------------------------- | -------- | ------------ |
            | TDO pad output enable follows the enabled TAP response: `assert_JtagPad_TdoOeFollowsEnabledTap`    | both     | [REQ_TAP_06a1][req-the-jtag-pads] |
            | TDO pad output data follows the enabled TAP response: `assert_JtagPad_TdoFollowsEnabledTap`        | both     | [REQ_TAP_06a2][req-the-jtag-pads] |
            | The TCK, TMS, TDI and TRST_N pad output enables are 0: `assert_JtagPad_InPadsNotDriven`            | forward  | [REQ_TAP_07a][req-the-jtag-pads] |
            | The TCK, TMS, TDI and TRST_N pad output data values are 0: `assert_JtagPad_InPadDataZero`          | forward  | [REQ_TAP_07b][req-the-jtag-pads] |
            | The TMS, TDI and TDO pad attributes are 0: `assert_JtagPad_AttrOverride`                           | forward  | [REQ_TAP_08a][req-the-jtag-pads] |
            | All TCK and TRST_N pad attributes are 0: `assert_JtagPad_TckTrstnAttrsZero`                        | forward  | [REQ_TAP_08b][req-the-jtag-pads] |
            | JTAG attribute registers unchanged by a TAP: `assert_JtagPad_AttrRegsUnchangedByTap`               | stable   | [REQ_TAP_09][req-the-jtag-pads] |
            | Stored JTAG pad attributes change only on a write or reset: `assert_JtagPad_AttrChangeOnlyOnWrite` | backward | [REQ_TAP_09][req-the-jtag-pads] |

            [req-boundary-scan-bypass]: ../doc/fpv/requirements.md#boundary-scan-bypass
            [req-the-jtag-pads]: ../doc/fpv/requirements.md#the-jtag-pads'''
      stage: V2S
      priority: "2"
      tests: []
      features: [
        "REQ_TAP_06a1",
        "REQ_TAP_06a2",
        "REQ_TAP_07a",
        "REQ_TAP_07b",
        "REQ_TAP_08a",
        "REQ_TAP_08b",
        "REQ_TAP_09"
      ]
    }
    {
      name: boundary_scan_bypass
      desc: '''The primary's final mux selects each MIO and DIO pad's data, output enable and attributes after retention and JTAG.
            The primary-only run drives `s2p_i` and compares all three outputs with the bypass values when the pad's bypass enable is 1 and with the ordinary path when it is 0.
            For MIO and DIO, covers exercise different data, output enable and attribute values on the two paths.
            They also reach a bypassed pad next to a pad on the ordinary path and a bypass value that differs from the pad's sleep retention value.

            A separate secondary run models the DFT hook drivers at the inputs to the existing gates and buffers.
            The run keeps the RTL life cycle synchronizer, strict On test and attribute masks in place while it varies each pad request independently and exercises all 16 life cycle encodings.
            The assertions check supported and unsupported bypass attribute bits for MIO and DIO pad types that have them.
            The structure checks trace Earl Grey's life cycle DFT enable to the secondary and check the synchronizer's clock and reset there.
            The structure check traces each pad's modeled DFT data and output-enable hooks through the secondary buffers to the matching `s2p_o` fields.
            It also traces each bypass field across the partition interface to the corresponding primary pad.

            The combined open-source wrapper uses the real secondary and its tie-offs.
            In this wrapper, `check_Bscan_OpenSourceHooksTiedLow` traces every hook to 0.
            The output checks compare the pad outputs with the ordinary path even when the synchronized life cycle signal is On.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Final pad data follows its selected path: `assert_Bscan_FinalDataMatchesSelectedPath` | both | [REQ_BSCAN_01a][req-boundary-scan-bypass] |
            | Final pad output enable follows its selected path: `assert_Bscan_FinalOeMatchesSelectedPath` | both | [REQ_BSCAN_01b][req-boundary-scan-bypass] |
            | Final pad attributes follow their selected path: `assert_Bscan_FinalAttrMatchesSelectedPath` | both | [REQ_BSCAN_01c][req-boundary-scan-bypass] |
            | Only synchronized On and the pad's own request enable its bypass: `assert_Bscan_StrictPerPadEnable` | both | [REQ_BSCAN_02a][req-boundary-scan-bypass] |
            | The life cycle DFT enable reaches the secondary synchronizer input: `check_Bscan_TopLifeCycleEnableConnection` | structure | [REQ_BSCAN_02b][req-boundary-scan-bypass] |
            | Each secondary bypass field reaches the matching primary pad: `check_Bscan_PartitionConnections` | structure | [REQ_BSCAN_02c][req-boundary-scan-bypass] |
            | Supported bypass attribute bits equal the requested bits: `assert_Bscan_BypassAttrMatchesWarlMask` | forward | [REQ_BSCAN_05a][req-boundary-scan-bypass] |
            | Unsupported bypass attribute bits are 0: `assert_Bscan_UnsupportedBypassAttrBitsZero` | forward | [REQ_BSCAN_05b][req-boundary-scan-bypass] |
            | Open-source pad data follows the ordinary path even with the life cycle DFT enable On: `assert_Bscan_OpenSourcePassesOrdinaryData` | both | [REQ_BSCAN_01a][req-boundary-scan-bypass] |
            | Open-source pad output enable follows the ordinary path even with the life cycle DFT enable On: `assert_Bscan_OpenSourcePassesOrdinaryOe` | both | [REQ_BSCAN_01b][req-boundary-scan-bypass] |
            | Open-source pad attributes follow the ordinary path even with the life cycle DFT enable On: `assert_Bscan_OpenSourcePassesOrdinaryAttr` | both | [REQ_BSCAN_01c][req-boundary-scan-bypass] |

            The DFT-inserted integration runs the checks in the following table.
            The Pinmux runs model those conditions as [environment assumptions][input-stability-assumption].
            Covers exercise a clamped primary enable and zero requests through modeled Main reset and isolation release.
            They also exercise a JTAG pad excluded from bypass while another pad uses bypass.

            | Requirement                               | Integration owner and check |
            | ----------------------------------------- | --------------------------- |
            | [REQ_BSCAN_03a][req-boundary-scan-bypass] | DFT integration checks that Main isolation clamps each bypass enable at the primary to 0 (`check_Bscan_DftEnableIsolation`). |
            | [REQ_BSCAN_03b][req-boundary-scan-bypass] | DFT integration checks that requests stay at 0 while Main reset is asserted, including after isolation releases (`assert_Bscan_DftEnableZeroThroughReset`). |
            | [REQ_BSCAN_04][req-boundary-scan-bypass]  | DFT integration checks that bypass stays disabled for the controlling TAP's JTAG pads (`assert_Bscan_DftControllingTapPadsExcluded`). |

            [req-boundary-scan-bypass]: ../doc/fpv/requirements.md#boundary-scan-bypass
            [input-stability-assumption]: ../doc/fpv/#environment-assumptions'''
      stage: V2S
      priority: "2"
      tests: []
      features: [
        "REQ_BSCAN_01a",
        "REQ_BSCAN_01b",
        "REQ_BSCAN_01c",
        "REQ_BSCAN_02a",
        "REQ_BSCAN_02b",
        "REQ_BSCAN_02c",
        "REQ_BSCAN_05a",
        "REQ_BSCAN_05b",
        "REQ_BSCAN_03a",
        "REQ_BSCAN_03b",
        "REQ_BSCAN_04"
      ]
    }
    {
% endif
% if topname == "englishbreakfast":
      name: usb_wakeup_ports
      desc: '''The port checks verify the wakeup module's [connections][req-module-ports], including its raw D+ and D- inputs, clock and reset.
            Separate checks compare the module's VBUS input and the secondary lane to usbdev's `sense` input with the value selected by the shared register.
            Both follow the `input_select` rules, including the reset selection through the first accepted write.
            A cover targets a write that selects a pad whose value differs from both the reset constant and another allowed pad's value.

            | Check and planned assertion                                                      | Kind      | Requirements |
            | -------------------------------------------------------------------------------- | --------- | ------------ |
            | D+ pull-up enable input: `assert_UsbWkupPorts_DpPullupEnIn`                      | both      | [REQ_USB_01][req-connections] |
            | D- pull-up enable input: `assert_UsbWkupPorts_DnPullupEnIn`                      | both      | [REQ_USB_01][req-connections] |
            | Suspend request input: `assert_UsbWkupPorts_SuspendReqIn`                        | both      | [REQ_USB_01][req-connections] |
            | Wake acknowledge input: `assert_UsbWkupPorts_WakeAckIn`                          | both      | [REQ_USB_01][req-connections] |
            | D+ pull-up enable output: `assert_UsbWkupPorts_DpPullupEnOut`                    | both      | [REQ_USB_02][req-connections] |
            | D- pull-up enable output: `assert_UsbWkupPorts_DnPullupEnOut`                    | both      | [REQ_USB_02][req-connections] |
            | Bus-not-idle event output: `assert_UsbWkupPorts_BusNotIdleOut`                   | both      | [REQ_USB_02][req-connections] |
            | Bus reset event output: `assert_UsbWkupPorts_BusResetOut`                        | both      | [REQ_USB_02][req-connections] |
            | Sense-lost event output: `assert_UsbWkupPorts_SenseLostOut`                      | both      | [REQ_USB_02][req-connections] |
            | Active state output: `assert_UsbWkupPorts_ActiveOut`                             | both      | [REQ_USB_02][req-connections] |
            | Wake request output: `assert_UsbWkupPorts_WakeReqOut`                            | both      | [REQ_USB_02][req-connections] |
            | The module uses the AON clock: `check_UsbWakeupPorts_ModuleOnTheAonClock`        | structure | [REQ_USB_04][req-connections] |
            | The module uses the AON reset: `check_UsbWakeupPorts_ModuleOnTheAonReset`        | structure | [REQ_USB_04][req-connections] |
            | Module D+ input matches the USB D+ pad input: `assert_UsbWkupPorts_ModuleGetsDp` | both      | [REQ_USB_05a][req-connections] |
            | Module D- input matches the USB D- pad input: `assert_UsbWkupPorts_ModuleGetsDn` | both      | [REQ_USB_05a][req-connections] |

            [req-module-ports]: ../doc/fpv/requirements.md#module-ports
            [req-connections]: ../doc/fpv/requirements.md#connections'''
      stage: V2
      priority: "2"
      tests: []
      features: ["REQ_USB_01", "REQ_USB_02", "REQ_USB_04", "REQ_USB_05a"]
    }
    {
      name: usb_wakeup
      desc: '''Out of reset, a suspend request activates the inactive module and a wake acknowledge deactivates it.
            AON reset clears the active state, wake events and wakeup request.

            The pull-up checks compare each pad enable with its captured value while the module is active, even after the sense-lost event becomes set.
            They capture expected values from an independent model of the synchronized usbdev enables at the activating edge, with the [input stability assumption][input-stability-assumption] in force before the suspend request.
            The VBUS loss cover targets an active module with a captured pull-up high and the corresponding live enable low.

            The checker derives bus activity, SE0 and VBUS loss from D+, D&#8722;, VBUS and the expected pull-up enables.
            It models synchronization and filtering independently.
            While the module is active, it expects a clear event bit to set on the next edge exactly when the corresponding modeled filter output is high.
            When the module is inactive, it clears the event bits at the next edge even if a filter output is high.
            The module requests wakeup while any event is set.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Out of reset, a suspend request activates the inactive module: `assert_UsbWkup_SuspendReqActivates` | forward | [REQ_USB_06a][req-the-active-state] |
            | Out of reset, only a suspend request can activate the module: `assert_UsbWkup_ActivationNeedsSuspendReq` | backward | [REQ_USB_06a][req-the-active-state] |
            | Out of reset, a wake acknowledge deactivates the active module: `assert_UsbWkup_WakeAckDeactivates` | forward | [REQ_USB_06b][req-the-active-state] |
            | Out of reset, only a wake acknowledge can deactivate the module: `assert_UsbWkup_DeactivationNeedsWakeAck` | backward | [REQ_USB_06b][req-the-active-state] |
            | AON reset clears the active state: `assert_UsbWkup_AonResetClearsActive` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the registered bus-not-idle event: `assert_UsbWkup_AonResetClearsBusNotIdle` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the registered bus reset event: `assert_UsbWkup_AonResetClearsBusReset` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the registered sense-lost event: `assert_UsbWkup_AonResetClearsSenseLost` | forward | [REQ_USB_07][req-the-active-state] |
            | AON reset clears the wakeup request: `assert_UsbWkup_AonResetClearsWakeReq` | forward | [REQ_USB_07][req-the-active-state] |
            | D+ pull-up enable passes through while inactive: `assert_UsbWkup_DpPullupPassesWhileInactive` | both | [REQ_USB_06d][req-the-pull-ups] |
            | D- pull-up enable passes through while inactive: `assert_UsbWkup_DnPullupPassesWhileInactive` | both | [REQ_USB_06d][req-the-pull-ups] |
            | D+ pull-up enable matches its captured value while active before sense-lost: `assert_UsbWkup_DpPullupMatchesCaptureBeforeSenseLost` | both | [REQ_USB_06e][req-the-pull-ups] |
            | D- pull-up enable matches its captured value while active before sense-lost: `assert_UsbWkup_DnPullupMatchesCaptureBeforeSenseLost` | both | [REQ_USB_06e][req-the-pull-ups] |
            | D+ pull-up enable retains its captured value while active after sense-lost: `assert_UsbWkup_DpPullupHoldsCaptureAfterSenseLost` | both | [REQ_USB_06k][req-the-pull-ups] |
            | D- pull-up enable retains its captured value while active after sense-lost: `assert_UsbWkup_DnPullupHoldsCaptureAfterSenseLost` | both | [REQ_USB_06k][req-the-pull-ups] |
            | Persistent bus-not-idle condition sets its event while active: `assert_UsbWkup_HeldConditionSetsBusNotIdle` | forward | [REQ_USB_06f1][req-the-wake-events] |
            | Persistent bus reset condition sets its event while active: `assert_UsbWkup_HeldConditionSetsBusReset` | forward | [REQ_USB_06f1][req-the-wake-events] |
            | Persistent sense-lost condition sets its event while active: `assert_UsbWkup_HeldConditionSetsSenseLost` | forward | [REQ_USB_06f1][req-the-wake-events] |
            | AON reset clears the filtered bus-not-idle condition: `assert_UsbWkup_AonResetClearsBusNotIdleFilter` | forward | [REQ_USB_06f4][req-the-wake-events] |
            | AON reset clears the filtered bus reset condition: `assert_UsbWkup_AonResetClearsBusResetFilter` | forward | [REQ_USB_06f4][req-the-wake-events] |
            | AON reset clears the filtered sense-lost condition: `assert_UsbWkup_AonResetClearsSenseLostFilter` | forward | [REQ_USB_06f4][req-the-wake-events] |
            | The bus-not-idle event stays set while active: `assert_UsbWkup_BusNotIdleEventHeldWhileActive` | stable | [REQ_USB_06h1][req-the-wake-events] |
            | The bus reset event stays set while active: `assert_UsbWkup_BusResetEventHeldWhileActive` | stable | [REQ_USB_06h1][req-the-wake-events] |
            | The sense-lost event stays set while active: `assert_UsbWkup_SenseLostEventHeldWhileActive` | stable | [REQ_USB_06h1][req-the-wake-events] |
            | Wake acknowledge while active clears the bus-not-idle event: `assert_UsbWkup_WakeAckClearsBusNotIdleEvent` | forward | [REQ_USB_06h2][req-the-wake-events] |
            | Wake acknowledge while active clears the bus reset event: `assert_UsbWkup_WakeAckClearsBusResetEvent` | forward | [REQ_USB_06h2][req-the-wake-events] |
            | Wake acknowledge while active clears the sense-lost event: `assert_UsbWkup_WakeAckClearsSenseLostEvent` | forward | [REQ_USB_06h2][req-the-wake-events] |
            | The module clears the bus-not-idle event at the next edge while inactive: `assert_UsbWkup_InactiveClearsBusNotIdleEvent` | forward | [REQ_USB_08][req-the-wake-events] |
            | The module clears the bus reset event at the next edge while inactive: `assert_UsbWkup_InactiveClearsBusResetEvent` | forward | [REQ_USB_08][req-the-wake-events] |
            | The module clears the sense-lost event at the next edge while inactive: `assert_UsbWkup_InactiveClearsSenseLostEvent` | forward | [REQ_USB_08][req-the-wake-events] |
            | While active, the module sets the clear bus-not-idle event bit at the next edge if its filtered condition is high: `assert_UsbWkup_FilteredBusNotIdleSetsEventNextEdge` | forward | [REQ_USB_06f2][req-the-wake-events] |
            | The bus-not-idle event rises only if its filtered condition was high in the preceding active cycle: `assert_UsbWkup_BusNotIdleEventOnlyAfterCondition` | backward | [REQ_USB_06f2][req-the-wake-events] |
            | While active, the module sets the clear bus reset event bit at the next edge if its filtered condition is high: `assert_UsbWkup_FilteredBusResetSetsEventNextEdge` | forward | [REQ_USB_06f2][req-the-wake-events] |
            | The bus reset event rises only if its filtered condition was high in the preceding active cycle: `assert_UsbWkup_BusResetEventOnlyAfterCondition` | backward | [REQ_USB_06f2][req-the-wake-events] |
            | While active, the module sets the clear sense-lost event bit at the next edge if its filtered condition is high: `assert_UsbWkup_FilteredSenseLostSetsEventNextEdge` | forward | [REQ_USB_06f2][req-the-wake-events] |
            | The sense-lost event rises only if its filtered condition was high in the preceding active cycle: `assert_UsbWkup_SenseLostEventOnlyAfterCondition` | backward | [REQ_USB_06f2][req-the-wake-events] |
            | Four equal synchronized samples update the filtered bus-not-idle condition: `assert_UsbWkup_EqualSamplesUpdateBusNotIdleFilter` | forward | [REQ_USB_06f3][req-the-wake-events] |
            | The filtered bus-not-idle condition changes only after four equal synchronized samples: `assert_UsbWkup_BusNotIdleFilterChangeNeedsEqualSamples` | backward | [REQ_USB_06f3][req-the-wake-events] |
            | Three equal synchronized samples update the filtered bus reset condition: `assert_UsbWkup_EqualSamplesUpdateBusResetFilter` | forward | [REQ_USB_06f3][req-the-wake-events] |
            | The filtered bus reset condition changes only after three equal synchronized samples: `assert_UsbWkup_BusResetFilterChangeNeedsEqualSamples` | backward | [REQ_USB_06f3][req-the-wake-events] |
            | Three equal synchronized samples update the filtered sense-lost condition: `assert_UsbWkup_EqualSamplesUpdateSenseLostFilter` | forward | [REQ_USB_06f3][req-the-wake-events] |
            | The filtered sense-lost condition changes only after three equal synchronized samples: `assert_UsbWkup_SenseLostFilterChangeNeedsEqualSamples` | backward | [REQ_USB_06f3][req-the-wake-events] |
            | A set USB wake event asserts the wake request: `assert_UsbWkup_EventSetsWakeReq` | forward | [REQ_USB_06j][req-the-wake-events] |
            | The wake request stays low when all three USB wake events are clear: `assert_UsbWkup_NoWakeReqWithoutEvent` | backward | [REQ_USB_06j][req-the-wake-events] |

            [input-stability-assumption]: ../doc/fpv/#environment-assumptions
            [req-the-active-state]: ../doc/fpv/requirements.md#the-active-state
            [req-the-pull-ups]: ../doc/fpv/requirements.md#the-pull-ups
            [req-the-wake-events]: ../doc/fpv/requirements.md#the-wake-events'''
      stage: V2
      priority: "2"
      tests: []
      features: [
        "REQ_USB_06a",
        "REQ_USB_06b",
        "REQ_USB_07",
        "REQ_USB_06d",
        "REQ_USB_06e",
        "REQ_USB_06k",
        "REQ_USB_06f1",
        "REQ_USB_06f4",
        "REQ_USB_06h1",
        "REQ_USB_06h2",
        "REQ_USB_08",
        "REQ_USB_06f2",
        "REQ_USB_06f3",
        "REQ_USB_06j"
      ]
    }
    {
      name: tap_strap_sampling
      desc: '''Pinmux reads the TAP strap pads one `clk_i` cycle after a strap pulse and updates the stored straps in the second cycle.
            [Continuous sampling][req-terms-used-in-the-strap-samp] can also update the stored straps.
            In either case, Pinmux samples strap 1 only when the latched debug enable is On, and each strap holds between its samples.
            The checks exercise the sampling rule for all 16 encodings of the synchronized DFT enable.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Strap 0 takes the first cycle's pad value in the second cycle, regardless of the hold input: `assert_TapStrap_Strap0SampledAtStrapPulse` | forward | [REQ_STRAP_01][req-sampling-at-the-strap-pulse] |
            | With the latched debug enable On, strap 1 takes the first cycle's pad value in the second cycle, regardless of the hold input: `assert_TapStrap_Strap1SampledAtStrapPulse` | forward | [REQ_STRAP_02a][req-sampling-at-the-strap-pulse] |
            | With the latched debug enable Off or invalid, strap 1 holds in the second cycle, regardless of the hold input: `assert_TapStrap_Strap1HeldWithoutDebug` | stable | [REQ_STRAP_02b][req-sampling-at-the-strap-pulse] |
            | Continuous TAP strap sampling: `assert_TapStrap_ContinuousSampling` | both | [REQ_STRAP_03a][req-continuous-sampling], [REQ_STRAP_03b][req-continuous-sampling], [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | TAP straps held between samples: `assert_TapStrap_HeldBetweenSamples` | stable | [REQ_STRAP_05][req-between-samples-and-after-re], [REQ_STRAP_06][req-between-samples-and-after-re], [REQ_TAP_05a][req-life-cycle-enables-and-the-n], [REQ_STRAP_07][req-between-samples-and-after-re] |
            | Override ignored when the parameter is 0: `assert_TapStrap_OverrideIgnored` | forward | [REQ_STRAP_08][req-between-samples-and-after-re] |
            | TAP straps 0 before the first sample: `assert_TapStrap_ZeroBeforeFirstSample` | stable | [REQ_STRAP_06][req-between-samples-and-after-re] |
            | TAP straps outside the NDM reset: `check_TapStrapSampling_TapStrapsOutsideTheNdmReset` | structure | [REQ_STRAP_07][req-between-samples-and-after-re] |

            [req-terms-used-in-the-strap-samp]: ../doc/fpv/requirements.md#terms-used-in-the-strap-sampling-requirements
            [req-sampling-at-the-strap-pulse]: ../doc/fpv/requirements.md#sampling-at-the-strap-pulse
            [req-continuous-sampling]: ../doc/fpv/requirements.md#continuous-sampling
            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-between-samples-and-after-re]: ../doc/fpv/requirements.md#between-samples-and-after-reset'''
      stage: V2S
      priority: "1"
      tests: []
      features: [
        "REQ_STRAP_01",
        "REQ_STRAP_02a",
        "REQ_STRAP_02b",
        "REQ_STRAP_03a",
        "REQ_STRAP_03b",
        "REQ_TAP_05a",
        "REQ_STRAP_05",
        "REQ_STRAP_06",
        "REQ_STRAP_07",
        "REQ_STRAP_08"
      ]
    }
    {
      name: dft_strap_sampling
      desc: '''Pinmux samples the DFT straps one `clk_i` cycle after a strap pulse if synchronized `lc_dft_en_i` is On and the hold input is 0.
            Pinmux drives both sampled values and the valid bit on `dft_strap_test_o`.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | DFT straps sampled at the strap pulse: `assert_DftStrap_SampledAtStrapPulse` | forward | [REQ_DFT_01a][req-sampling], [REQ_DFT_01b][req-sampling], [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | DFT strap output changes only at a sample: `assert_DftStrap_OutChangesOnlyAtSample` | backward | [REQ_DFT_02a][req-between-samples], [REQ_DFT_02b][req-between-samples], [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | A full reset clears the DFT strap bits, which stay 0 until the first sample: `assert_DftStrap_ZeroBeforeFirstSample` | stable | [REQ_DFT_03a][req-between-samples] |
            | A full reset clears the DFT valid bit, which stays 0 until the first sample: `assert_DftStrap_ValidZeroBeforeFirstSample` | stable | [REQ_DFT_03b][req-between-samples] |
            | DFT strap valid bit held until system reset: `assert_DftStrap_ValidHeldUntilFullReset` | stable | [REQ_DFT_02a][req-between-samples] |
            | DFT straps outside the NDM reset: `check_DftStrapSampling_DftStrapsOutsideTheNdmReset` | structure | [REQ_DFT_02a][req-between-samples], [REQ_DFT_02b][req-between-samples] |

            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-sampling]: ../doc/fpv/requirements.md#sampling
            [req-between-samples]: ../doc/fpv/requirements.md#between-samples'''
      stage: V2S
      priority: "2"
      tests: []
      features: [
        "REQ_DFT_01a",
        "REQ_DFT_01b",
        "REQ_TAP_05a",
        "REQ_DFT_02a",
        "REQ_DFT_02b",
        "REQ_DFT_03a",
        "REQ_DFT_03b"
      ]
    }
    {
      name: debug_enable
      desc: '''A debug strap pulse without a clear turns the latched debug enable On in the next `clk_i` cycle.
            A valid clear or assertion of `rst_sys_ni` turns it Off.
            An invalid clear leaves the latched enable Off or invalid in the next cycle.
            It is Off two cycles after the invalid clear unless a debug strap pulse intervenes.
            The reset check traces the latched enable to the system reset, which stays deasserted during the [hardware-debug NDM reset][req-clock-and-reset-domains].

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | System reset sets the latched debug enable Off: `assert_DbgEn_OffAfterFullReset` | forward | [REQ_DBG_08a][req-setting-and-holding] |
            | System reset clears the latched debug enable, which stays Off until the first debug strap pulse: `assert_DbgEn_OffUntilFirstDebugStrapPulse` | stable | [REQ_DBG_08b][req-setting-and-holding] |
            | A debug strap pulse without a clear sets the latched debug enable On in the next cycle: `assert_DbgEn_SampledAtStrapPulse` | forward | [REQ_DBG_01a][req-setting-and-holding], [REQ_TAP_05b][req-life-cycle-enables-and-the-n] |
            | The latched debug enable turns On only after a debug strap pulse without a clear: `assert_DbgEn_OnOnlyAfterStrapPulse` | backward | [REQ_DBG_01b][req-setting-and-holding], [REQ_TAP_05b][req-life-cycle-enables-and-the-n] |
            | A valid clear turns the latched debug enable Off in the next cycle, even if a debug strap pulse occurs with the clear: `assert_DbgEn_OffAfterClear` | forward | [REQ_DBG_03a][req-clearing] |
            | An invalid clear prevents the latched debug enable from being On in the next cycle, even if a debug strap pulse occurs with the clear: `assert_DbgEn_NotOnAfterInvalidClear` | forward | [REQ_DBG_03b][req-clearing] |
            | Off two cycles after an invalid clear: `assert_DbgEn_OffAfterInvalidClear` | forward | [REQ_DBG_03c][req-clearing] |
            | Latched debug enable held between strap pulses: `assert_DbgEn_HeldBetweenStrapPulses` | forward, stable | [REQ_DBG_02a1][req-setting-and-holding] |
            | Invalid latched debug enable turns Off: `assert_DbgEn_InvalidTurnsOff` | forward | [REQ_DBG_02a2][req-setting-and-holding], [REQ_DBG_02b][req-setting-and-holding] |
            | Latched debug enable output encoding: `assert_DbgEn_OutEncoding` | legal, forward | [REQ_DBG_07a][req-output], [REQ_DBG_07b][req-output] |
            | Latched debug enable outside the NDM reset: `check_DebugEnable_LatchedDebugEnableOutsideTheNdmReset` | structure | [REQ_DBG_02b][req-setting-and-holding] |

            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-clock-and-reset-domains]: ../doc/fpv/requirements.md#clock-and-reset-domains
            [req-setting-and-holding]: ../doc/fpv/requirements.md#setting-and-holding
            [req-clearing]: ../doc/fpv/requirements.md#clearing
            [req-output]: ../doc/fpv/requirements.md#output'''
      stage: V2S
      priority: "1"
      tests: []
      features: [
        "REQ_DBG_08a",
        "REQ_DBG_08b",
        "REQ_DBG_01a",
        "REQ_TAP_05b",
        "REQ_DBG_01b",
        "REQ_DBG_03a",
        "REQ_DBG_03b",
        "REQ_DBG_03c",
        "REQ_DBG_02a1",
        "REQ_DBG_02a2",
        "REQ_DBG_02b",
        "REQ_DBG_07a",
        "REQ_DBG_07b"
      ]
    }
    {
      name: tap_select
      desc: '''The primary routes the request to the life cycle, RISC-V or DFT TAP when the straps select that TAP and its [enable conditions][req-tap-enable-conditions] hold.
            The other TAPs in this group stay isolated.
            After startup, the TAP checks compare each cycle against the expected synchronized life cycle enables.
            TCK and TRST_N use the registered TAP enable one `clk_i` cycle later.
            The checks compare TMS and TDI in both scan modes.

            While the latched enable and straps hold, the stability check varies live `lc_hw_debug_en_i` and checks that the RISC-V TAP enable stays constant.
            A cover exercises the live signal turning Off during an enabled JTAG session.
            The hardware-debug NDM case pairs the stability check with the [reset structure check][reset-structure-check].

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Request TCK follows the pad with registered enable 1 in either scan mode: `assert_TapSel_TckFollowsPad` | forward | [REQ_TAP_01a][req-tap-requests] |
            | Request TCK is 0 with registered enable 0 in either scan mode: `assert_TapSel_TckLowWhenIsolated` | forward | [REQ_TAP_01a][req-tap-requests] |
            | Request TMS follows the pad in the same cycle while enabled: `assert_TapSel_TmsFollowsPad` | forward | [REQ_TAP_01b][req-tap-requests] |
            | Request TDI follows the pad in the same cycle while enabled: `assert_TapSel_TdiFollowsPad` | forward | [REQ_TAP_01b][req-tap-requests] |
            | Request TMS is 0 while isolated: `assert_TapSel_TmsLowWhenIsolated` | forward | [REQ_TAP_01c][req-tap-requests] |
            | Request TDI is 0 while isolated: `assert_TapSel_TdiLowWhenIsolated` | forward | [REQ_TAP_01c][req-tap-requests] |
            | Request TRST_N follows the pad with registered enable 1 in functional mode: `assert_TapSel_TrstnFollowsPad` | forward | [REQ_TAP_01d][req-tap-requests] |
            | Request TRST_N is 0 with registered enable 0 in either scan mode: `assert_TapSel_TrstnLowWhenIsolated` | forward | [REQ_TAP_01d][req-tap-requests] |
            | Only the On encoding permits the DFT TAP to be enabled: `assert_TapSel_DftEnableStrictOn` | both | [REQ_TAP_05a][req-life-cycle-enables-and-the-n] |
            | TAP selection outside the NDM reset: `check_TapSelect_TapSelectionOutsideTheNdmReset` | structure | [REQ_TAP_12b][req-life-cycle-enables-and-the-n] |
            | The reset structure and live-enable stability checks together verify that the RISC-V TAP stays enabled through hardware-debug NDM unless a clear or new strap selection intervenes. | structure, stable | [REQ_TAP_12b][req-life-cycle-enables-and-the-n] |
            | RISC-V TAP enable holds through live debug changes: `assert_TapSel_RvEnableIgnoresLiveDebug` | stable | [REQ_TAP_12a][req-life-cycle-enables-and-the-n] |
            | TCK and TRST_N use the previous cycle's TAP enable: `assert_TapSel_TckTrstnExtendedOneCycle` | both | [REQ_TAP_01a][req-tap-requests], [REQ_TAP_01d][req-tap-requests] |
            | Selected scan TRST_N equals the system reset: `assert_TapSel_ScanTrstnFromSysRst` | both | [REQ_TAP_13][req-tap-requests] |
            | The scan TRST_N mux selects the system reset before TAP gating: `check_TapSel_ScanTrstnSelectsSysRst` | structure | [REQ_TAP_13][req-tap-requests] |

            [req-life-cycle-enables-and-the-n]: ../doc/fpv/requirements.md#life-cycle-enables-and-the-ndm-reset
            [req-tap-enable-conditions]: ../doc/fpv/requirements.md#tap-enable-conditions
            [reset-structure-check]: ../doc/fpv/#reset-structure-checks
            [req-tap-requests]: ../doc/fpv/requirements.md#tap-requests'''
      stage: V2S
      priority: "1"
      tests: []
      features: [
        "REQ_TAP_01a",
        "REQ_TAP_01b",
        "REQ_TAP_01c",
        "REQ_TAP_01d",
        "REQ_TAP_05a",
        "REQ_TAP_12b",
        "REQ_TAP_12a",
        "REQ_TAP_13"
      ]
    }
    {
      name: jtag_pad
      desc: '''When a TAP is enabled, the primary applies the JTAG override to each JTAG pad whose boundary scan bypass is inactive.
            The checks compare output data and output enables on both awake and asleep pads under JTAG control.
            The JTAG pad run disables the inherited assumptions that force deselected RISC-V and DFT TAP responses to zero.
            A cover exercises different responses from the selected and deselected TAPs while the checker observes TDO data and output enable.
            They also check that JTAG selection leaves the pad attribute registers unchanged.

            | Check and planned assertion                                                                        | Kind     | Requirements |
            | -------------------------------------------------------------------------------------------------- | -------- | ------------ |
            | TDO pad output enable follows the enabled TAP response: `assert_JtagPad_TdoOeFollowsEnabledTap`    | both     | [REQ_TAP_06a1][req-the-jtag-pads] |
            | TDO pad output data follows the enabled TAP response: `assert_JtagPad_TdoFollowsEnabledTap`        | both     | [REQ_TAP_06a2][req-the-jtag-pads] |
            | The TCK, TMS, TDI and TRST_N pad output enables are 0: `assert_JtagPad_InPadsNotDriven`            | forward  | [REQ_TAP_07a][req-the-jtag-pads] |
            | The TCK, TMS, TDI and TRST_N pad output data values are 0: `assert_JtagPad_InPadDataZero`          | forward  | [REQ_TAP_07b][req-the-jtag-pads] |
            | The TMS, TDI and TDO pad attributes are 0: `assert_JtagPad_AttrOverride`                           | forward  | [REQ_TAP_08a][req-the-jtag-pads] |
            | All TCK and TRST_N pad attributes are 0: `assert_JtagPad_TckTrstnAttrsZero`                        | forward  | [REQ_TAP_08b][req-the-jtag-pads] |
            | JTAG attribute registers unchanged by a TAP: `assert_JtagPad_AttrRegsUnchangedByTap`               | stable   | [REQ_TAP_09][req-the-jtag-pads] |
            | Stored JTAG pad attributes change only on a write or reset: `assert_JtagPad_AttrChangeOnlyOnWrite` | backward | [REQ_TAP_09][req-the-jtag-pads] |

            [req-the-jtag-pads]: ../doc/fpv/requirements.md#the-jtag-pads'''
      stage: V2S
      priority: "2"
      tests: []
      features: [
        "REQ_TAP_06a1",
        "REQ_TAP_06a2",
        "REQ_TAP_07a",
        "REQ_TAP_07b",
        "REQ_TAP_08a",
        "REQ_TAP_08b",
        "REQ_TAP_09"
      ]
    }
    {
% endif
      name: reset_state
      desc: '''From assertion of the primary's `rst_ni` through each selector's first accepted write, the checker observes the reset route at the mux that owns it.
            The output reset check observes each pad under normal routing.
% if topname != "darjeeling":
            The configuration check verifies that no Earl Grey input selector resets to a JTAG pad, so the override case in `REQ_IN_06b` is unreachable in this configuration.
% endif

            Alongside the startup and update checks, the structural check traces the primary's selectors, attributes, locks and sleep status to `rst_ni`.
            For `REQ_REG_01d`, the checker also examines the update logic to see whether system or AON reset can change a field in the absence of an accepted or hardware write.

            | Check and planned assertion | Kind | Requirements |
            | --- | --- | ------------ |
            | Post-reset input selection: `assert_ResetState_PostResetInSel` | both, stable | [REQ_IN_06a][req-post-reset-selection], [REQ_IN_06c][req-post-reset-selection] |
% if topname != "darjeeling":
            | No Earl Grey input selector resets to a JTAG pad: `check_ResetState_NoJtagInputResetRoute` | structure | [REQ_IN_06b][req-post-reset-selection] |
% endif
            | Post-reset output selection: `assert_ResetState_PostResetOutSel` | both, stable | [REQ_OUT_04a1][req-post-reset-output-selection], [REQ_OUT_04a2][req-post-reset-output-selection], [REQ_OUT_04b1][req-post-reset-output-selection] |
            | Output 0 after reset for pads with no default: `assert_ResetState_NoDefaultOutZero` | stable | [REQ_OUT_04b2][req-post-reset-output-selection] |
            | Primary fields hold through other resets: check reset and update paths against the field update rules | structure, stable | [REQ_REG_01d][req-register-fields] |
% if topname != "darjeeling":
            | Registers outside the system and AON resets: `check_ResetState_RegistersOutsideTheSystemAndAonResets` | structure | [REQ_SLP_05a][req-clearing-the-status-bit], [REQ_REG_01d][req-register-fields], [REQ_LOCK_01b][req-regwens], [REQ_TAP_09][req-the-jtag-pads] |

            [req-clearing-the-status-bit]: ../doc/fpv/requirements.md#clearing-the-status-bit
            [req-register-fields]: ../doc/fpv/requirements.md#register-fields
            [req-the-jtag-pads]: ../doc/fpv/requirements.md#the-jtag-pads
            [req-post-reset-selection]: ../doc/fpv/requirements.md#post-reset-selection
            [req-post-reset-output-selection]: ../doc/fpv/requirements.md#post-reset-output-selection
            [req-regwens]: ../doc/fpv/requirements.md#regwens'''
% endif
% if topname == "darjeeling":
            | Registers outside the system and AON resets: `check_ResetState_RegistersOutsideTheSystemAndAonResets` | structure | [REQ_SLP_05a][req-clearing-the-status-bit], [REQ_REG_01d][req-register-fields], [REQ_LOCK_01b][req-regwens] |

            [req-clearing-the-status-bit]: ../doc/fpv/requirements.md#clearing-the-status-bit
            [req-register-fields]: ../doc/fpv/requirements.md#register-fields
            [req-post-reset-selection]: ../doc/fpv/requirements.md#post-reset-selection
            [req-post-reset-output-selection]: ../doc/fpv/requirements.md#post-reset-output-selection
            [req-regwens]: ../doc/fpv/requirements.md#regwens'''
% endif
      stage: V2
      priority: "2"
      tests: []
% if topname != "darjeeling":
      features: [
        "REQ_IN_06a",
        "REQ_IN_06c",
        "REQ_OUT_04a1",
        "REQ_OUT_04a2",
        "REQ_OUT_04b1",
        "REQ_OUT_04b2",
        "REQ_SLP_05a",
        "REQ_REG_01d",
        "REQ_LOCK_01b",
        "REQ_TAP_09",
        "REQ_IN_06b"
      ]
% endif
% if topname == "darjeeling":
      features: [
        "REQ_IN_06a",
        "REQ_IN_06c",
        "REQ_OUT_04a1",
        "REQ_OUT_04a2",
        "REQ_OUT_04b1",
        "REQ_OUT_04b2",
        "REQ_SLP_05a",
        "REQ_REG_01d",
        "REQ_LOCK_01b"
      ]
% endif
    }
    {
      name: register_block
      desc: '''The [CSR checker][csr-checker] builds on the `fpv_csr_rw` checks that reggen generates.
% if topname == "earlgrey":
            It checks reset values, field access, locks and error responses in the primary, where both partitions' selectors and locks reside.
% endif
% if topname != "earlgrey":
            It checks reset values, field access, locks and error responses in the primary, where the selectors and locks reside.
% endif

            | Requirement | Planned check |
            | --- | ------------- |
            | [REQ_REG_01a][req-register-fields] | Compare stored fields with their reset values. |
            | [REQ_REG_01b1][req-register-fields] | Check that each accepted write updates the field as its access type specifies when hardware does not write the field in the same cycle. |
            | [REQ_REG_01b2][req-register-fields] | Use `wakeup_sync` to check that an accepted write reaches the AON copy within the response bound. |
            | [REQ_REG_01b3][req-register-fields] | On arrival at the AON copy, `wakeup_sync` compares the field with the expected value from its access type and the priority of any simultaneous hardware write. |
            | [REQ_REG_01b4][req-register-fields] | When software and hardware write a field together, check that the result follows its access type and update priority. |
            | [REQ_REG_01c][req-register-fields] | Compare successful read responses with field access rules. |
            | [REQ_BUS_02a][req-tl-ul-responses] | The `tlul_bus` checker matches each error response to its request and evaluates the error conditions from that request and the register map. |
            | [REQ_BUS_10a][req-error-conditions] | Expect errors for unsupported opcodes. |
            | [REQ_BUS_10b1][req-error-conditions], [REQ_BUS_10b2][req-error-conditions], [REQ_BUS_10b3][req-error-conditions] | Expect errors for illegal size, alignment or masks. |
            | [REQ_BUS_10c][req-error-conditions] | Expect an error when a subword write uses an address that is not word aligned. |
            | [REQ_BUS_10d][req-error-conditions] | Expect an error if a write omits any byte enable from byte 0 through the byte containing the highest field bit. |
            | [REQ_BUS_10e][req-error-conditions] | Expect errors when the low address bits select an unmapped word. |
            | [REQ_BUS_10f][req-error-conditions] | Expect errors for instruction type encodings other than `MuBi4False`. |
            | [REQ_BUS_11][req-writes-with-an-error-respons] | Use `tlul_bus` and CSR checks to exclude software updates on rejected writes. |
            | [REQ_LOCK_01a][req-regwens] | Check that primary reset sets each REGWEN's `EN` bit to 1. |
            | [REQ_LOCK_01b][req-regwens] | Check that an accepted write of 0 to a REGWEN locks all of its protected registers. |
            | [REQ_LOCK_01b][req-regwens] | Check that the REGWEN stays at 0 until primary reset and use `reset_state` to trace its reset connection. |
            | [REQ_LOCK_01c][req-regwens] | Check that writing 1 to a cleared REGWEN leaves its `EN` bit at 0. |
            | [REQ_LOCK_02][req-locked-down-registers] | Check that writes leave locked registers unchanged. |

            [req-register-fields]: ../doc/fpv/requirements.md#register-fields
            [req-locked-down-registers]: ../doc/fpv/requirements.md#locked-down-registers
            [req-error-conditions]: ../doc/fpv/requirements.md#error-conditions
            [req-tl-ul-responses]: ../doc/fpv/requirements.md#tl-ul-responses
            [req-writes-with-an-error-respons]: ../doc/fpv/requirements.md#writes-with-an-error-response
            [req-regwens]: ../doc/fpv/requirements.md#regwens
            [csr-checker]: ../doc/fpv/#csr-checker'''
      stage: V2
      priority: "2"
      tests: []
      features: [
        "REQ_REG_01a",
        "REQ_REG_01b1",
        "REQ_REG_01b2",
        "REQ_REG_01b3",
        "REQ_REG_01b4",
        "REQ_REG_01c",
        "REQ_BUS_02a",
        "REQ_BUS_10a",
        "REQ_BUS_10b1",
        "REQ_BUS_10b2",
        "REQ_BUS_10b3",
        "REQ_BUS_10c",
        "REQ_BUS_10d",
        "REQ_BUS_10e",
        "REQ_BUS_10f",
        "REQ_BUS_11",
        "REQ_LOCK_01a",
        "REQ_LOCK_01b",
        "REQ_LOCK_01c",
        "REQ_LOCK_02"
      ]
    }
  ]
}
