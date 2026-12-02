# Project memory

## Product intent & audience

- Member-facing wallet/financial dashboard with admin oversight; members manage balance via deposits and withdrawals.
- Uses Orange Money (mobile money) for payments; transaction references come from confirmation SMS.
- WhatsApp integration for member-to-admin communication and manual confirmation flow.
- Includes a booking feature with its own deposit concept (distinct from wallet deposits).
- Admin role reviews/approves user-submitted transactions.

## Brand personality & voice

- Professional and trustworthy financial tone; clear, action-oriented CTAs.
- Straightforward labels: "Deposit," "Withdraw," pending/approved/rejected statuses.

## Visual design & UX direction

- Dashboard balance banner with side-by-side action buttons; green for Deposit, amber for Withdraw.
- Header navigation: profile dropdown (desktop) and slide-down menu (mobile) with account entries.
- Transaction pages: form on top, history list below, summary cards showing totals (approved/pending).
- Status badges distinguish pending/approved/rejected states.
- WhatsApp quick-contact buttons on transaction pages.
- Responsive across desktop and mobile menu variants.

## Decisions, constraints & rationale

- Deposits mirror the existing withdrawals pattern: user-submitted record → "pending" → admin approval (approved/rejected).
- Deposits table is user-scoped: members only see/create their own; same security model as withdrawals.
- Admin approval for deposits currently happens outside the app (via WhatsApp), consistent with booking confirmations.
- Transaction forms capture amount + Orange Money reference.
- Framework: Vite + React (JSX), Tailwind CSS, Lucide React icons, `@/` path alias → `src/`.
- No extra UI/icon packages unless explicitly requested.

## Open questions & assumptions

- Whether to add deposit approval/rejection to the Admin Panel (offered but not yet confirmed by user).
- Assumed Orange Money is the sole payment method; no other payment channels integrated yet.
- Booking "deposit" concept is separate from wallet deposits; no cross-linking implemented.