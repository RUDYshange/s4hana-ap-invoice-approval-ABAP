*&---------------------------------------------------------------------*
*& Report ZFI_R_AP_AGING
*&---------------------------------------------------------------------*
*& AP aging report (detail + vendor summary) using SALV.
*&   Source 1: custom invoices (ZFI_INVOICE) from the RAP app
*&   Source 2: standard S/4HANA open vendor items (I_OperationalAcctgDocItem)
*&
*& Classic ABAP (on-premise / private cloud only, SALV is not released
*& for ABAP Cloud). Aging logic is reused from ZCL_FI_AGING_CALC.
*&---------------------------------------------------------------------*
REPORT zfi_r_ap_aging.

DATA gv_bukrs  TYPE zfi_invoice-company_code.
DATA gv_vendor TYPE zfi_invoice-vendor_id.

SELECTION-SCREEN BEGIN OF BLOCK b_src WITH FRAME TITLE TEXT-t01.
  PARAMETERS: p_custom RADIOBUTTON GROUP src DEFAULT 'X',
              p_std    RADIOBUTTON GROUP src.
SELECTION-SCREEN END OF BLOCK b_src.

SELECTION-SCREEN BEGIN OF BLOCK b_sel WITH FRAME TITLE TEXT-t02.
  SELECT-OPTIONS: s_bukrs  FOR gv_bukrs,
                  s_vendor FOR gv_vendor.
  PARAMETERS: p_keydt TYPE sy-datum DEFAULT sy-datum OBLIGATORY,
              p_summ  AS CHECKBOX DEFAULT 'X'.
SELECTION-SCREEN END OF BLOCK b_sel.


CLASS lcl_report DEFINITION FINAL.
  PUBLIC SECTION.
    METHODS run.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_detail,
        company_code TYPE c LENGTH 4,
        doc_id       TYPE c LENGTH 30,
        vendor_id    TYPE c LENGTH 10,
        due_date     TYPE d,
        days_overdue TYPE i,
        bucket       TYPE zcl_fi_aging_calc=>ty_bucket,
        amount       TYPE zcl_fi_aging_calc=>ty_amount,
        currency     TYPE c LENGTH 5,
      END OF ty_detail,
      tt_detail  TYPE STANDARD TABLE OF ty_detail WITH EMPTY KEY,
      tt_summary TYPE STANDARD TABLE OF zcl_fi_aging_calc=>ty_summary WITH EMPTY KEY.

    DATA mo_calc    TYPE REF TO zcl_fi_aging_calc.
    DATA mt_items   TYPE zcl_fi_aging_calc=>tt_item.
    DATA mt_detail  TYPE tt_detail.
    DATA mt_summary TYPE tt_summary.

    METHODS read_custom_invoices.
    METHODS read_standard_open_items.
    METHODS display_detail.
    METHODS display_summary.
    METHODS set_column
      IMPORTING io_columns TYPE REF TO cl_salv_columns_table
                iv_name    TYPE lvc_fname
                iv_text    TYPE scrtext_l
                iv_curr    TYPE abap_bool DEFAULT abap_false.
ENDCLASS.


