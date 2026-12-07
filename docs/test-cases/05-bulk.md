# Checking many items - scanner sessions

Updated 2026-11-16. The former TC-BULK scenarios for collecting 500 mixed inputs and POST lookups/bulk are retired. Current cases are TC-MIG-012 through TC-MIG-028 in [16-mobile-migration.md](16-mobile-migration.md).

Scanner mode sends each QR immediately with a UUID, displays the backend result/repeat/counters, keeps rows only in memory, ends on either Back action, and recovers through the saved UUID and permitted history reads. No scan list is submitted later.

Since 2026-12-06 the app checks items by QR code only (final.md N26): it sends no stacks, and History hides the old ones (TC-MIG-101 … -103).

Scanner mode requires item:bulk_lookup, not item:lookup. Own session browsing/recovery-history reads independently require history:own.
