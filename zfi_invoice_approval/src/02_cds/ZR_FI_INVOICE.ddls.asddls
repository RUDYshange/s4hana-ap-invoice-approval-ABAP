@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'FI Demo: Vendor Invoice (root BO)'
define root view entity ZR_FI_Invoice
  as select from zfi_invoice
  association [0..1] to ZI_FI_Vendor as _Vendor on $projection.VendorId = _Vendor.VendorId
{
  key invoice_uuid          as InvoiceUUID,
      invoice_no            as InvoiceNo,
      vendor_id             as VendorId,
      company_code          as CompanyCode,
      invoice_date          as InvoiceDate,
      due_date              as DueDate,

      @Semantics.amount.currencyCode: 'Currency'
      gross_amount          as GrossAmount,
      currency              as Currency,

      @ObjectModel.text.element: ['StatusText']
      status                as Status,

      cast( case status
              when 'O' then 'Open'
              when 'A' then 'Approved'
              when 'R' then 'Rejected'
              when 'P' then 'Paid'
              else          'Unknown'
            end as abap.char( 20 ) ) as StatusText,

      // 0 = neutral, 1 = red, 2 = yellow, 3 = green
      case status
        when 'O' then 2
        when 'A' then 3
        when 'P' then 3
        when 'R' then 1
        else 0
      end                   as StatusCriticality,

      approved_by           as ApprovedBy,
      approved_at           as ApprovedAt,
      rejection_reason      as RejectionReason,

      // ---------- AP aging (calculated, read-only) ----------
      case
        when status = 'P' or status = 'R'  then 0
        when due_date = '00000000'          then 0
        else dats_days_between( due_date, $session.system_date )
      end                   as DaysOverdue,

      cast( case
              when status = 'P' or status = 'R'                              then 'CLOSED'
              when due_date = '00000000'                                     then 'NOT DUE'
              when dats_days_between( due_date, $session.system_date ) <= 0  then 'NOT DUE'
              when dats_days_between( due_date, $session.system_date ) <= 30 then '1-30'
              when dats_days_between( due_date, $session.system_date ) <= 60 then '31-60'
              when dats_days_between( due_date, $session.system_date ) <= 90 then '61-90'
              else                                                                '90+'
            end as abap.char( 10 ) ) as AgingBucket,

      case
        when status = 'P' or status = 'R'                              then 0
        when due_date = '00000000'                                     then 3
        when dats_days_between( due_date, $session.system_date ) <= 0  then 3
        when dats_days_between( due_date, $session.system_date ) <= 30 then 2
        else 1
      end                   as AgingCriticality,

      // ---------- admin fields ----------
      @Semantics.user.createdBy: true
      created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      _Vendor
}
