# SAP Vendor Master Report and Adobe Form

This ABAP development provides two ways to view vendor master data in SAP S/4HANA on-premise or private edition.

| Transaction | Output |
|---|---|
| `ZFI_VEND_ALV` | ALV grid with one row per bank account and a read-only posting-block checkbox |
| `ZFI_VEND_FORM` | Adobe Form print preview with one form per vendor in the selected range |

Both transactions accept a company code and an inclusive vendor-code range with F4 search help. The posting block reflects the vendor's status in the selected company code. The report reads CNIC / NTN and STRN from Business Partner tax categories `PK5` and `PK4`, respectively.

## Install in SAP

Follow the [SAP setup and test guide](SAP-setup.md) to create the SE11 structure, executable report, SFP interface and form, and SE93 transactions. Adobe Document Services is required for form preview.

- [ABAP report](zfi_vendor_master.prog.abap)
- [Adobe Form layout](ZFI_VENDOR_MASTER.xdp)
