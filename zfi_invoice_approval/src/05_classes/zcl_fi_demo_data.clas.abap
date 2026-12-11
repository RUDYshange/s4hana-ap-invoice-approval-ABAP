"! <p class="shorttext synchronized">Generates demo vendors and invoices (run with F9)</p>
CLASS zcl_fi_demo_data DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_fi_demo_data IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.

    TYPES:
      BEGIN OF ty_seed,
        invoice_no TYPE c LENGTH 16,
        vendor_id  TYPE c LENGTH 10,
        bukrs      TYPE c LENGTH 4,
        age_days   TYPE i,              " invoice date = today - age_days
        amount     TYPE p LENGTH 15 DECIMALS 2,
        currency   TYPE c LENGTH 5,
        status     TYPE c LENGTH 1,
      END OF ty_seed,
      tt_seed TYPE STANDARD TABLE OF ty_seed WITH EMPTY KEY.

    DATA lt_vendors  TYPE STANDARD TABLE OF zfi_vendor  WITH EMPTY KEY.
    DATA lt_invoices TYPE STANDARD TABLE OF zfi_invoice WITH EMPTY KEY.
    DATA lv_now      TYPE timestampl.

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    GET TIME STAMP FIELD lv_now.

    " ---------- Vendors ----------
    lt_vendors = VALUE #(
      ( vendor_id = 'V1000' vendor_name = 'Cape Office Supplies (Pty) Ltd'
        country = 'ZA' currency = 'ZAR' payment_terms_days = 30 )
      ( vendor_id = 'V1001' vendor_name = 'Joburg Logistics (Pty) Ltd'
        country = 'ZA' currency = 'ZAR' payment_terms_days = 60 )
      ( vendor_id = 'V1002' vendor_name = 'Durban Steel Works'
        country = 'ZA' currency = 'ZAR' payment_terms_days = 45 )
      ( vendor_id = 'V2000' vendor_name = 'Euro Software GmbH'
        country = 'DE' currency = 'EUR' payment_terms_days = 30 )
      ( vendor_id = 'V3000' vendor_name = 'Atlantic Consulting LLC'
        country = 'US' currency = 'USD' payment_terms_days = 30 blocked = abap_true ) ).

    " ---------- Invoices (spread over every aging bucket) ----------
    DATA(lt_seed) = VALUE tt_seed(
      ( invoice_no = 'INV-2026-0001' vendor_id = 'V1000' bukrs = '1000' age_days = 5   amount = '12500.00'  currency = 'ZAR' status = 'O' )
      ( invoice_no = 'INV-2026-0002' vendor_id = 'V1000' bukrs = '1000' age_days = 45  amount = '8300.50'   currency = 'ZAR' status = 'O' )
      ( invoice_no = 'JL-77812'      vendor_id = 'V1001' bukrs = '1000' age_days = 20  amount = '45200.00'  currency = 'ZAR' status = 'O' )
      ( invoice_no = 'JL-77455'      vendor_id = 'V1001' bukrs = '1000' age_days = 110 amount = '19870.00'  currency = 'ZAR' status = 'A' )
      ( invoice_no = 'DSW-1009'      vendor_id = 'V1002' bukrs = '1000' age_days = 100 amount = '254000.00' currency = 'ZAR' status = 'O' )
      ( invoice_no = 'DSW-1010'      vendor_id = 'V1002' bukrs = '1000' age_days = 150 amount = '61000.00'  currency = 'ZAR' status = 'O' )
      ( invoice_no = 'DSW-0990'      vendor_id = 'V1002' bukrs = '1000' age_days = 200 amount = '33000.00'  currency = 'ZAR' status = 'P' )
      ( invoice_no = 'ESG-2026-114'  vendor_id = 'V2000' bukrs = '2000' age_days = 40  amount = '4200.00'   currency = 'EUR' status = 'O' )
      ( invoice_no = 'ESG-2026-098'  vendor_id = 'V2000' bukrs = '2000' age_days = 75  amount = '1750.00'   currency = 'EUR' status = 'A' )
      ( invoice_no = 'ESG-2026-090'  vendor_id = 'V2000' bukrs = '2000' age_days = 80  amount = '990.00'    currency = 'EUR' status = 'R' ) ).

    LOOP AT lt_seed INTO DATA(ls_seed).
      DATA lv_terms TYPE i.
      READ TABLE lt_vendors INTO DATA(ls_vendor) WITH KEY vendor_id = ls_seed-vendor_id.
      lv_terms = COND #( WHEN sy-subrc = 0 THEN ls_vendor-payment_terms_days ELSE 30 ).
      DATA(lv_inv_date) = CONV d( lv_today - ls_seed-age_days ).

      TRY.
          DATA(lv_uuid) = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error INTO DATA(lx_uuid).
          out->write( lx_uuid->get_text( ) ).
          RETURN.
      ENDTRY.

      APPEND VALUE #(
        invoice_uuid          = lv_uuid
        invoice_no            = ls_seed-invoice_no
        vendor_id             = ls_seed-vendor_id
        company_code          = ls_seed-bukrs
        invoice_date          = lv_inv_date
        due_date              = lv_inv_date + lv_terms
        gross_amount          = ls_seed-amount
        currency              = ls_seed-currency
        status                = ls_seed-status
        approved_by           = COND #( WHEN ls_seed-status = 'A' OR ls_seed-status = 'P' THEN 'FIN_MANAGER' )
        approved_at           = COND #( WHEN ls_seed-status = 'A' OR ls_seed-status = 'P' THEN lv_now )
        rejection_reason      = COND #( WHEN ls_seed-status = 'R' THEN 'Price does not match purchase order' )
        " captured by an AP clerk, so YOU are allowed to approve (four-eyes check)
        created_by            = 'AP_CLERK'
        created_at            = lv_now
        last_changed_by       = 'AP_CLERK'
        last_changed_at       = lv_now
        local_last_changed_at = lv_now ) TO lt_invoices.
    ENDLOOP.

    DELETE FROM zfi_invoice.
    DELETE FROM zfi_vendor.
    INSERT zfi_vendor  FROM TABLE @lt_vendors.
    INSERT zfi_invoice FROM TABLE @lt_invoices.
    COMMIT WORK.

    out->write( |Demo data created: { lines( lt_vendors ) } vendors, { lines( lt_invoices ) } invoices.| ).
  ENDMETHOD.

ENDCLASS.
