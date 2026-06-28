# Instance region. Controls the bank-transfer QR standard (and currency).
#   "PL" → Polish ZBP 2D bank-transfer QR (PKO IKO, mBank, ING…), PLN.
#   "EU" → SEPA EPC069-12 QR (Giropay-style, SEPA zone), EUR.
#
# This instance is set for PL. Override with the QRGENIE_REGION env var.
# The frontend has a mirror setting (src/lib/config/region.ts / VITE_QRGENIE_REGION)
# — keep them in sync, since payment QRs are encoded on both sides.
Rails.application.config.x.region = ENV.fetch("QRGENIE_REGION", "PL")
