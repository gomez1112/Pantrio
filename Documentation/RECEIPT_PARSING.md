# Receipt Processing and Parsing

Receipt import is intentionally review-first. OCR and generic parsing can reduce typing, but grocery receipts vary by store, country, printer, abbreviation style, and scan quality. Pantrio never represents imported content as perfectly recognized.

## Pipeline

### 1. Source acquisition

Supported sources are:

- VisionKit document camera.
- Photos picker.
- Image import from Files.
- PDF import from Files.
- One image/PDF received by the receipt share extension.

### 2. Image preparation

`ReceiptImagePreparer`:

- Loads each PDF page at a practical OCR scale.
- Normalizes image orientation.
- Uses Vision document segmentation where available to isolate and correct the receipt region.
- Produces page images and progress updates.

Large PDFs should be tested with device-memory instrumentation before release. The UI remains cancellable and never blocks the main actor with OCR work.

### 3. OCR

`VisionReceiptOCR` uses Vision text recognition with language correction and candidate confidence. It returns recognized lines with bounding information and confidence values. OCR text is input evidence, not final user data.

### 4. Metadata extraction

The generic parser looks for:

- Store candidate near the top of the receipt.
- Purchase date patterns.
- Subtotal.
- Tax.
- Discounts/coupons.
- Total.

All metadata remains editable in review.

### 5. Line classification

Receipt lines are classified as product, discount, subtotal, tax, total, metadata, or unknown. Summary lines do not become inventory products.

### 6. Price parsing

The parser supports patterns such as:

```text
MILK 2% 4.99
2 @ 3.50 7.00
BANANAS 1.82 lb 1.27
COUPON -1.00
DISCOUNT 0.50-
```

It derives unit price when quantity and total are reliable. `Decimal` is used for every authoritative monetary value.

### 7. Wrapped names

A line without a plausible price can be retained as a pending product-name fragment and merged with the following priced line. This handles receipts where a long product name wraps before the quantity or price.

### 8. OCR confusion repair

Numeric parsing can cautiously normalize common OCR substitutions in price-like tokens, including:

- `O` to `0`.
- `I` or `l` to `1`.

Repairs lower confidence and remain visible for review. The parser does not globally replace letters inside product names, so products such as “MILK 2%” keep meaningful digits and text.

### 9. Product normalization

Names are trimmed, whitespace-normalized, and compared with known local products. Barcode identity takes precedence when available. Name-and-brand matching is deliberately conservative to avoid silently merging distinct products.

### 10. Confidence scoring

Confidence combines OCR confidence, pattern quality, price consistency, metadata completeness, and whether repair heuristics were required. A low score changes presentation and review emphasis; it never prevents the user from correcting a line.

### 11. User review

The review UI allows the user to:

- Edit store, date, subtotal, tax, discounts, total, and currency.
- Edit, remove, merge, and categorize product lines.
- Correct quantity, unit, unit price, and total price.
- Decide which lines become inventory.
- Set storage location and saved date for selected lines.
- Decide whether to retain the source document.

Only explicit confirmation invokes `ReceiptPurchaseWriter`.

## Reconciliation

The parser calculates a provisional subtotal from product lines and compares it with detected metadata. It preserves the printed total when found and marks imbalances for review rather than inventing a hidden adjustment.

Discount values are stored as positive magnitudes on `Purchase`, then subtracted by `PurchaseRules`. Discount line items may retain their negative printed sign for provenance and classification.

## Test corpus

The portable Swift Testing suite covers:

- Regular product/price lines.
- Quantity-at-price lines.
- Weighted produce.
- Coupons and negative amounts.
- Wrapped product names.
- OCR digit confusion.
- Metadata extraction.
- Confidence scoring.
- Decimal reconciliation.

Before release, add anonymized examples from the target market and stores. Keep source images out of the repository unless consent and data-handling requirements are satisfied. Prefer synthetic fixtures for public source control.

## Known limitations

The generic parser does not guarantee correct handling of:

- Every loyalty-card layout.
- Multi-column receipts with ambiguous reading order.
- Complex bottle deposits, rebates, or tax classes.
- Receipts whose line total omits decimal separators.
- Handwritten changes.
- Extremely low-resolution or reflective captures.
- Every language and locale.

These limitations are why confirmation is mandatory. Store-specific parser plugins may improve results later while preserving the same review contract.
