@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'FI Demo: Vendor'
@ObjectModel.representativeKey: 'VendorId'
@Search.searchable: true
define view entity ZI_FI_Vendor
  as select from zfi_vendor
{
      @ObjectModel.text.element: ['VendorName']
      @Search.defaultSearchElement: true
  key vendor_id          as VendorId,

      @Semantics.text: true
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      vendor_name        as VendorName,

      country            as Country,
      currency           as Currency,
      payment_terms_days as PaymentTermsDays,
      blocked            as IsBlocked
}