CLASS lcl_report IMPLEMENTATION.

  METHOD run.
    mo_calc = NEW #( iv_key_date = p_keydt ).

    IF p_custom = abap_true.
      read_custom_invoices( ).
    ELSE.
      read_standard_open_items( ).
    ENDIF.

    IF mt_items IS INITIAL.
      MESSAGE 'No open items found for the selection' TYPE 'S' DISPLAY LIKE 'W'.
      RETURN.
    ENDIF.

    IF p_summ = abap_true.
      display_summary( ).
    ELSE.
      display_detail( ).
    ENDIF.
  ENDMETHOD.


  METHOD read_custom_invoices.
    " Open liabilities = Open or Approved (not yet paid) invoices
    SELECT FROM zfi_invoice
      FIELDS company_code, invoice_no, vendor_id, due_date, gross_amount, currency
      WHERE company_code IN @s_bukrs
        AND vendor_id    IN @s_vendor
        AND invoice_date <= @p_keydt
        AND status       IN ( 'O', 'A' )
      INTO TABLE @DATA(lt_inv).

    mt_items = VALUE #( FOR inv IN lt_inv
                        ( company_code = inv-company_code
                          doc_id       = inv-invoice_no
                          vendor_id    = inv-vendor_id
                          due_date     = inv-due_date
                          amount       = inv-gross_amount
                          currency     = inv-currency ) ).
  ENDMETHOD.


  METHOD read_standard_open_items.
    " Standard S/4HANA: open (uncleared) vendor line items.
    " Note: shows items open TODAY; a strict key-date report would also
    " include items cleared after the key date.
    SELECT FROM i_operationalacctgdocitem
      FIELDS CompanyCode, AccountingDocument, FiscalYear, AccountingDocumentItem,
             Supplier, NetDueDate, AmountInCompanyCodeCurrency, CompanyCodeCurrency
      WHERE FinancialAccountType       =  'K'
        AND ClearingAccountingDocument =  ''
        AND CompanyCode                IN @s_bukrs
        AND Supplier                   IN @s_vendor
        AND PostingDate                <= @p_keydt
      INTO TABLE @DATA(lt_open).

    LOOP AT lt_open INTO DATA(ls_open).
      APPEND VALUE #(
        company_code = ls_open-CompanyCode
        doc_id       = |{ ls_open-AccountingDocument }/{ ls_open-FiscalYear }/{ ls_open-AccountingDocumentItem }|
        vendor_id    = ls_open-Supplier
        due_date     = ls_open-NetDueDate
        " vendor invoices are credits (negative) -> show liability as positive
        amount       = ls_open-AmountInCompanyCodeCurrency * -1
        currency     = ls_open-CompanyCodeCurrency ) TO mt_items.
    ENDLOOP.
  ENDMETHOD.


  METHOD display_detail.
    DATA lo_alv TYPE REF TO cl_salv_table.

    mt_detail = VALUE #( FOR item IN mt_items
                         ( company_code = item-company_code
                           doc_id       = item-doc_id
                           vendor_id    = item-vendor_id
                           due_date     = item-due_date
                           days_overdue = mo_calc->get_days_overdue( item-due_date )
                           bucket       = mo_calc->get_bucket( item-due_date )
                           amount       = item-amount
                           currency     = item-currency ) ).
    SORT mt_detail BY currency vendor_id due_date.

    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = lo_alv
                                CHANGING  t_table      = mt_detail ).
      CATCH cx_salv_msg INTO DATA(lx_msg).
        MESSAGE lx_msg TYPE 'E'.
    ENDTRY.

    DATA(lo_cols) = lo_alv->get_columns( ).
    set_column( io_columns = lo_cols iv_name = 'COMPANY_CODE' iv_text = 'Company Code' ).
    set_column( io_columns = lo_cols iv_name = 'DOC_ID'       iv_text = 'Document' ).
    set_column( io_columns = lo_cols iv_name = 'VENDOR_ID'    iv_text = 'Vendor' ).
    set_column( io_columns = lo_cols iv_name = 'DUE_DATE'     iv_text = 'Due Date' ).
    set_column( io_columns = lo_cols iv_name = 'DAYS_OVERDUE' iv_text = 'Days Overdue' ).
    set_column( io_columns = lo_cols iv_name = 'BUCKET'       iv_text = 'Aging Bucket' ).
    set_column( io_columns = lo_cols iv_name = 'AMOUNT'       iv_text = 'Amount' iv_curr = abap_true ).
    set_column( io_columns = lo_cols iv_name = 'CURRENCY'     iv_text = 'Currency' ).
    lo_cols->set_optimize( abap_true ).

    TRY.
        lo_alv->get_sorts( )->add_sort( columnname = 'CURRENCY' subtotal = abap_true ).
        lo_alv->get_aggregations( )->add_aggregation( columnname = 'AMOUNT' ).
      CATCH cx_salv_error ##NO_HANDLER.
    ENDTRY.

    lo_alv->get_functions( )->set_all( abap_true ).
    lo_alv->get_display_settings( )->set_list_header( |AP Aging - detail (key date { p_keydt DATE = USER })| ).
    lo_alv->display( ).
  ENDMETHOD.


  METHOD display_summary.
    DATA lo_alv TYPE REF TO cl_salv_table.

    mt_summary = mo_calc->summarize( mt_items ).

    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = lo_alv
                                CHANGING  t_table      = mt_summary ).
      CATCH cx_salv_msg INTO DATA(lx_msg).
        MESSAGE lx_msg TYPE 'E'.
    ENDTRY.

    DATA(lo_cols) = lo_alv->get_columns( ).
    set_column( io_columns = lo_cols iv_name = 'VENDOR_ID'    iv_text = 'Vendor' ).
    set_column( io_columns = lo_cols iv_name = 'CURRENCY'     iv_text = 'Currency' ).
    set_column( io_columns = lo_cols iv_name = 'NOT_DUE'      iv_text = 'Not Due'    iv_curr = abap_true ).
    set_column( io_columns = lo_cols iv_name = 'DAYS_1_30'    iv_text = '1-30 Days'  iv_curr = abap_true ).
    set_column( io_columns = lo_cols iv_name = 'DAYS_31_60'   iv_text = '31-60 Days' iv_curr = abap_true ).
    set_column( io_columns = lo_cols iv_name = 'DAYS_61_90'   iv_text = '61-90 Days' iv_curr = abap_true ).
    set_column( io_columns = lo_cols iv_name = 'DAYS_OVER_90' iv_text = '> 90 Days'  iv_curr = abap_true ).
    set_column( io_columns = lo_cols iv_name = 'TOTAL'        iv_text = 'Total Open' iv_curr = abap_true ).
    lo_cols->set_optimize( abap_true ).

    TRY.
        lo_alv->get_sorts( )->add_sort( columnname = 'CURRENCY' subtotal = abap_true ).
        DATA(lo_aggr) = lo_alv->get_aggregations( ).
        lo_aggr->add_aggregation( columnname = 'NOT_DUE' ).
        lo_aggr->add_aggregation( columnname = 'DAYS_1_30' ).
        lo_aggr->add_aggregation( columnname = 'DAYS_31_60' ).
        lo_aggr->add_aggregation( columnname = 'DAYS_61_90' ).
        lo_aggr->add_aggregation( columnname = 'DAYS_OVER_90' ).
        lo_aggr->add_aggregation( columnname = 'TOTAL' ).
      CATCH cx_salv_error ##NO_HANDLER.
    ENDTRY.

    lo_alv->get_functions( )->set_all( abap_true ).
    lo_alv->get_display_settings( )->set_list_header( |AP Aging - vendor summary (key date { p_keydt DATE = USER })| ).
    lo_alv->display( ).
  ENDMETHOD.


  METHOD set_column.
    TRY.
        DATA(lo_col) = CAST cl_salv_column_table( io_columns->get_column( iv_name ) ).
        lo_col->set_long_text( iv_text ).
        lo_col->set_medium_text( CONV #( iv_text ) ).
        lo_col->set_short_text( CONV #( iv_text ) ).
        IF iv_curr = abap_true.
          lo_col->set_currency_column( 'CURRENCY' ).
        ENDIF.
      CATCH cx_salv_not_found cx_salv_data_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


START-OF-SELECTION.
  NEW lcl_report( )->run( ).
