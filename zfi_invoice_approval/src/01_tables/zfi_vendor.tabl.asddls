@EndUserText.label : 'FI Demo: Vendor master (simplified)'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zfi_vendor {

  key client         : abap.clnt not null;
  key vendor_id      : abap.char(10) not null;
  vendor_name        : abap.char(80);
  country            : abap.char(3);
  currency           : abap.cuky;
  payment_terms_days : abap.int2;
  blocked            : abap_boolean;

}
