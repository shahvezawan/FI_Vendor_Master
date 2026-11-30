# Vendor master report and Adobe Form

The implementation targets classic ABAP and SAP GUI on SAP S/4HANA on-premise or private edition. Create the objects in the development system under your transportable customer package. Adobe Document Services (ADS) must be configured for the form preview.

| Object | Technical name | Purpose |
|---|---|---|
| SE11 structure | `ZSFI_VENDOR_FORM` | Common output fields and Adobe interface data |
| Executable program | `ZFI_VENDOR_MASTER` | Shared retrieval, ALV and Adobe driver |
| SFP interface | `ZIF_FI_VENDOR_MASTER` | Receives one vendor and bank account |
| SFP form | `ZFI_VENDOR_MASTER` | Vendor master print layout |
| SE93 report transaction | `ZFI_VEND_ALV` | ALV, selection screen `1000` |
| SE93 report transaction | `ZFI_VEND_FORM` | Adobe Form, selection screen `0200` |

## 1. Create the SE11 structure

Create `ZSFI_VENDOR_FORM` as a structure. On the **Components** tab, choose **Predefined Type**, leave **Component Type** blank, and enter the **Data Type** and **Length** below. Then activate the structure. [SAP SE11 structure setup](https://help.sap.com/saphelp_snc70/helpdata/EN/90/8d7310b1af11d194f600a0c929b3c3/content.htm?no_cache=true)

The layout binds to 14 of these fields. The report defines Bank Country (`LFBK-BANKS`) and Bank Key (`LFBK-BANKL`) in its local output type for the ALV and account prompt.

| Component | Component Type | Data Type | Length | Value |
|---|---|---|---:|---|
| `VENDOR_CODE` | Blank | `CHAR` | 10 | `LFA1-LIFNR` in SAP display format |
| `VENDOR_NAME` | Blank | `CHAR` | 143 | Populated lines of `LFA1-NAME1` through `NAME4` |
| `CNIC_NTN` | Blank | `CHAR` | 60 | BP tax category `PK5` |
| `STRN` | Blank | `CHAR` | 60 | BP tax category `PK4` |
| `MAILING_ADDRESS` | Blank | `CHAR` | 320 | Formatted vendor mailing address |
| `CITY` | Blank | `CHAR` | 40 | Vendor city |
| `CONTACT_NUMBER` | Blank | `CHAR` | 30 | Vendor phone number |
| `EMAIL_ADDRESS` | Blank | `CHAR` | 241 | Vendor email address |
| `BANK_NAME` | Blank | `CHAR` | 60 | `BNKA-BANKA` |
| `BANK_ACCOUNT` | Blank | `CHAR` | 35 | `LFBK-BANKN`, with leading zeros preserved |
| `IBAN` | Blank | `CHAR` | 34 | Matched `TIBAN-IBAN`, valid on the run date |
| `ACCOUNT_TITLE` | Blank | `CHAR` | 60 | `LFBK-KOINH` |
| `COMPANY_CODE` | Blank | `CHAR` | 4 | Selected `LFB1-BUKRS` |
| `PRINT_DATE` | Blank | `CHAR` | 10 | SAP system date in `DD/MM/YYYY` |
| `BLOCK_TEXT` | Blank | `CHAR` | 80 | Posting-block sentence, or blank |
| `BANK_TYPE` | Blank | `CHAR` | 4 | `LFBK-BVTYP` |

## 2. Create the ABAP report

In SE38 or ADT, create executable program `ZFI_VENDOR_MASTER` under standard ABAP. Paste the source from [zfi_vendor_master.prog.abap](zfi_vendor_master.prog.abap). In **Text Elements → Selection Texts**, maintain the following labels. Run the ABAP syntax check and activate.

| Selection field | Label |
|---|---|
| `P_BUKRS` | Company Code |
| `S_LIFNR` | Vendor Code |
| `P_FBUK` | Company Code |
| `S_FLIFNR` | Vendor Code |

Each selection screen shows **Company Code** and **Vendor Code From / To**. Enter or select a company code. F4 uses SAP search help `H_T001` for Company Code and `KRED` for both vendor bounds. A range includes both bounds and uses SAP's vendor number format, including ALPHA conversion for numeric vendor codes. Enter From alone to select one vendor. [SAP selection-screen search help](https://help.sap.com/saphelp_ewm900/helpdata/en/4a/44b2db954c0453e10000000a421937/content.htm?no_cache=true) · [SAP F4 value return](https://help.sap.com/docs/ABAP_PLATFORM_NEW/f68e489816e043f1add91d69a6842931/4a439fcb5a503f04e10000000a421937.html?locale=en-US&version=LATEST)

- **ALV** supports multiple selections and displays one row per bank account. A blank vendor selection runs the ALV for all displayable vendors in the selected company code.
- **Adobe Form** requires From and accepts one inclusive range. A To value below From is rejected. Vendors within the range must be extended to the selected company code and displayable by the user. The report processes them in vendor code order.

## 3. Create the SFP interface and form

Log on to the SAP development system in English (`EN`) before creating or changing this form. SFP uses the logon language as the original language when a form is created and expects a saved layout in that language. [SAP form original language and translations](https://help.sap.com/saphelp_autoid2007/helpdata/en/4d/517e97964d48f49e454de85f67c706/content.htm?no_cache=true)

1. In SFP, create the **ABAP Dictionary-based** interface `ZIF_FI_VENDOR_MASTER`. Add the import parameter `IS_VENDOR` with typing `TYPE` and associated type `ZSFI_VENDOR_FORM`. Activate the interface.
2. Create or open form `ZFI_VENDOR_MASTER` in **Change** mode and use interface `ZIF_FI_VENDOR_MASTER`. In **Properties**, select `XFA` as the layout technology and **Standard Layout** as the layout type. In **Context**, add `IS_VENDOR` from the interface as a structure, keeping its name and components active. Save the form. [SAP Form Builder setup](https://help.sap.com/docs/ABAP_PLATFORM_NEW/e0e3d14ea0214efc82251725ba84c4a1/1fc0f297c9144174b452f42981c43f7b.html)
3. In the SFP form editor, choose **Utilities → Upload/Download → Upload Layout** and select [ZFI_VENDOR_MASTER.xdp](ZFI_VENDOR_MASTER.xdp). Open **Layout**, confirm that the title and vendor table appear, and save the form in SFP. [SAP XDP layout upload example](https://community.sap.com/t5/technology-blog-posts-by-sap/generate-custom-legal-certificates-in-sap-drc/ba-p/13641351/page/2)
4. Check **Object → Binding** against the SFP **Data View**. Each form field is bound to `$record.IS_VENDOR.<COMPONENT>`. If the generated data root differs on your SAP release, rebind to the matching `IS_VENDOR` child through Data View. Include `PRINT_DATE` and `BLOCK_TEXT` in the check. `BLOCK_TEXT` is blank for an unblocked vendor and prints immediately above the footer when populated.
5. Reopen the form in the English session and verify that the layout still appears. Activate the form, then use **SFP → Test** with sample values in `IS_VENDOR`. Check that the values, date and optional block sentence appear. If the template opens with empty values, verify the bindings against the generated schema before testing the driver.

If SFP reports **No layout exists in original language EN**, repeat the layout upload and save in an English session on the existing form. If the upload command is unavailable but **Layout** opens Designer, replace the `<template>` packet in the SFP-managed **XML Source** with the `<template>` packet from the supplied XDP, keeping any SFP-generated data connection packets. Return to **Design View**, verify the form, then save from SFP. If Designer fails to open from **Layout**, check the Adobe LiveCycle Designer for SAP installation on the SAP GUI workstation. [SAP Designer integration](https://help.sap.com/saphelp_autoid2007/helpdata/en/1c/e8b9a4c1aa4d1b815f005bb1856577/content.htm?no_cache=true) · [SAP Designer installation notes](https://help.sap.com/docs/SUPPORT_CONTENT/interactiveforms/3353526335.html?locale=en-US)

The driver uses standard ADS print preview and gets the output device from SAP spool defaults. If SAP cannot resolve a device, select one in the standard print dialog after execution. [SAP print defaults](https://help.sap.com/saphelp_gbt10/helpdata/en/4a/4de459c5e51cbbe10000000a42189c/content.htm?no_cache=true) · [SAP output parameters](https://help.sap.com/saphelp_gbt10/helpdata/EN/32/49e1699ba14a32942c5f03f4776758/content.htm?no_cache=true)

For the Adobe Form, the report selects one bank account per vendor before opening the print request. It prompts only for vendors with multiple accounts and shows the vendor code in the prompt. Cancelling a bank selection exits the run before output. The driver then calls the Adobe Form once per vendor in one SAP print request, passing one `IS_VENDOR` structure on each call. [SAP multiple forms in one print request](https://help.sap.com/saphelp_gbt10/helpdata/en/4a/a19465acd5007fe10000000a42189c/content.htm?no_cache=true)

## 4. Create the two SE93 transactions

Use **Program and selection screen (report transaction)** for both entries. Keep the selection screen enabled and use program `ZFI_VENDOR_MASTER`.

| Transaction | Screen | Suggested short text |
|---|---|---|
| `ZFI_VEND_ALV` | `1000` | Vendor Master ALV |
| `ZFI_VEND_FORM` | `0200` | Vendor Master Form |

The report uses `ZFI_VEND_FORM` to select the form path. If you rename that transaction, update `GC_FORM_TCODE` in the source. [SAP report transactions](https://help.sap.com/saphelp_snc70/helpdata/en/43/0f4c879f2d6f41e10000000a422035/content.htm?no_cache=true)

Assign the two transaction codes to the intended PFCG role. The report checks display activity `03` for `F_LFA1_GEN`, `F_LFA1_BUK` and `F_LFA1_GRP`. It checks `F_LFA1_BEK` and `B_BUPA_GRP` where the corresponding master-data authorization groups are populated. Unauthorized vendor rows are omitted from the ALV. The form transaction reports authorization failure for a vendor it cannot display. [SAP supplier and BP display authorization groups](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/05a5505cc81943fb9d01e84cb2e135ef/81409546752741279e63c7d4361b4cad.html)

## 5. Verify in SAP development or QA

| Check | Expected result |
|---|---|
| Open each transaction and press F4 in Company Code, Vendor Code From and Vendor Code To | Each F4 selection fills its own input. Company Code is required. |
| Run the Adobe Form for an inclusive range with a mix of blocked and unblocked vendors | Both matching endpoints and eligible vendors between them appear in vendor-code order in one SAP print request. Each form shows the correct account and company-code posting-block status for that vendor. |
| Run the Adobe Form with From alone, equal bounds, reversed bounds or an empty result | From alone and equal bounds return one matching vendor. Reversed bounds are rejected. A range with no displayable matches produces a message without opening a print request. |
| Same vendor extended to two company codes, one with `LFB1-SPERR = X` | ALV checkbox and form sentence appear only for the blocked company code. A central posting block alone leaves them clear. |
| Vendor has no record in the selected company code | No ALV row. The form transaction displays the missing company-code extension message. |
| Vendor has two bank accounts | Two ALV rows. The form prompts for one account and displays that record's bank name, account number, IBAN and title. Cancelling exits before the form opens. |
| Vendor has one or zero bank accounts | A sole account is selected automatically. With zero accounts, both outputs display the vendor with blank bank fields. |
| BP categories `PK5` and `PK4` | Compare the output with BP maintenance. Test a missing category and a tax number stored in `TAXNUMXL`. |
| Default and date-dependent phone or email | Compare with the current organization-level contact values on the BP. When no email is flagged as default, a sole active email is used. |
| Conventional IBAN and, if used, IBAN-only account | Confirm the conventional bank number preserves leading zeros. For a CVI-synchronized IBAN-only record with SAP's `<IBAN>` placeholder, the domestic account field is blank and the IBAN prints. |
| Long address, beneficiary name and email | Confirm that all lines fit on the positioned A4 layout in ADS. Adjust field heights in Designer if a production value exceeds the printed space. |
| User has display access to some vendors only | The ALV contains only permitted vendors. An unauthorized company code or form request is rejected. |

The report uses the specific vendor and company-code master record for `LFB1-SPERR`. Both tax numbers use the linked BP from `CVI_VEND_LINK` and `BUT000`. `DFKKBPTAXNUM-TAXNUMXL` takes precedence over `TAXNUM` when populated. Missing lookups display as blank. Bank rows use `LFBK` and match IBAN through bank country, bank key, account number and control key. [SAP posting-block fields](https://help.sap.com/docs/SAP_BUSINESS_INTEGRITY_SCREENING/fb4b24fa467c4339ae45ab035e625787/c46c7353377ff37ae10000000a44176d.html) · [SAP BP tax number storage](https://userapps.support.sap.com/sap/support/knowledge/en/3391943) · [SAP IBAN and CVI storage](https://community.sap.com/t5/enterprise-resource-planning-blog-posts-by-sap/sap-s-4hana-business-partner-handling-of-iban-with-cvi/ba-p/13439633)
