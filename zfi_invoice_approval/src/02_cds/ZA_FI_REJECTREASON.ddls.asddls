@EndUserText.label: 'FI Demo: Parameter for Reject action'
define abstract entity ZA_FI_RejectReason
{
  @EndUserText.label: 'Rejection reason'
  RejectionReason : abap.char( 80 );
}
