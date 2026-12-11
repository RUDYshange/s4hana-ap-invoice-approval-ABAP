# ZFI Invoice Approval & AP Aging — SAP S/4HANA ABAP Project

Interactive browser demo for the ZFI invoice approval project.

[Open the live demo](https://rudyshange.github.io/s4hana-ap-invoice-approval-ABAP/)

[ZFI Invoice Approval Mockup.pdf](https://github.com/user-attachments/files/36214051/ZFI.Invoice.Approval.Mockup.pdf)




The demo includes invoice capture, approval and rejection, payment runs, vendor maintenance, and an aging report. It uses sample data only; changes are stored in the current browser and are not connected to an SAP system or backend.

The GitHub Pages workflow publishes `Vendor Invoice Approval.html` from the `main` branch.



A portfolio project that combines **modern ABAP development** with **SAP Finance (FI-AP)** know-how.
Accounts payable clerks capture vendor invoices, a finance manager approves or rejects them
(with a four-eyes control), payments are tracked, and open liabilities are analysed in an
**AP aging** view (Not due / 1–30 / 31–60 / 61–90 / 90+ days).

## What it demonstrates

| Area | Skill shown |
|---|---|
| **RAP (ABAP RESTful Application Programming Model)** | Managed business object, strict mode 2, ETag, numbering, determinations, validations, actions with parameters, dynamic feature control |
| **CDS view entities** | Root/projection views, associations, calculated fields (`dats_days_between`, `case`), criticality, text and value-help annotations, abstract entity |
| **Fiori Elements** | List Report + Object Page generated from a metadata extension, action buttons, coloured status/aging |
| **OData V4** | Service definition + UI service binding |
| **Finance controls** | Segregation of duties, duplicate-invoice check, blocked-vendor check, due date from payment terms, Open → Approved → Paid workflow |
| **Clean ABAP / testing** | Pure logic class with ABAP Unit tests (boundary-value tests on aging buckets) |
| **Classic ABAP** | Selection-screen report with SALV (ALV), subtotals, currency-aware amounts, reading standard S/4HANA open items from `I_OperationalAcctgDocItem` |

## Architecture

```
Fiori Elements app (List Report / Object Page)
          │  OData V4
ZUI_FI_INVOICE_O4  (service binding)
ZUI_FI_INVOICE     (service definition)
          │
ZC_FI_Invoice  + ZC_FI_INVOICE (metadata ext.) + projection BDEF
          │
ZR_FI_Invoice  (root view entity) + BDEF  ──►  ZBP_R_FI_INVOICE (behaviour logic)
          │                                          │
     ZFI_INVOICE (table)          ZI_FI_Vendor ──► ZFI_VENDOR (table)

ZFI_R_AP_AGING (ALV report) ──► ZCL_FI_AGING_CALC (+ ABAP Unit)
          ├─ ZFI_INVOICE                      (custom invoices)
          └─ I_OperationalAcctgDocItem        (standard S/4HANA open vendor items)
```

## Where it runs

| Part | SAP BTP ABAP Environment (incl. free trial) | S/4HANA 2022+ (on-prem / private cloud / developer edition) |
|---|---|---|
| Tables, CDS, RAP BO, Fiori app, demo data, aging class + unit tests | ✅ | ✅ |
| `ZFI_R_AP_AGING` ALV report | ❌ (SALV / SAP GUI not available) | ✅ |

Tools: **Eclipse + ABAP Development Tools (ADT)**.

## Object list (create in this order)

All objects go into one package, e.g. `ZFI_INVOICE_APPROVAL` (or `$ZFI_INVOICE` for a local package).

| # | Object | Type in ADT | File |
|---|---|---|---|
| 1 | `ZFI_VENDOR` | Dictionary → Database Table | `src/01_tables/zfi_vendor.tabl.asddls` |
| 2 | `ZFI_INVOICE` | Dictionary → Database Table | `src/01_tables/zfi_invoice.tabl.asddls` |
| 3 | `ZI_FI_VENDOR` | Core Data Services → Data Definition | `src/02_cds/ZI_FI_VENDOR.ddls.asddls` |
| 4 | `ZR_FI_INVOICE` | Data Definition | `src/02_cds/ZR_FI_INVOICE.ddls.asddls` |
| 5 | `ZA_FI_REJECTREASON` | Data Definition | `src/02_cds/ZA_FI_REJECTREASON.ddls.asddls` |
| 6 | `ZC_FI_INVOICE` | Data Definition | `src/02_cds/ZC_FI_INVOICE.ddls.asddls` |
| 7 | `ZC_FI_INVOICE` | Metadata Extension | `src/02_cds/ZC_FI_INVOICE.ddlx.asddlxs` |
| 8 | `ZR_FI_INVOICE` | Behavior Definition | `src/03_behavior/ZR_FI_INVOICE.bdef.asbdef` |
| 9 | `ZBP_R_FI_INVOICE` | ABAP Class (global part + **Local Types** tab) | `src/03_behavior/zbp_r_fi_invoice.clas.abap` and `...locals_imp.abap` |
| 10 | `ZC_FI_INVOICE` | Behavior Definition (projection) | `src/03_behavior/ZC_FI_INVOICE.bdef.asbdef` |
| 11 | `ZUI_FI_INVOICE` | Business Services → Service Definition | `src/04_service/ZUI_FI_INVOICE.srvd.srvdsrv` |
| 12 | `ZUI_FI_INVOICE_O4` | Service Binding — **OData V4 - UI** (create via wizard, then **Publish**) | — |
| 13 | `ZCL_FI_AGING_CALC` | ABAP Class (+ **Test Classes** tab) | `src/05_classes/zcl_fi_aging_calc.clas.abap` and `...testclasses.abap` |
| 14 | `ZCL_FI_DEMO_DATA` | ABAP Class | `src/05_classes/zcl_fi_demo_data.clas.abap` |
| 15 | `ZFI_R_AP_AGING` | ABAP Program (on-prem only) | `src/06_report/zfi_r_ap_aging.prog.abap` |

### Step-by-step

1. **Tables** – create each table, replace the generated source with the file content, activate (Ctrl+F3).
2. **CDS views** – create items 3–7 in order and activate each one.
3. **Behaviour definition** `ZR_FI_INVOICE` – paste, save. Put the cursor on `zbp_r_fi_invoice`, press **Ctrl+1 → create behavior implementation class**.
   Paste the global part into the class, and the contents of `...locals_imp.abap` into the **Local Types** tab. Activate.
4. **Projection BDEF**, **service definition**, then right-click the service definition → **New Service Binding**, type *OData V4 - UI*, name `ZUI_FI_INVOICE_O4`. Activate and click **Publish**.
5. **Demo data** – open `ZCL_FI_DEMO_DATA` and press **F9** (Run as ABAP Application – Console).
6. **Open the app** – in the service binding, select `Invoice` → **Preview**.
7. **Unit tests** – open `ZCL_FI_AGING_CALC`, press **Ctrl+Shift+F10**. All 7 tests should be green.
8. **Report (on-prem)** – create program `ZFI_R_AP_AGING`, paste, then maintain text elements:
   - Text symbols: `T01` = *Data source*, `T02` = *Selection*
   - Selection texts: `P_CUSTOM` = *Custom invoices (ZFI_INVOICE)*, `P_STD` = *Standard S/4HANA open items*, `S_BUKRS` = *Company code*, `S_VENDOR` = *Vendor*, `P_KEYDT` = *Key date*, `P_SUMM` = *Vendor summary*

## Test scenarios (try these in the Fiori preview)

| # | Scenario | Expected result |
|---|---|---|
| 1 | List report loads | 10 invoices; aging bucket coloured green/yellow/red |
| 2 | Approve `INV-2026-0001` | Status → *Approved* (green), Approved By = your user, *Mark as Paid* becomes active |
| 3 | Create a new invoice yourself, then approve it | Error: *Segregation of duties…* (four-eyes principle) |
| 4 | Reject `JL-77812` without a reason | Error: *Please enter a rejection reason* |
| 5 | Create invoice for vendor `V3000` | Error: *Vendor V3000 is blocked for payment* |
| 6 | Create invoice `DSW-1009` for vendor `V1002` again | Error: duplicate invoice |
| 7 | Create invoice with amount 0 or a future invoice date | Validation error on the field |
| 8 | Create invoice for `V1001` without due date | Due date = invoice date + 60 days (vendor payment terms) |
| 9 | Try to edit an approved or paid invoice | Edit / Delete buttons are disabled |
| 10 | Run `ZFI_R_AP_AGING` with *Vendor summary* | One row per vendor/currency with bucket totals and currency subtotals |

## Ideas to extend it (next level)

- **Draft handling** (`with draft;`) so users can save work in progress.
- **Approval limit**: amounts above e.g. ZAR 100 000 need a second approver.
- **Custom authorization object** (`ZFI_INV`) checked in `get_global_authorizations`.
- **Post the real FI document** on approval using the released API `I_JournalEntryTP` (EML `MODIFY ENTITIES OF i_journalentrytp … ACTION post`).
- **Analytical CDS cube + query** over the invoices for an aging chart in an *Analytical List Page*.
- **Business events** (`event invoiceApproved;`) to notify a payment run.
- Child entity **invoice items** (composition) with GL account and cost centre.

## Notes

- The source files use ADT names (`.tabl.asddls`, `.ddls.asddls`, `.bdef.asbdef`, …) to show each object type. They are for copy-paste into ADT; they are **not** a complete abapGit export (abapGit would also need the `.xml` metadata files).
- Field names of `I_OperationalAcctgDocItem` can differ slightly by release. If the report doesn't activate, check the view in ADT with **F2** and adjust.
- `created_by` on demo data is `AP_CLERK` on purpose, so you (a different user) can approve the demo invoices.
