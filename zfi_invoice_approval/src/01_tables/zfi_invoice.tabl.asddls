@EndUserText.label : 'FI Demo: Vendor invoices for approval'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zfi_invoice {

  key client            : abap.clnt not null;
  key invoice_uuid      : sysuuid_x16 not null;
  invoice_no            : abap.char(16);
  vendor_id             : abap.char(10);
  company_code          : abap.char(4);
  invoice_date          : abap.dats;
  due_date              : abap.dats;
  @Semantics.amount.currencyCode : 'zfi_invoice.currency'
  gross_amount          : abap.curr(15,2);
  currency              : abap.cuky;
  // O = Open, A = Approved, R = Rejected, P = Paid
  status                : abap.char(1);
  approved_by           : abap.char(12);
  approved_at           : timestampl;
  rejection_reason      : abap.char(80);
  created_by            : abp_creation_user;
  created_at            : abp_creation_tstmpl;
  last_changed_by       : abp_lastchange_user;
  last_changed_at       : abp_lastchange_tstmpl;
  local_last_changed_at : abp_locinst_lastchange_tstmpl;

}
