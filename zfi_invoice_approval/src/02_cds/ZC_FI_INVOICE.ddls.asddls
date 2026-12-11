@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'FI Demo: Vendor Invoice (projection)'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_FI_Invoice
  provider contract transactional_query
  as projection on ZR_FI_Invoice
{
  key InvoiceUUID,

      @Search.defaultSearchElement: true
      InvoiceNo,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_FI_Vendor', element: 'VendorId' } }]
      @ObjectModel.text.element: ['VendorName']
      @Search.defaultSearchElement: true
      VendorId,
      _Vendor.VendorName as VendorName,

      CompanyCode,
      InvoiceDate,
      DueDate,

      @Semantics.amount.currencyCode: 'Currency'
      GrossAmount,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CurrencyStdVH', element: 'Currency' } }]
      Currency,

      @ObjectModel.text.element: ['StatusText']
      Status,
      StatusText,
      StatusCriticality,

      ApprovedBy,
      ApprovedAt,
      RejectionReason,

      DaysOverdue,
      AgingBucket,
      AgingCriticality,

      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,

      _Vendor
}
