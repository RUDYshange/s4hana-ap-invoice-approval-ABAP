"! <p class="shorttext synchronized">AP aging calculator (buckets + vendor summary)</p>
"! Pure logic, no database access, so it is fully unit-testable.
CLASS zcl_fi_aging_calc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_bucket TYPE c LENGTH 10.
    TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

    TYPES:
      BEGIN OF ty_item,
        company_code TYPE c LENGTH 4,
        doc_id       TYPE c LENGTH 30,
        vendor_id    TYPE c LENGTH 10,
        due_date     TYPE d,
        amount       TYPE ty_amount,
        currency     TYPE c LENGTH 5,
      END OF ty_item,
      tt_item TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_summary,
        vendor_id    TYPE c LENGTH 10,
        currency     TYPE c LENGTH 5,
        not_due      TYPE ty_amount,
        days_1_30    TYPE ty_amount,
        days_31_60   TYPE ty_amount,
        days_61_90   TYPE ty_amount,
        days_over_90 TYPE ty_amount,
        total        TYPE ty_amount,
      END OF ty_summary,
      tt_summary TYPE SORTED TABLE OF ty_summary WITH UNIQUE KEY vendor_id currency.

    CONSTANTS:
      BEGIN OF gc_bucket,
        not_due TYPE ty_bucket VALUE 'NOT DUE',
        d1_30   TYPE ty_bucket VALUE '1-30',
        d31_60  TYPE ty_bucket VALUE '31-60',
        d61_90  TYPE ty_bucket VALUE '61-90',
        over_90 TYPE ty_bucket VALUE '90+',
      END OF gc_bucket.

    "! @parameter iv_key_date | Date the aging is calculated against
    METHODS constructor
      IMPORTING iv_key_date TYPE d.

    "! Days between due date and key date (negative = not yet due)
    METHODS get_days_overdue
      IMPORTING iv_due_date    TYPE d
      RETURNING VALUE(rv_days) TYPE i.

    METHODS get_bucket
      IMPORTING iv_due_date      TYPE d
      RETURNING VALUE(rv_bucket) TYPE ty_bucket.

    "! Totals per vendor and currency, split into aging buckets
    METHODS summarize
      IMPORTING it_items          TYPE tt_item
      RETURNING VALUE(rt_summary) TYPE tt_summary.

  PRIVATE SECTION.
    DATA mv_key_date TYPE d.
ENDCLASS.


CLASS zcl_fi_aging_calc IMPLEMENTATION.

  METHOD constructor.
    mv_key_date = iv_key_date.
  ENDMETHOD.


  METHOD get_days_overdue.
    IF iv_due_date IS INITIAL.
      rv_days = 0.
      RETURN.
    ENDIF.
    rv_days = mv_key_date - iv_due_date.
  ENDMETHOD.


  METHOD get_bucket.
    DATA(lv_days) = get_days_overdue( iv_due_date ).
    rv_bucket = COND #(
      WHEN lv_days <= 0  THEN gc_bucket-not_due
      WHEN lv_days <= 30 THEN gc_bucket-d1_30
      WHEN lv_days <= 60 THEN gc_bucket-d31_60
      WHEN lv_days <= 90 THEN gc_bucket-d61_90
      ELSE                    gc_bucket-over_90 ).
  ENDMETHOD.


  METHOD summarize.
    FIELD-SYMBOLS <ls_sum> TYPE ty_summary.

    LOOP AT it_items INTO DATA(ls_item).
      READ TABLE rt_summary ASSIGNING <ls_sum>
        WITH TABLE KEY vendor_id = ls_item-vendor_id
                       currency  = ls_item-currency.
      IF sy-subrc <> 0.
        INSERT VALUE #( vendor_id = ls_item-vendor_id
                        currency  = ls_item-currency )
          INTO TABLE rt_summary ASSIGNING <ls_sum>.
      ENDIF.

      CASE get_bucket( ls_item-due_date ).
        WHEN gc_bucket-not_due. <ls_sum>-not_due      += ls_item-amount.
        WHEN gc_bucket-d1_30.   <ls_sum>-days_1_30    += ls_item-amount.
        WHEN gc_bucket-d31_60.  <ls_sum>-days_31_60   += ls_item-amount.
        WHEN gc_bucket-d61_90.  <ls_sum>-days_61_90   += ls_item-amount.
        WHEN OTHERS.            <ls_sum>-days_over_90 += ls_item-amount.
      ENDCASE.

      <ls_sum>-total += ls_item-amount.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
