*"* Local handler for ZR_FI_Invoice (paste into the "Local Types" tab of ZBP_R_FI_INVOICE)

CLASS lhc_invoice DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    CONSTANTS:
      BEGIN OF gc_status,
        open     TYPE c LENGTH 1 VALUE 'O',
        approved TYPE c LENGTH 1 VALUE 'A',
        rejected TYPE c LENGTH 1 VALUE 'R',
        paid     TYPE c LENGTH 1 VALUE 'P',
      END OF gc_status.

    CONSTANTS gc_default_terms_days TYPE i VALUE 30.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Invoice RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Invoice RESULT result.

    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Invoice~approve RESULT result.

    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Invoice~reject RESULT result.

    METHODS markPaid FOR MODIFY
      IMPORTING keys FOR ACTION Invoice~markPaid RESULT result.

    METHODS setInitialValues FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Invoice~setInitialValues.

    METHODS calcDueDate FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Invoice~calcDueDate.

    METHODS validateVendor FOR VALIDATE ON SAVE
      IMPORTING keys FOR Invoice~validateVendor.

    METHODS validateAmount FOR VALIDATE ON SAVE
      IMPORTING keys FOR Invoice~validateAmount.

    METHODS validateDates FOR VALIDATE ON SAVE
      IMPORTING keys FOR Invoice~validateDates.

    METHODS validateDuplicate FOR VALIDATE ON SAVE
      IMPORTING keys FOR Invoice~validateDuplicate.

ENDCLASS.


