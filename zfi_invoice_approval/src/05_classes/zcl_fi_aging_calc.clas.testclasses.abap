*"* ABAP Unit tests for ZCL_FI_AGING_CALC (paste into the "Test Classes" tab)

CLASS ltc_aging_calc DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS c_key_date TYPE d VALUE '20260331'.
    DATA mo_cut TYPE REF TO zcl_fi_aging_calc.

    METHODS setup.
    METHODS future_due_is_not_due        FOR TESTING.
    METHODS due_today_is_not_due         FOR TESTING.
    METHODS one_day_overdue              FOR TESTING.
    METHODS boundary_30_and_31           FOR TESTING.
    METHODS boundary_60_and_61           FOR TESTING.
    METHODS boundary_90_and_91           FOR TESTING.
    METHODS summary_groups_by_vendor_cur FOR TESTING.
ENDCLASS.


CLASS ltc_aging_calc IMPLEMENTATION.

  METHOD setup.
    mo_cut = NEW #( iv_key_date = c_key_date ).
  ENDMETHOD.


  METHOD future_due_is_not_due.
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20260415' )
      exp = zcl_fi_aging_calc=>gc_bucket-not_due ).
  ENDMETHOD.


  METHOD due_today_is_not_due.
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_days_overdue( c_key_date )
      exp = 0 ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( c_key_date )
      exp = zcl_fi_aging_calc=>gc_bucket-not_due ).
  ENDMETHOD.


  METHOD one_day_overdue.
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_days_overdue( '20260330' )
      exp = 1 ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20260330' )
      exp = zcl_fi_aging_calc=>gc_bucket-d1_30 ).
  ENDMETHOD.


  METHOD boundary_30_and_31.
    " 2026-03-01 -> 30 days, 2026-02-28 -> 31 days
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20260301' )
      exp = zcl_fi_aging_calc=>gc_bucket-d1_30 ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20260228' )
      exp = zcl_fi_aging_calc=>gc_bucket-d31_60 ).
  ENDMETHOD.


  METHOD boundary_60_and_61.
    " 2026-01-30 -> 60 days, 2026-01-29 -> 61 days
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20260130' )
      exp = zcl_fi_aging_calc=>gc_bucket-d31_60 ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20260129' )
      exp = zcl_fi_aging_calc=>gc_bucket-d61_90 ).
  ENDMETHOD.


  METHOD boundary_90_and_91.
    " 2025-12-31 -> 90 days, 2025-12-30 -> 91 days
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20251231' )
      exp = zcl_fi_aging_calc=>gc_bucket-d61_90 ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_bucket( '20251230' )
      exp = zcl_fi_aging_calc=>gc_bucket-over_90 ).
  ENDMETHOD.


  METHOD summary_groups_by_vendor_cur.
    DATA(lt_items) = VALUE zcl_fi_aging_calc=>tt_item(
      ( vendor_id = 'V1' currency = 'ZAR' due_date = '20260415' amount = '100.00' )   " not due
      ( vendor_id = 'V1' currency = 'ZAR' due_date = '20260301' amount = '200.00' )   " 30 days
      ( vendor_id = 'V1' currency = 'ZAR' due_date = '20251201' amount = '300.00' )   " 120 days
      ( vendor_id = 'V2' currency = 'EUR' due_date = '20260201' amount = '50.00' ) ). " 58 days

    DATA(lt_summary) = mo_cut->summarize( lt_items ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_summary ) exp = 2 ).

    DATA(ls_v1) = lt_summary[ vendor_id = 'V1' currency = 'ZAR' ].
    cl_abap_unit_assert=>assert_equals( act = ls_v1-not_due      exp = '100.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_v1-days_1_30    exp = '200.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_v1-days_over_90 exp = '300.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_v1-total        exp = '600.00' ).

    DATA(ls_v2) = lt_summary[ vendor_id = 'V2' currency = 'EUR' ].
    cl_abap_unit_assert=>assert_equals( act = ls_v2-days_31_60 exp = '50.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_v2-total      exp = '50.00' ).
  ENDMETHOD.

ENDCLASS.
