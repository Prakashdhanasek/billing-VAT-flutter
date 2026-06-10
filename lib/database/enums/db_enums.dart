/// Enums matching the .NET backend domain enums.
/// Values are stored as integers in SQLite via Drift's intEnum.

enum AccountGroupCategory { asset, liability, income, expense }

enum InvoiceStatus { unknown, active, partiallyReturned, fullyReturned }

enum ItemClass { general, raw, service }

enum KotItemStatus { pending, served, cancelled }

enum KotStatus { pending, inProgress, completed, cancelled, billed }

enum LedgerType { asset, income, expense }

enum PaymentStatus { unpaid, partial, paid, notApplicable }

/// Index 0 is a placeholder to match .NET's 1-based values.
enum RefundMethod { unknown, cashRefund, bankTransfer, creditNote, upiRefund }

enum TaxType { gst, igst, nonTax }

enum VariantType { none, qty, feature }

enum CakeOrderStatus { pending, completed, cancelled }