CLASS lhc_invoice IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Demo: everything is allowed.
    " In a real system, check a custom authorization object here, e.g.
    "   AUTHORITY-CHECK OBJECT 'ZFI_INV' ID 'ACTVT' FIELD '02'.
    " and return if_abap_behv=>auth-unauthorized when it fails.
    result-%create          = if_abap_behv=>auth-allowed.
    result-%update          = if_abap_behv=>auth-allowed.
    result-%delete          = if_abap_behv=>auth-allowed.
    result-%action-approve  = if_abap_behv=>auth-allowed.
    result-%action-reject   = if_abap_behv=>auth-allowed.
    result-%action-markPaid = if_abap_behv=>auth-allowed.
  ENDMETHOD.


  METHOD get_instance_features.
    " Enable/disable buttons depending on the workflow status.
    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices)
      FAILED failed.

    result = VALUE #(
      FOR inv IN invoices
      LET is_open     = xsdbool( inv-Status = gc_status-open )
          is_approved = xsdbool( inv-Status = gc_status-approved )
      IN
      ( %tky             = inv-%tky
        %update          = COND #( WHEN is_open = abap_true
                                   THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %delete          = COND #( WHEN is_open = abap_true
                                   THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve  = COND #( WHEN is_open = abap_true
                                   THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject   = COND #( WHEN is_open = abap_true
                                   THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-markPaid = COND #( WHEN is_approved = abap_true
                                   THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD approve.
    DATA lt_update TYPE TABLE FOR UPDATE zr_fi_invoice.
    DATA lv_now    TYPE timestampl.

    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( Status CreatedBy ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    DATA(lv_user) = cl_abap_context_info=>get_user_technical_name( ).
    GET TIME STAMP FIELD lv_now.

    LOOP AT invoices INTO DATA(inv).
      " Internal control: segregation of duties (four-eyes principle)
      IF inv-CreatedBy = lv_user.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky = inv-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = 'Segregation of duties: you cannot approve an invoice you captured' ) )
               TO reported-invoice.
        CONTINUE.
      ENDIF.

      IF inv-Status <> gc_status-open.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky = inv-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = 'Only open invoices can be approved' ) )
               TO reported-invoice.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( %tky       = inv-%tky
                      Status     = gc_status-approved
                      ApprovedBy = lv_user
                      ApprovedAt = lv_now ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF zr_fi_invoice IN LOCAL MODE
        ENTITY Invoice
          UPDATE FIELDS ( Status ApprovedBy ApprovedAt ) WITH lt_update.
    ENDIF.

    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice ALL FIELDS WITH CORRESPONDING #( lt_update )
      RESULT DATA(updated).

    result = VALUE #( FOR u IN updated ( %tky = u-%tky %param = u ) ).
  ENDMETHOD.


  METHOD reject.
    DATA lt_update TYPE TABLE FOR UPDATE zr_fi_invoice.

    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    LOOP AT keys INTO DATA(key).
      READ TABLE invoices INTO DATA(inv) WITH KEY %tky = key-%tky.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      IF key-%param-RejectionReason IS INITIAL.
        APPEND VALUE #( %tky = key-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky = key-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = 'Please enter a rejection reason' ) )
               TO reported-invoice.
        CONTINUE.
      ENDIF.

      IF inv-Status <> gc_status-open.
        APPEND VALUE #( %tky = key-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky = key-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = 'Only open invoices can be rejected' ) )
               TO reported-invoice.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( %tky            = key-%tky
                      Status          = gc_status-rejected
                      RejectionReason = key-%param-RejectionReason ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF zr_fi_invoice IN LOCAL MODE
        ENTITY Invoice
          UPDATE FIELDS ( Status RejectionReason ) WITH lt_update.
    ENDIF.

    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice ALL FIELDS WITH CORRESPONDING #( lt_update )
      RESULT DATA(updated).

    result = VALUE #( FOR u IN updated ( %tky = u-%tky %param = u ) ).
  ENDMETHOD.


  METHOD markPaid.
    DATA lt_update TYPE TABLE FOR UPDATE zr_fi_invoice.

    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    LOOP AT invoices INTO DATA(inv).
      IF inv-Status <> gc_status-approved.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky = inv-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = 'Only approved invoices can be marked as paid' ) )
               TO reported-invoice.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( %tky = inv-%tky Status = gc_status-paid ) TO lt_update.
    ENDLOOP.

    IF lt_update IS NOT INITIAL.
      MODIFY ENTITIES OF zr_fi_invoice IN LOCAL MODE
        ENTITY Invoice
          UPDATE FIELDS ( Status ) WITH lt_update.
    ENDIF.

    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice ALL FIELDS WITH CORRESPONDING #( lt_update )
      RESULT DATA(updated).

    result = VALUE #( FOR u IN updated ( %tky = u-%tky %param = u ) ).
  ENDMETHOD.


  METHOD setInitialValues.
    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    DELETE invoices WHERE Status IS NOT INITIAL.
    CHECK invoices IS NOT INITIAL.

    MODIFY ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        UPDATE FIELDS ( Status )
        WITH VALUE #( FOR inv IN invoices ( %tky = inv-%tky Status = gc_status-open ) ).
  ENDMETHOD.


  METHOD calcDueDate.
    " Due date = invoice date + vendor payment terms (only if not entered manually)
    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( InvoiceDate DueDate VendorId ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    DELETE invoices WHERE DueDate IS NOT INITIAL
                       OR InvoiceDate IS INITIAL
                       OR VendorId IS INITIAL.
    CHECK invoices IS NOT INITIAL.

    SELECT FROM zfi_vendor
      FIELDS vendor_id, payment_terms_days
      FOR ALL ENTRIES IN @invoices
      WHERE vendor_id = @invoices-VendorId
      INTO TABLE @DATA(vendors).

    DATA lt_update TYPE TABLE FOR UPDATE zr_fi_invoice.
    DATA lv_terms  TYPE i.

    LOOP AT invoices INTO DATA(inv).
      READ TABLE vendors INTO DATA(ls_vendor) WITH KEY vendor_id = inv-VendorId.
      lv_terms = COND #( WHEN sy-subrc = 0 THEN ls_vendor-payment_terms_days
                         ELSE gc_default_terms_days ).
      APPEND VALUE #( %tky = inv-%tky DueDate = inv-InvoiceDate + lv_terms ) TO lt_update.
    ENDLOOP.

    MODIFY ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        UPDATE FIELDS ( DueDate ) WITH lt_update.
  ENDMETHOD.


  METHOD validateVendor.
    DATA lv_msg TYPE string.

    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( VendorId ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    IF invoices IS NOT INITIAL.
      SELECT FROM zfi_vendor
        FIELDS vendor_id, blocked
        FOR ALL ENTRIES IN @invoices
        WHERE vendor_id = @invoices-VendorId
        INTO TABLE @DATA(vendors).
    ENDIF.

    LOOP AT invoices INTO DATA(inv).
      " clear old messages of this validation
      APPEND VALUE #( %tky = inv-%tky %state_area = 'VALIDATE_VENDOR' ) TO reported-invoice.

      CLEAR lv_msg.
      IF inv-VendorId IS INITIAL.
        lv_msg = 'Vendor is required'.
      ELSE.
        READ TABLE vendors INTO DATA(ls_vendor) WITH KEY vendor_id = inv-VendorId.
        IF sy-subrc <> 0.
          lv_msg = |Vendor { inv-VendorId } does not exist|.
        ELSEIF ls_vendor-blocked = abap_true.
          lv_msg = |Vendor { inv-VendorId } is blocked for payment|.
        ENDIF.
      ENDIF.

      IF lv_msg IS NOT INITIAL.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky              = inv-%tky
                        %state_area       = 'VALIDATE_VENDOR'
                        %msg              = new_message_with_text(
                                              severity = if_abap_behv_message=>severity-error
                                              text     = lv_msg )
                        %element-VendorId = if_abap_behv=>mk-on )
               TO reported-invoice.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD validateAmount.
    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( GrossAmount Currency ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    LOOP AT invoices INTO DATA(inv).
      APPEND VALUE #( %tky = inv-%tky %state_area = 'VALIDATE_AMOUNT' ) TO reported-invoice.

      IF inv-GrossAmount <= 0.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky                 = inv-%tky
                        %state_area          = 'VALIDATE_AMOUNT'
                        %msg                 = new_message_with_text(
                                                 severity = if_abap_behv_message=>severity-error
                                                 text     = 'Gross amount must be greater than zero' )
                        %element-GrossAmount = if_abap_behv=>mk-on )
               TO reported-invoice.
      ENDIF.

      IF inv-Currency IS INITIAL.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky              = inv-%tky
                        %state_area       = 'VALIDATE_AMOUNT'
                        %msg              = new_message_with_text(
                                              severity = if_abap_behv_message=>severity-error
                                              text     = 'Currency is required' )
                        %element-Currency = if_abap_behv=>mk-on )
               TO reported-invoice.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD validateDates.
    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( InvoiceDate DueDate ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    LOOP AT invoices INTO DATA(inv).
      APPEND VALUE #( %tky = inv-%tky %state_area = 'VALIDATE_DATES' ) TO reported-invoice.

      IF inv-InvoiceDate > lv_today.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky                 = inv-%tky
                        %state_area          = 'VALIDATE_DATES'
                        %msg                 = new_message_with_text(
                                                 severity = if_abap_behv_message=>severity-error
                                                 text     = 'Invoice date cannot be in the future' )
                        %element-InvoiceDate = if_abap_behv=>mk-on )
               TO reported-invoice.
      ENDIF.

      IF inv-DueDate IS NOT INITIAL AND inv-DueDate < inv-InvoiceDate.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky             = inv-%tky
                        %state_area      = 'VALIDATE_DATES'
                        %msg             = new_message_with_text(
                                             severity = if_abap_behv_message=>severity-error
                                             text     = 'Due date cannot be before the invoice date' )
                        %element-DueDate = if_abap_behv=>mk-on )
               TO reported-invoice.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD validateDuplicate.
    " Classic AP control: block duplicate invoice numbers per vendor
    READ ENTITIES OF zr_fi_invoice IN LOCAL MODE
      ENTITY Invoice
        FIELDS ( InvoiceNo VendorId ) WITH CORRESPONDING #( keys )
      RESULT DATA(invoices).

    LOOP AT invoices INTO DATA(inv).
      APPEND VALUE #( %tky = inv-%tky %state_area = 'VALIDATE_DUPLICATE' ) TO reported-invoice.

      IF inv-InvoiceNo IS INITIAL OR inv-VendorId IS INITIAL.
        CONTINUE.
      ENDIF.

      SELECT SINGLE FROM zfi_invoice
        FIELDS invoice_no
        WHERE invoice_no   =  @inv-InvoiceNo
          AND vendor_id    =  @inv-VendorId
          AND invoice_uuid <> @inv-InvoiceUUID
        INTO @DATA(lv_existing).

      IF sy-subrc = 0.
        APPEND VALUE #( %tky = inv-%tky ) TO failed-invoice.
        APPEND VALUE #( %tky               = inv-%tky
                        %state_area        = 'VALIDATE_DUPLICATE'
                        %msg               = new_message_with_text(
                                               severity = if_abap_behv_message=>severity-error
                                               text     = |Invoice { lv_existing } already exists for vendor { inv-VendorId }| )
                        %element-InvoiceNo = if_abap_behv=>mk-on )
               TO reported-invoice.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
